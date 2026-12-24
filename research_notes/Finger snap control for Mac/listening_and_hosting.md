# Listening model and hosting for a menu-bar-toggled snap listener on macOS 27

Researched 2026-12-24 on macOS 27.2.1 (26B131), Apple silicon, Swift 6.4.4. "Local check" means a read-only inspection of this Mac (system string files, SDK headers, man pages) or a throwaway compile in a temp folder. No microphone was opened, nothing was installed, no settings were changed. Local checks have no URL, so they are labelled instead.

## Does macOS already offer this with no code?

### Takeaway
Not documented for a finger snap. Vocal Shortcuts is the only built-in Mac feature that comes close, and its setup is built around a spoken phrase. The features that react to non-speech sounds (Switch Control sound switches, Sound Recognition) are documented for iPhone but not for Mac. A five-minute manual try of Vocal Shortcuts with a snap is the only way to rule it out completely.

### Cited Findings
| Feature | On Mac (macOS 27)? | Usable for a snap? |
|---|---|---|
| Vocal Shortcuts | Yes, Apple silicon only | Doubtful, untested |
| Switch Control "Sound" switch (pop, "Oo") | Not documented on Mac | iPhone only per the docs found |
| Sound Recognition | Not in the Mac hearing list; conflicting mention in Shortcuts | No evidence it works |
| Shortcuts automations | Yes, since macOS 26 | No sound trigger in Apple's Mac list |
| Voice Control | Yes | Speech commands; no documented snap input found |
| Name Recognition | Yes | Only notifies when your name is heard |

- Vocal Shortcuts: Apple's macOS 27 guide says it teaches the Mac an action for "a word or another sound of your choosing", is available only on Apple silicon, processes audio on device, and shows an orange dot while it listens. Setup requires entering a phrase and repeating it aloud. Location: System Settings > Accessibility > Speech > Vocal Shortcuts — [Apple, Use Vocal Shortcuts on Mac](https://support.apple.com/guide/mac-help/use-vocal-shortcuts-mchlf4548bb6/mac)
- The Mac settings page has only an on/off control and the list of shortcuts; no sensitivity control is listed — [Apple, Vocal Shortcuts settings](https://support.apple.com/guide/mac-help/change-vocal-shortcuts-settings-accessibility-mchl0b0b8c01/mac)
- Local check: Vocal Shortcuts strings group actions under Siri, Shortcuts, System and Accessibility. The Mac setup text says "record a phrase in order to teach your Mac to recognize your voice". So an action can apparently be a user's own Shortcut.
- iPhone Switch Control can use a "Sound" switch, a voiced or voiceless noise such as "Oo" or a pop — [Apple, Set up Switch Control on iPhone](https://support.apple.com/guide/iphone/set-up-switch-control-iph400b2f114/ios)
- The Mac guide describes adding a switch by pressing an adaptive switch, with custom actions that can run a script; no sound source is described — [Apple, Use Switch Control on Mac](https://support.apple.com/guide/mac-help/use-switch-control-mh43607/mac)
- Local check: "Sound Actions" strings do exist in a shared system framework (AccessibilitySettingsUI) on this Mac, but no sound-switch string was found in the Mac Accessibility settings extension. A string in a shared framework does not prove the feature is offered on Mac.
- The macOS 27 hearing page lists Name Recognition, Live Captions, captions, screen flash, RTT, hearing devices, AirPods, audio and background sounds. Sound Recognition is absent — [Apple, Hearing features on Mac](https://support.apple.com/guide/mac-help/mchlb4f015b1/mac)
- Apple's list of Mac automation triggers for version 26: Time of Day, Alarm, Email, Message, Folder, File, External Drive, Wi-Fi, Bluetooth, Display, Stage Manager, App, Battery Level, Charger, Focus. No sound trigger — [Apple, What's new in Shortcuts 26](https://support.apple.com/en-us/125148) (predates macOS 27)
- CONFLICT: the Mac Shortcuts guide names "Sound Recognition" among automations that can run automatically — [Apple, Add automations on Mac](https://support.apple.com/guide/shortcuts-mac/add-automations-apdfbdbd7123/mac). The same list includes CarPlay, NFC and Transaction, so it looks like shared iPhone text. Local check: the Shortcuts framework here also holds the string "Sound Recognition is not enabled."

### Inferences
- Even if Vocal Shortcuts accepted a snap, it would run a Siri request or Shortcut rather than a direct key press, which probably adds delay and gives no tuning.
- An "App opened/closed" automation can start or stop a listener but cannot detect the snap.

### Gaps
- Whether Vocal Shortcuts accepts a recorded snap: untested (the brief excluded recording).
- Whether Sound Recognition appears in the Shortcuts automation picker on this Mac: not checked in the UI. Worth a ten-second look.
- Whether Vocal Shortcuts can be toggled from Control Center or the Accessibility Shortcut on Mac: not confirmed.

## Which host needs the least new software?

### Takeaway
Two options are realistic: (A) one Swift source file compiled into a tiny menu-bar-only bundle, with no third-party software, or (B) Hammerspoon for the menu item and key presses plus a small Swift helper for detection. A is the smaller total and has cleaner permissions. Technically A is an "app" bundle, but it has no window or Dock icon.

### Cited Findings
| Host | New code (estimates unless noted) | Menu bar toggle | Microphone | Status and cost |
|---|---|---|---|---|
| Single Swift file, run as a bare binary | ~100-150 lines | Yes, NSStatusItem | Charged to whatever launched it | Free, no dependency |
| **Same file in a minimal LSUIElement bundle** | Same + ~12-line Info.plist | Yes | Its own named entry | Free, no dependency |
| Hammerspoon alone | ~20-30 lines Lua | Yes, hs.menubar | Yes, declared | Free; no snap detector |
| Hammerspoon + Swift helper | ~30 Lua + ~60 Swift | Yes | Likely via Hammerspoon | Free |
| SwiftBar + helper | Script + helper | Yes | Problem: no mic declaration | Free |
| xbar + helper | Script + helper | Yes | Not checked | Stale |
| Raycast | Extension + helper | Yes, but scheduled | Not checked | Wrong lifecycle |
| BetterTouchTool | Config + helper | Yes | No sound trigger found | $15 / $25 |
| Shortcuts | None | Can start/stop a helper | No sound detection | Built in |
| launchd agent | Plist + binary | None by itself | Awkward prompts | Built in |

**Swift**
- Local check: a 16-line file with an NSStatusItem, `.accessory` policy and an AVAudioEngine start/stop toggle passed type-checking with command line tools only. It was not run. Detection, key presses, permission checks and device-change handling are extra.
- Local check (AppKit header): the accessory policy means no Dock icon and no menu bar of its own, and "corresponds to LSUIElement=1".
- Local check: the usual `installTap(onBus:bufferSize:format:block:)` is deprecated in macOS 27.0, replaced by a version that reports errors. Older sample code still compiles with a warning.
- Local check: the built-in SoundAnalysis classifier (version 1) reports 303 classes including `finger_snapping`, `clapping` and `click`, a default overlap of 0.5, and an allowed window from 0.5 s to about 15 s. No model needs to be shipped. A 0.5 s minimum window may feel slow; latency was not measured.

**Hammerspoon**
- Latest release 1.1.1 (2026-02-26), minimum macOS 13 — [releases](https://github.com/Hammerspoon/hammerspoon/releases). Repository last pushed 2026-11-22, 713 open issues and pull requests — [repo](https://github.com/Hammerspoon/hammerspoon)
- `hs.noises` recognises only "sss" and lip pops, not snaps. Its author says "sss" "often has false positives" while lip pop has an "almost zero false positive rate" — [noises.lua](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/noises/noises.lua)
- `stop()` stops and disposes of the audio queue, so it does release its input. It uses the default input at 44.1 kHz — [libnoises.m](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/noises/libnoises.m)
- It declares LSUIElement and a microphone usage text naming hs.noises — [Info.plist](https://github.com/Hammerspoon/hammerspoon/blob/master/Hammerspoon/Hammerspoon-Info.plist), and has the audio-input entitlement — [entitlements](https://github.com/Hammerspoon/hammerspoon/blob/master/Hammerspoon/Hammerspoon.entitlements)
- macOS 27 problems are open but mostly about spaces and windows: [#3897](https://github.com/Hammerspoon/hammerspoon/issues/3897), [#3914](https://github.com/Hammerspoon/hammerspoon/issues/3914); a crash involving hs.webview: [#3900](https://github.com/Hammerspoon/hammerspoon/issues/3900); long freezes on macOS 15 and 26: [#3831](https://github.com/Hammerspoon/hammerspoon/issues/3831); a keyStrokes hotkey failure on 26.7.2: [#3915](https://github.com/Hammerspoon/hammerspoon/issues/3915). Titles were read, not full threads.

**SwiftBar / xbar**
- SwiftBar 2.1.1 (2026-08-11), pushed 2026-11-08 — [repo](https://github.com/swiftbar/SwiftBar). "Streamable" plugins run as a separate process "indefinitely until SwiftBar is closed or a failure" — [README](https://github.com/swiftbar/SwiftBar#streamable)
- Its Info.plist has calendar, reminders and Apple Events usage texts but no microphone text — [Info.plist](https://github.com/swiftbar/SwiftBar/blob/main/SwiftBar/Resources/Info.plist)
- xbar's latest release is 2.1.7-beta from 2021-10-29; last push 2024-09-10 — [repo](https://github.com/matryer/xbar)

**Others**
- Raycast background commands run on an interval with a documented 1-minute minimum — [Raycast manifest](https://developers.raycast.com/information/manifest). That suits polling, not live audio.
- BetterTouchTool: $15 (2 years of updates) or $25 lifetime — [pricing](https://folivora.ai/buy). Its trigger reference shows audio-device-change and accelerometer (chassis knock) triggers but no sound trigger in the first ~100k of ~189k characters read — [trigger reference](https://docs.folivora.ai/docs/json/trigger-definitions/)

### Inferences
- Because Hammerspoon has no snap detector, choosing it still means writing a Swift audio helper. At that point the Swift helper can own the menu item itself, and Hammerspoon adds an install without removing much code.
- Hammerspoon becomes the best choice only if the user accepts a lip pop instead of a snap: then it is ~20-30 lines of Lua and no compiled code.
- launchd is a way to start something at login, not a rival host. Adding the bundle to Login Items does the same with less.

### Gaps
- No candidate was run on macOS 27.2.1, so Hammerspoon menu, eventtap and noises behaviour there is unverified.
- Line counts other than the 16-line skeleton are estimates.

## How do microphone and Accessibility permissions attach, and do they survive rebuilds?

### Takeaway
macOS charges the request to the "responsible" process, which is often the launcher rather than the tool. A small bundle opened normally gets its own entry. Ad hoc signing ties permission to one exact build, so every rebuild can silently lose it; a stable self-signed certificate avoids that.

### Cited Findings
| How it is launched | Who the permission is likely charged to |
|---|---|
| Binary or script from a terminal | The terminal app |
| Child of Hammerspoon or SwiftBar | The host app |
| `.app` opened from Finder, `open` or Login Items | The app itself |
| launchd agent, bare binary | The binary, with weaker prompts |

- Privacy permissions are inherited by child processes. A test program launched from iTerm2 made iTerm2 the requester; opened from Finder or with `open`, the app itself was. `open` works that way for bundles, not standalone executables — [Qt blog](https://www.qt.io/blog/the-curious-case-of-the-responsible-process) (2022, updated 2024; predates macOS 26/27)
- `NSMicrophoneUsageDescription` "is required if your app uses APIs that access the device's microphone", macOS 10.14 and later — [Apple documentation](https://developer.apple.com/documentation/bundleresources/information-property-list/nsmicrophoneusagedescription)
- In the Qt case, the usage text had to be added to the responsible process, not the child — [Qt blog](https://www.qt.io/blog/the-curious-case-of-the-responsible-process)
- A bare command line tool can carry an Info.plist in a section of its executable (Apple DTS, 2021); another poster reported the system still identified theirs by path — [Apple forums 697278](https://developer.apple.com/forums/thread/697278). Local check: this embedding worked with `swiftc -sectcreate`, and codesign picked up the identifier.
- On launchd jobs, Apple DTS says a job needs `AssociatedBundleIdentifiers` for "a nice prompt", or "a minimal app that's exists primarily for the benefit of TCC" — [Apple forums 697278](https://developer.apple.com/forums/thread/697278) (2023)
- With unsigned or ad hoc code, "TCC can't record a stable signing identity for it, so it doesn't know that version N+1 is 'the same' as version N." The advised fix is a stable identity — [Apple forums 697278](https://developer.apple.com/forums/thread/697278) (2023)
- Local check confirming this on macOS 27: two small programs with the same identifier, both ad hoc signed, got different designated requirements, each `cdhash H"..."`. `man codesign` says ad hoc signing "identifies exactly one instance of code".
- A 2026 developer write-up reports silent denial after rebuilds even with System Settings showing access on; adding a bundle ID did not help, but a self-signed certificate did — [TCC cdhash trap](https://nickboy-github-io.pages.dev/posts/tcc-cdhash-trap/) (single blog, consistent with Apple DTS)
- Local check: this Mac currently has no code-signing identities, so one would need to be created (free, in Keychain Access).

### Inferences
- A SwiftBar plugin that opens the microphone would probably be denied or stopped, because SwiftBar is the responsible app and has no microphone usage text. Untested.
- A helper started by Hammerspoon's `hs.task` would probably use Hammerspoon's microphone grant. Untested. Note the grant then covers all Hammerspoon code.
- Running from a terminal gives the terminal, and everything run in it, microphone and Accessibility rights. Fine for a prototype, poor as a permanent setup.
- Two grants are needed: Microphone for listening, and Accessibility for sending keys to other apps. If the tool is compiled once and left alone, ad hoc signing is good enough; re-grant after any rebuild.

### Gaps
- Not tested end to end on macOS 27. Exact prompt behaviour for each launch method is inferred from older sources.
- What macOS 27 does when the usage text is missing (crash or silent denial) was not confirmed from Apple's page.

## When should it listen?

### Takeaway
Listen continuously only while the toggle is on, and default to off at launch. Stop the audio engine completely when off. Optionally act on snaps only when a presentation or document app is in front.

### Cited Findings
| Model | For | Against |
|---|---|---|
| **On only while toggled** | Clear intent; dot matches the menu state | Must remember to switch on and off |
| Always on | Nothing to remember | Permanent orange dot, constant CPU, more false triggers |
| Auto-on in chosen apps or slideshows | No toggling | More code; microphone starts without a click |

- An orange dot beside Control Center means the microphone is in use, and Control Center names the app using it. If the camera is also on, only the green dot shows — [Apple, Control Center](https://support.apple.com/guide/mac-help/quickly-change-settings-mchl50f94f8f/mac)
- Apple's own Vocal Shortcuts uses the same model: continuous listening and an orange dot while enabled, ended by turning it off — [Apple](https://support.apple.com/guide/mac-help/use-vocal-shortcuts-mchlf4548bb6/mac)
- Apple states the Sound Analysis framework runs on device and audio is never sent to the cloud — [Apple WWDC21](https://developer.apple.com/videos/play/wwdc2021/10036/) (2021)
- Hammerspoon's detector authors describe continuous listening as not using "much CPU time" — [noises.lua](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/noises/noises.lua). That is a different, simpler detector.

### Inferences
- Detection has to be continuous while on: a snap is unpredictable, and there is no documented system wake-up for it.
- Off should mean: remove the tap, stop the engine and release it. The orange dot going away is then a free, independent check that it is really off. A "paused but still capturing" state would mislead.
- Privacy: keep audio in short memory buffers, write no files, make no network calls.
- A cheap loudness check before running the classifier should reduce CPU use. Benefit not measured.
- A useful middle ground is a front-app check: the toggle controls the microphone, but keys are sent only if PowerPoint, Keynote, Preview or another chosen app is in front. It prevents a stray snap from pressing keys elsewhere and needs only a few lines.
- An auto-off timer is a small optional safeguard against leaving it on.

### Gaps
- No reliable CPU or battery figures were found for continuous SoundAnalysis on Apple silicon. Measure with Activity Monitor once a prototype exists.

## Can it share the microphone, and what breaks it?

### Takeaway
Sharing with a call app should normally work, because Mac audio devices are shared unless one process takes exclusive control. The real risks are call apps' voice processing, AirPods as the input, and device changes. Use the built-in microphone, leave voice processing off, and restart the engine on changes.

### Cited Findings
- Local check (Core Audio header): exclusive "hog mode" is a special state; otherwise the device is "available to all processes".
- One developer recording alongside Zoom reported that their app cut off the other app's input only when their own voice processing was enabled. The thread has no replies — [Apple forums 751100](https://developer.apple.com/forums/thread/751100) (May 2024, unresolved)
- Forum users report that Safari's echo cancellation can significantly reduce input volume for other apps recording at the same time — [Apple forums 832452](https://developer.apple.com/forums/thread/832452); similar reports for [WebKit](https://bugs.webkit.org/show_bug.cgi?id=294623) and [Firefox](https://bugzilla.mozilla.org/show_bug.cgi?id=1890426) (read as search excerpts, not in full)
- Voice processing also lowers other apps' playback by design — [Apple forums 829753](https://developer.apple.com/forums/thread/829753) (search excerpt)
- Local check (AVFAudio header): voice processing is a setting the app must enable; it removes audio the Mac is playing from the input. It can only be changed while the engine is stopped.
- Using a Bluetooth headset's microphone switches it to a mode that carries both directions, with lower playback quality and volume, until the microphone is no longer in use — [Apple 102217](https://support.apple.com/en-us/102217)
- Developers report AVAudioEngine triggering this AirPods quality drop simply by being set up, before deliberate recording — [Supermegaultragroovy](https://supermegaultragroovy.com/2021/01/28/more-on-avaudioengine-airpods/) (2021, search excerpt; may be outdated)
- Local check (AVAudioEngine header): when the hardware's channel count or sample rate changes, the engine stops itself and posts `AVAudioEngineConfigurationChangeNotification`. The app must restart it and reconnect with the new format.

### Inferences
- Without a handler, plugging in a headset or joining a call could silently kill detection while the menu still says "on". The menu state should follow the engine's real state.
- Choosing the built-in microphone explicitly should avoid the AirPods quality drop. It also suits the task, since a snap happens near the Mac rather than at the headset. The input must be set before the engine starts.
- Noise suppression is designed to remove non-speech sounds, so enabling it here could weaken snaps. Leave it off.
- If a call app lowers the shared input level, a fixed loudness threshold may miss snaps. A threshold relative to background noise is safer.
- On sleep, stop the engine; on wake, restart only if the toggle was on.
- A snap will also be heard by people on a call; muting in Zoom or Teams does not necessarily stop this tool from hearing it.

### Gaps
- No Apple page was found that explicitly promises simultaneous capture with Zoom, Teams or FaceTime on macOS 27. Test one call with each app the user relies on.
- Engine behaviour across sleep/wake is not documented in the sources found; the handling above is a precaution.
- Lid-closed use with an external display was not researched; the built-in microphone may be unavailable then.
