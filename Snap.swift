// Menu bar toggle: while on, one finger snap means "next slide" in a playing show or "page down" in a document.
// Build and install with ./build.sh. Options of Snap.app/Contents/MacOS/Snap:
//   --check [FILE.wav]   run the self-check without the microphone
//   --open-at-login      add Snap to login items (remove it in System Settings > General > Login Items)
import AppKit
import AVFoundation
import ServiceManagement
import SoundAnalysis

let keynotes = ["com.apple.iWork.Keynote", "com.apple.Keynote"], powerPoint = "com.microsoft.Powerpoint"
let decks = keynotes + [powerPoint]
let documents = ["com.apple.Preview", "com.apple.iWork.Pages", "com.apple.Pages", "com.apple.Safari"]
let rightArrow: CGKeyCode = 124, pageDown: CGKeyCode = 121

/// The key for the app in front, or nil to do nothing. A deck being edited gets nothing: Right Arrow could move an object.
func key(for app: String, isPlaying: (String) -> Bool) -> CGKeyCode? {
    if documents.contains(app) { return pageDown }
    return decks.contains(app) && isPlaying(app) ? rightArrow : nil
}

func isPlaying(_ app: String) -> Bool {
    let question = app == powerPoint ? "(count of slide show windows) > 0" : "playing"
    let script = NSAppleScript(source: "with timeout of 2 seconds\ntell application id \"\(app)\" to return \(question)\nend timeout")
    return script?.executeAndReturnError(nil).booleanValue ?? false
}

/// Turns detector scores into snaps. Same rule and settings as snap-test.swift.
final class Detector: NSObject, SNResultsObserving {
    let onSnap: () -> Void
    private var lastSnap = -Double.infinity
    init(onSnap: @escaping () -> Void) { self.onSnap = onSnap }

    static func request() throws -> SNClassifySoundRequest {
        let request = try SNClassifySoundRequest(classifierIdentifier: .version1)
        request.windowDuration = CMTime(seconds: 0.5, preferredTimescale: 48_000)
        request.overlapFactor = 0.75
        return request
    }
    func add(_ score: Double, at time: Double) {
        guard score >= 0.8 else { return }
        if time - lastSnap > 0.4 { onSnap() }  // one snap spans several windows; measured to allow snaps 0.75 s apart
        lastSnap = time
    }
    func request(_ request: SNRequest, didProduce result: SNResult) {
        guard let r = result as? SNClassificationResult, let c = r.classification(forIdentifier: "finger_snapping") else { return }
        add(c.confidence, at: r.timeRange.end.seconds)
    }
}

final class Snap: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let toggle = NSMenuItem(title: "Listen for Snaps", action: #selector(flip), keyEquivalent: "")
    let status = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let access = NSMenuItem(title: "Allow Snap to Press Keys…", action: #selector(openAccess), keyEquivalent: "")
    var engine: AVAudioEngine?  // nil means off, with the microphone released
    var wanted = false
    var problem: String?

    func applicationDidFinishLaunching(_: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        toggle.target = self
        access.target = self
        menu.items = [toggle, status, access, .separator(), NSMenuItem(title: "Quit Snap", action: #selector(NSApplication.terminate), keyEquivalent: "q")]
        item.menu = menu
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(appCameForward), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(restart), name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(audioChanged), name: .AVAudioEngineConfigurationChange, object: nil)
        show()
    }

    func menuNeedsUpdate(_: NSMenu) { show() }

    func show() {
        let on = engine != nil
        toggle.state = on ? .on : .off
        status.title = problem ?? (on ? "Microphone: \(AVCaptureDevice.default(for: .audio)?.localizedName ?? "default")" : "Off, microphone released")
        access.isHidden = CGPreflightPostEventAccess()
        item.button?.image = NSImage(systemSymbolName: on ? "waveform" : "waveform.slash", accessibilityDescription: on ? "Snap is listening" : "Snap is off")
    }

    @objc func flip() {
        wanted.toggle()
        problem = nil
        guard wanted else { stop(); return show() }
        if !CGPreflightPostEventAccess() { CGRequestPostEventAccess() }
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async {
                if granted { self.restart() } else {
                    self.wanted = false
                    self.problem = "Microphone blocked in System Settings"
                    self.show()
                }
            }
        }
        for deck in decks { askToAutomate(deck) }
    }

    @objc func openAccess() {
        CGRequestPostEventAccess()
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    // Ask when a deck app opens or comes forward, so the prompt does not wait for the first snap of a talk.
    @objc func appCameForward(_ note: Notification) {
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if wanted, let id = app?.bundleIdentifier, decks.contains(id) { askToAutomate(id) }
    }
    func askToAutomate(_ app: String) {
        DispatchQueue.global().async {  // blocks until answered; does nothing if the app is not running
            let target = NSAppleEventDescriptor(bundleIdentifier: app)
            _ = withExtendedLifetime(target) { AEDeterminePermissionToAutomateTarget(target.aeDesc, typeWildCard, typeWildCard, true) }
        }
    }

    @objc func audioChanged(_ note: Notification) {
        DispatchQueue.main.async { if note.object as? AVAudioEngine === self.engine { self.restart() } }
    }

    func stop() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
    }

    @objc func restart() {
        stop()
        defer { show() }
        guard wanted else { return }
        do {
            let engine = AVAudioEngine(), format = engine.inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { throw CocoaError(.featureUnsupported) }
            let stream = SNAudioStreamAnalyzer(format: format)
            let detector = Detector { DispatchQueue.main.async { self.snapped() } }
            try stream.add(Detector.request(), withObserver: detector)
            let queue = DispatchQueue(label: "snap")
            var position: AVAudioFramePosition = 0
            engine.inputNode.installTap(onBus: 0, bufferSize: AVAudioFrameCount(format.sampleRate / 10), format: format) { buffer, _ in
                queue.async {
                    withExtendedLifetime(detector) { stream.analyze(buffer, atAudioFramePosition: position) }
                    position += AVAudioFramePosition(buffer.frameLength)
                }
            }
            try engine.start()
            self.engine = engine
            problem = nil
        } catch {
            wanted = false
            problem = "Microphone stopped, switch on again"
        }
    }

    func snapped() {
        guard engine != nil, let app = NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
              let key = key(for: app, isPlaying: isPlaying) else { return }
        for down in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: down)?.post(tap: .cghidEventTap) }
    }
}

func selfCheck(_ path: String?) throws {
    var snaps = 0
    let detector = Detector { snaps += 1 }
    for (time, score) in [(1.0, 0.5), (1.125, 0.9), (1.25, 0.7), (1.375, 0.95), (2.0, 0.9)] { detector.add(score, at: time) }
    precondition(snaps == 2, "one snap must count once")
    for deck in decks {
        precondition(key(for: deck) { _ in true } == rightArrow)
        precondition(key(for: deck) { _ in false } == nil, "a deck being edited must get no key")
    }
    for app in documents { precondition(key(for: app) { _ in false } == pageDown) }
    precondition(key(for: "com.apple.Terminal") { _ in true } == nil, "unknown apps must get no key")
    print("Self-check passed.")
    guard let path else { return }
    snaps = 0
    let file = try SNAudioFileAnalyzer(url: URL(fileURLWithPath: path)), counter = Detector { snaps += 1 }
    try file.add(Detector.request(), withObserver: counter)
    file.analyze()
    print("Snaps counted: \(snaps)")
}

switch CommandLine.arguments.dropFirst().first {
case "--check":
    try selfCheck(CommandLine.arguments.dropFirst(2).first)
case "--open-at-login":
    try SMAppService.mainApp.register()
    print(SMAppService.mainApp.status == .enabled ? "Snap opens at login." : "Allow Snap in System Settings > General > Login Items.")
default:
    let app = NSApplication.shared, snap = Snap()
    app.delegate = snap
    withExtendedLifetime(snap) { app.run() }  // the delegate is a weak reference
}
