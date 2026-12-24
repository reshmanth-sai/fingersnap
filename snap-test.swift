#!/usr/bin/swift -suppress-warnings
// Listen-only snap test: logs finger snaps, presses no keys, saves no audio.
//   ./snap-test.swift            listen to the microphone, Ctrl-C to stop
//   ./snap-test.swift FILE.wav   run the same detector on a recording
import AVFoundation
import SoundAnalysis

let threshold = 0.8, nearMiss = 0.3, mergeGap = 0.4  // with a 0.5 s window and 0.75 overlap: measured to allow snaps 0.75 s apart
setvbuf(stdout, nil, _IOLBF, 0)

func fail(_ message: String) -> Never { print(message); exit(1) }

final class Counter: NSObject, SNResultsObserving {
    var snaps = 0, lastSnap = -Double.infinity
    var log: (String) -> Void = { print($0) }
    var miss: (time: Double, last: Double, score: Double)?

    func add(_ score: Double, at time: Double) {
        if let m = miss, time - m.last > mergeGap { flushMiss() }
        if score >= threshold {
            // shortcut: snaps under about 0.75 s apart can count as one, change this if faster snaps are ever needed
            if time - lastSnap > mergeGap {
                snaps += 1
                log(String(format: "%7.1fs  SNAP %d  (score %.2f)", time, snaps, score))
            }
            lastSnap = time
            miss = nil
        } else if score >= nearMiss, time - lastSnap > mergeGap {
            miss = (miss?.time ?? time, time, max(miss?.score ?? 0, score))
        }
    }
    func flushMiss() {
        if let m = miss { log(String(format: "%7.1fs  not counted, a bit like a snap (score %.2f)", m.time, m.score)) }
        miss = nil
    }
    func request(_ request: SNRequest, didProduce result: SNResult) {
        guard let r = result as? SNClassificationResult, let c = r.classification(forIdentifier: "finger_snapping") else { return }
        add(c.confidence, at: r.timeRange.end.seconds)
    }
    func request(_ request: SNRequest, didFailWithError error: Error) { fail("Detector stopped: \(error.localizedDescription)") }
}

// Self-check of the counting rule: one snap spans several windows but counts once.
let check = Counter()
check.log = { _ in }
for (time, score) in [(1.0, 0.5), (1.125, 0.9), (1.25, 0.7), (1.375, 0.95), (2.0, 0.9)] { check.add(score, at: time) }
precondition(check.snaps == 2 && check.miss == nil, "counting rule is broken")

let counter = Counter()
let request = try SNClassifySoundRequest(classifierIdentifier: .version1)
request.windowDuration = CMTime(seconds: 0.5, preferredTimescale: 48_000)
request.overlapFactor = 0.75

if CommandLine.arguments.count > 1 {
    guard let file = try? AVAudioFile(forReading: URL(fileURLWithPath: CommandLine.arguments[1])) else { fail("Cannot open that recording.") }
    let stream = SNAudioStreamAnalyzer(format: file.processingFormat)
    try stream.add(request, withObserver: counter)
    while file.framePosition < file.length {
        let start = file.framePosition
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 4800)!
        try file.read(into: buffer)
        stream.analyze(buffer, atAudioFramePosition: start)
    }
    stream.completeAnalysis()
    counter.flushMiss()
    print("Snaps counted: \(counter.snaps)")
    exit(0)
}

let allowed = DispatchSemaphore(value: 0)
var granted = false
AVCaptureDevice.requestAccess(for: .audio) { granted = $0; allowed.signal() }
allowed.wait()
guard granted else { fail("No microphone access. Allow your terminal app in System Settings > Privacy & Security > Microphone, then run this again.") }

let engine = AVAudioEngine()
let format = engine.inputNode.outputFormat(forBus: 0)
guard format.sampleRate > 0, format.channelCount > 0 else { fail("No microphone found.") }
let stream = SNAudioStreamAnalyzer(format: format)
try stream.add(request, withObserver: counter)
let queue = DispatchQueue(label: "snap-test")
var position: AVAudioFramePosition = 0
engine.inputNode.installTap(onBus: 0, bufferSize: AVAudioFrameCount(format.sampleRate / 10), format: format) { buffer, _ in
    queue.async {
        stream.analyze(buffer, atAudioFramePosition: position)
        position += AVAudioFramePosition(buffer.frameLength)
    }
}
// shortcut: a changed microphone ends the test, the real helper must restart listening instead
let changed = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { _ in
    fail("The microphone changed, so listening stopped. Run this again.")
}
signal(SIGINT, SIG_IGN)
let stop = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
stop.setEventHandler {
    engine.stop()
    queue.sync { counter.flushMiss() }
    print("\nSnaps counted: \(counter.snaps)")
    exit(0)
}
stop.resume()
do { try engine.start() } catch { fail("Could not start the microphone: \(error.localizedDescription)") }
print("Listening on: \(AVCaptureDevice.default(for: .audio)?.localizedName ?? "default microphone")")
print("Leave about 1 second between snaps. No keys are pressed and no audio is saved. Ctrl-C to stop.")
dispatchMain()
