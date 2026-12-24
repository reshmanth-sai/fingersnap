# Build a tiny menu bar snap listener

**Yes, this can work, but it suits snapping in a pause better than snapping while you talk.** Build one small Mac helper with a menu bar on/off switch, no window and no Dock icon. While it is on, it listens continuously using the snap detector already built into macOS. It then sends Right Arrow to a playing slideshow, or Page Down to a document. While it is off, the microphone is fully released. No GitHub project found does the whole job, but MIT-licensed code covers much of the detection and the menu bar shell. In a benchmark on this Mac using public recordings, the detector caught 98% of isolated snaps, but only 26% of snaps at the same peak level as speech, and 59% when the snap was 10 dB louder ([benchmark notes](../research_notes/Finger%20snap%20control%20for%20Mac/detection_benchmark.md)). No live microphone, app control or finished helper has been tested, so try a listen-only prototype before committing to the full build.

*Evidence labels: **Measured** means run on this Mac (M5, macOS 27.2.1). **Documented** means stated by a vendor or read in source code, not run. **Inferred** means our reasoning.*

## "No new app" can mean no window, but not no software

You said "we should not build a new app". This report reads that as no window and no Dock icon, which you have not confirmed. **A menu bar helper is technically still an app bundle.** The bundle matters because macOS often charges permissions to whatever launched a program, while a bundle opened normally gets its own entry ([Qt](https://www.qt.io/blog/the-curious-case-of-the-responsible-process)). If you meant "no new software of any kind", these are the nearest alternatives:

| Alternative | Why it falls short |
|---|---|
| Vocal Shortcuts, built into macOS | The closest no-code option. It accepts "a word or another sound", but setup asks for a spoken phrase ([Apple](https://support.apple.com/guide/mac-help/use-vocal-shortcuts-mchlf4548bb6/mac)). Nobody has tried a snap. |
| Hammerspoon, a free automation tool | It hears only "sss" and lip pops, not snaps ([source](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/noises/noises.lua)). It is the best choice if you would accept a lip pop. |
| A script run from Terminal | It needs no bundle, but Terminal and everything run in it would probably gain the microphone and control permissions (inferred). It is fine for a prototype only. |
| SwiftBar plus a script | SwiftBar declares no microphone use ([source](https://github.com/swiftbar/SwiftBar/blob/main/SwiftBar/Resources/Info.plist)), so listening would probably be blocked (inferred). |

## GitHub has the parts, not the finished tool

None of these projects was installed or run, and none publishes a measured hit rate for real snaps. Most have almost no users, so treat them as examples rather than proven products.

| Project | Licence | What to take |
|---|---|---|
| [slingshot](https://github.com/Giri-Aayush/slingshot) (Swift) | MIT: reusable | Snap detection and choosing the built-in microphone |
| [airglide](https://github.com/castor639/airglide) (Swift, 340 stars) | MIT: reusable | Rules that reject speech, music and claps |
| [ImHear](https://github.com/tlqhrm/ImHear) (Swift) | MIT: reusable | Menu bar switch joined to Apple's sound classifier |
| [SnapLauncher](https://github.com/Msuprune/SnapLauncher) (Python, Windows) | MIT: reusable, but needs porting | Double-snap timing and calibration |
| [clapperpod](https://github.com/mikispag/clapperpod) (Swift) | **None: ideas only** | Closest menu bar design. It sends "next slide", but is triggered by an AirPods case, not sound |
| [snap-pro](https://github.com/nicognaW/snap-pro) (Swift) | **None: ideas only** | A snap runs a script, but it also opens a window |
| [KnockKnock](https://github.com/carelessdept/KnockKnock) (Swift) | README says MIT, but there is no LICENSE file: treat as ideas only | Double-snap logic |

Two other projects carry conditions that make them poor sources here: [whisky-claude](https://github.com/voidengineer-911/whisky-claude) is AGPL-3.0 and [Finger-Snap-Detector](https://github.com/MasterCraft6969/Finger-Snap-Detector) is GPL-3.0.

## It should listen continuously, but only while switched on

A snap is unpredictable, and no documented system feature wakes a program for one. **Detection must therefore run the whole time the switch is on.** The switch should start off at launch. "Off" should stop the audio engine, not just ignore the results. macOS shows an orange dot while the microphone is in use ([Apple](https://support.apple.com/guide/mac-help/quickly-change-settings-mchl50f94f8f/mac)), which gives you an independent check. Apple says this sound analysis runs on the device and does not send audio to the cloud ([Apple](https://developer.apple.com/videos/play/wwdc2021/10036/)).

Always-on listening would bring a permanent orange dot and more false triggers. Processing cost is not the obstacle: **about 2% of one processor core (measured)**, excluding microphone capture. Battery use was not measured.

Use the built-in microphone, because a Bluetooth headset's microphone lowers its playback quality ([Apple](https://support.apple.com/en-us/102217)). The helper must also restart listening after an audio device change. Otherwise the menu could say "on" while nothing is listening.

## Snaps are easy to hear in quiet and hard under speech

All figures below are measured on public recordings, with Apple's classifier set to a 1-second window, a new result every 0.25 seconds, and a 0.8 confidence threshold ([benchmark notes](../research_notes/Finger%20snap%20control%20for%20Mac/detection_benchmark.md)).

| Situation | Result |
|---|---|
| One isolated snap | **98% caught** (130 of 133) |
| Snap 10 dB louder than speech | **59% caught** |
| Snap at the same peak level as speech | **26% caught** |
| Snap 10 dB quieter than speech | 14% caught |
| Read speech with no snaps | 1.3 false triggers per hour (7 in 5.4 hours; plausible range 0.5 to 2.7) |
| Typical delay | 0.25 seconds, before microphone and key-press delay |

**The main look-alikes were cans opening (15 of 40 clips), claps (12 of 79) and water drops (7 of 40).** Mouse clicks triggered 2 of 40, typing 1 of 77, and knocks and coughs none. Another developer's small study also found mouth pops scoring 0.88 to 0.94 as snaps ([TACT](https://github.com/NakyeongKimm/TACT/blob/main/docs/findings.md)). Applause is therefore a real risk in a talk.

Live results will probably be worse, because the recordings were mostly close and clean. The speech was read audiobooks, not a presentation. A simple loudness detector is no substitute: it caught 99% of isolated snaps but gave 280 to 1,129 false triggers per hour of speech.

## Each app needs the right key

**No single key is safe everywhere.** The helper should check which app is in front and do nothing in apps it does not know.

| App in front | Action | Evidence |
|---|---|---|
| Keynote, show playing | Right Arrow | [Apple](https://support.apple.com/guide/keynote/tanfde4a3e6d/mac) |
| PowerPoint, show playing | Right Arrow | [Microsoft](https://support.microsoft.com/en-us/topic/use-keyboard-shortcuts-to-deliver-powerpoint-presentations-1524ffce-bd2a-45f4-9a7f-f18b992b93a0) |
| Keynote or PowerPoint, editing | Nothing | Our choice: Right Arrow can move a selected object in Keynote |
| Preview | Page Down | [Apple](https://support.apple.com/guide/preview/keyboard-shortcuts-cpprvw0003/mac) |
| Pages | Page Down | [Apple](https://support.apple.com/guide/pages/tanc0ffef022/mac) |
| Safari | Page Down | [Apple](https://support.apple.com/guide/safari/keyboard-shortcuts-and-gestures-cpsh003/mac) |

These keys are documented, but none was tested here. Page Down moves about one screen. Gentler scrolling needs scroll-wheel events, which appear to follow the mouse pointer rather than the front window. Google Slides in a browser has no safe automatic rule yet.

**Two Keynote behaviours are untested.** First, Apple lists Fn-Down Arrow, the laptop form of Page Down, as "Go to last slide" during a show. That may be an error in Apple's table, but Right Arrow avoids the question. Second, sources disagree on whether Keynote's `current slide` value follows a playing show. This affects automatic testing, not the slide advance itself. The separate `playing` value, which the helper would use to spot a show, is marked deprecated and also needs a check.

Key presses go to the front app. If a video call window is in front, the snap will not reach the deck.

## Permissions are the likeliest setup problem

The helper needs **Microphone** access and permission to **send key presses**. Checking whether a show is playing adds an **Automation** approval for each of Keynote and PowerPoint.

**macOS 27.3 changes the key-press permission.** This Mac is on 27.2.1. The evidence varies in strength:

- **Apple states** that 27.3 splits the old permission into "Accessibility" and "System & App Protection Override", and shows an indicator while one app controls another ([release notes](https://developer.apple.com/documentation/macos-release-notes/macos-27_3-release-notes)). Users can approve specific apps, each set to "Ask First" or "At Any Time" ([Apple](https://support.apple.com/149699)).
- **Weaker evidence:** developer posts, read only as search excerpts, say sending keys falls under the override ([forum](https://developer.apple.com/forums/thread/860768?answerId=920049022)). Secondary sources say 27.3 came out on 14 December ([MetaWhisp](https://metawhisp.com/blog/system-app-protection-override-mac/)) and that existing approvals carry over ([DEV](https://dev.to/alanwest/macos-273-accessibility-warning-keeps-popping-up-dont-reset-your-permissions-55nj)).
- **Unknown:** how per-app approval treats this type of key press. If offered, "At Any Time" is the likely choice, since "Ask First" could interrupt a talk.

**Rebuilding the helper can also lose its permissions.** A default local ("ad hoc") signature identifies one exact build, so macOS cannot reliably recognise the next one ([Apple](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements)). One developer reports silent refusal even though Settings still showed access as on, fixed with a self-signed certificate ([write-up](https://nickboy-github-io.pages.dev/posts/tcc-cdhash-trap/)). This Mac has no signing certificate, so create a free one before the first real build.

## Where the research notes disagree

- **One key for everything:** the GitHub notes suggest Page Down could cover slides and documents. The app-control notes found the Keynote conflict above. This report follows the app-control notes.
- **Detector settings:** the GitHub notes suggest a 0.5 to 0.75-second window and two matching results, which they call untested. This report uses the benchmark's 1-second setting because it was measured.
- **Loudness check first:** the listening notes expect it to save processing. The benchmark found the cost already low and almost no accuracy gain, so leave it out.
- **Number of permissions:** the listening notes count two. Detecting a playing show adds Automation.

## Conclusion: prove the listening before building the rest

The uncertain part is your snap, in your room, while you speak. The key presses and menu switch are comparatively ordinary. Start with a listen-only prototype that logs snaps and presses nothing. If you want to snap mid-sentence and it misses most of them, stop there: a clicker or keyboard would serve you better.

### Choices only you can make

1. **Is a windowless menu bar helper acceptable?** If not, only Vocal Shortcuts or a lip pop in Hammerspoon remain realistic.
2. **One snap or two?** We suggest one. Two should reduce accidental triggers, but both must be heard, and it adds up to about half a second or more. It was not measured.
3. **Can a snap ever go back?** We suggest forward only, with the keyboard for going back. Using two snaps for "back" would delay every single snap while the helper waits for a second.
4. **Only in chosen apps?** We suggest yes: Keynote, PowerPoint, Preview, Pages and Safari.
5. **Is pausing to snap acceptable?** If not, this design is a poor fit.
6. **Is a full-screen jump right for documents?** Gentler scrolling is possible but riskier.

### Live tests that would prove it works

1. **No-code check:** try to teach Vocal Shortcuts a snap.
2. **Hearing:** at your normal distance, make 50 snaps in silence, 50 in pauses and 50 while talking. Count the hits.
3. **False triggers:** talk for an hour without snapping, then try claps, typing, a can opening and mouth pops.
4. **Slides:** on a deck without animations, confirm one snap moves exactly one slide in Keynote and PowerPoint, including with Presenter View and a second display. In Keynote, also check `playing`, `current slide` and Page Down.
5. **Documents:** confirm one snap scrolls Preview, Pages and Safari once, and does nothing in other apps.
6. **Switch and interruptions:** confirm the orange dot disappears when off. Check that listening survives sleep, a headset change and a video call.
7. **Permissions:** rebuild once and confirm access remains. Repeat the key tests on macOS 27.3.
