# GitHub repositories and Mac tools for finger snap control

Checked 2026-12-24. Stars, licence and last-commit date come from the GitHub API that day. "Licence: none" means GitHub reports no licence, so the code may be read but not legally copied. Detection details were read in source, not run: no third-party code was installed. Accuracy and latency of these projects were therefore NOT measured here.

## Which repositories detect finger snaps or claps, and what fits this goal?

### Takeaway
No repository found does the whole job (snap -> next slide or scroll, on a Mac, menu bar toggle only). The parts exist separately: `slingshot` and `airglide` (MIT, Swift) for snap detection, `snap-pro` (no licence) for a snap menu bar app that runs a script, and `clapperpod` (no licence) for a menu bar toggle that sends "next slide". Everything that does snap -> next slide is a Python script with no menu bar.

### Cited Findings

#### A. Closest matches
| Repo | Stars | Last commit | Licence | Language / platform | Menu bar on/off | What it triggers |
|---|---|---|---|---|---|---|
| [nicognaW/snap-pro](https://github.com/nicognaW/snap-pro) | 2 | 2025-06-30 | none | Swift, macOS | Icon with popover, but also a 900x700 window | Runs a user-chosen script or file |
| [mikispag/clapperpod](https://github.com/mikispag/clapperpod) | 1 | 2026-11-05 | none | Swift, macOS 13+ | Yes: "Enabled" item, no window | Right Arrow / Page Down / Space. Trigger is closing an AirPods case, NOT sound |
| [castor639/airglide](https://github.com/castor639/airglide) | 340 | 2026-12-21 | MIT | macOS app is Swift (GitHub labels repo C#, it has a Windows port) | Menu bar app | User-defined rules on snap or clap, inside a large AI assistant |
| [Giri-Aayush/slingshot](https://github.com/Giri-Aayush/slingshot) | 0 | 2026-07-21 | MIT | Swift, macOS | Per-feature toggles in menu bar | Snap wakes camera or takes screenshot; clap sleeps camera or mutes |
| [carelessdept/KnockKnock](https://github.com/carelessdept/KnockKnock) | 0 | 2026-10-22 | README says MIT, but no LICENSE file exists | Swift, macOS 27 | Popover plus 920x640 settings window | Double snap -> media keys, Shortcut, AppleScript, shell |
| [spartacus04/clap-to-advance](https://github.com/spartacus04/clap-to-advance) | 0 | 2026-06-30 | MIT | Python, Linux/Wayland | No, terminal | Right Arrow (next slide) |
| [Dodant/snap-point](https://github.com/Dodant/snap-point) | 1 | 2023-04-18 | Apache-2.0 | Python/Keras | No, terminal | Snap -> Space; clap -> Shift+N |
| [MasterCraft6969/Finger-Snap-Detector](https://github.com/MasterCraft6969/Finger-Snap-Detector) | 2 | 2025-05-28 | GPL-3.0 | Python | No; "p" key pauses | Space, "mainly used for powerpoint presentations" |

#### B. Detection method as read in source
- **snap-pro**: Apple `SNClassifySoundRequest(.version1)`; asks for a 0.2 s window, 0.9 overlap, 4096-frame tap — [SoundClassifier.swift L28-60](https://github.com/nicognaW/snap-pro/blob/stable/snap/SoundClassifier.swift). Fires when `finger_snapping` > 0.92 for 2 results in a row, re-arms below 0.3, cooldown 0.3 s — [AppState.swift L24-34, L79-107](https://github.com/nicognaW/snap-pro/blob/stable/snap/AppState.swift). Runs the script through `Process` (L121-164).
- **airglide**: same classifier, 0.75 s window, new result every 0.1 s (`overlapFactor = 1 - 0.1/window`). Snap needs confidence >= 0.99 in two results at most 0.16 s apart, then 0.8 s of quiet; clap needs 0.90. It rejects when music or speech confidence > 0.45 — [SoundMonitor.swift L7-23, L138-147, L250-263, L425-427](https://github.com/castor639/airglide/blob/main/Sources/Airglide/SoundMonitor.swift).
- **slingshot**: same classifier, `overlapFactor = 0.75`, window left at default, 1.2 s shared debounce, and it pins the built-in microphone when another device holds the default input — [Capture.swift L60-175](https://github.com/Giri-Aayush/slingshot/blob/main/Sources/Slingshot/Capture.swift). Thresholds: snap 0.5, clap 0.35, higher score wins — [SoundRouting.swift](https://github.com/Giri-Aayush/slingshot/blob/main/Sources/SlingshotCore/SoundRouting.swift).
- **KnockKnock**: no Apple classifier. Hand-written transient maths: peak over gate, crest factor >= 3.8, sound must not last over 3 buffers, 180 ms suppression after keyboard or mouse use, two snaps 110-550 ms apart, 850 ms cooldown — [SignalFeatures.swift](https://github.com/carelessdept/KnockKnock/blob/main/Sources/KnockKnock/SignalProcessing/SignalFeatures.swift), [GestureModels.swift](https://github.com/carelessdept/KnockKnock/blob/main/Sources/KnockKnock/Models/GestureModels.swift), [AcousticImpulseEngine.swift](https://github.com/carelessdept/KnockKnock/blob/main/Sources/KnockKnock/Engine/AcousticImpulseEngine.swift).
- **clap-to-advance**: volume only. 1024-sample blocks (~23 ms), peak > 0.35 and > 6x background, 0.8 s cooldown, key sent with Linux-only `ydotool` — [main.py L31-92](https://github.com/spartacus04/clap-to-advance/blob/master/main.py).
- **snap-point**: MFCC features into a Keras model on blocks of 1024*17 samples at 44.1 kHz (~0.39 s) — [final_v1.1.py](https://github.com/Dodant/snap-point/blob/master/src/final_v1.1.py). Trained on about 1,000 recordings from 12 people, augmented to 3,000; its docs name PowerPoint and Keynote "Next Slide" — [docs/README.md](https://github.com/Dodant/snap-point/blob/master/docs/README.md).
- **Finger-Snap-Detector**: FFT mean frequency 8-12 kHz plus energy jump of 10x, confirmed 0.2 s later, 5 s cooldown — [snapdetect.py L11-79](https://github.com/MasterCraft6969/Finger-Snap-Detector/blob/main/snapdetect.py). Bug visible in source: `def keyboard(...)` at L88 overwrites the imported `keyboard` module that `send_key` uses, so sending the key looks broken as published (not run).

#### C. Other detectors worth reading
| Repo | Stars / last commit / licence | Method in source |
|---|---|---|
| [Msuprune/SnapLauncher](https://github.com/Msuprune/SnapLauncher) | 1 / 2026-09-03 / MIT; Windows tray, Python | Best non-ML detector seen: 10 ms blocks; default peak 0.14, 9x noise floor, 3x previous blocks, >= 45% of energy above 2 kHz, must die within 120 ms, two snaps 100-700 ms apart — [detector.py](https://github.com/Msuprune/SnapLauncher/blob/main/app/detector.py). Has calibration and synthetic tests |
| [caraxces/agentpet-mac](https://github.com/caraxces/agentpet-mac) | 0 / 2026-11-29 / none; Swift | Apple classifier, 0.5 s window, 0.5 overlap, `finger_snapping` > 0.45; separates single from double snap by waiting 1.1 s — [SnapListener.swift](https://github.com/caraxces/agentpet-mac/blob/main/Sources/AgentPet/Home/SnapListener.swift), [HandControl.swift L36-45](https://github.com/caraxces/agentpet-mac/blob/main/Sources/AgentPet/Home/HandControl.swift) |
| [NakyeongKimm/TACT](https://github.com/NakyeongKimm/TACT) | 0 / 2026-04-15 / MIT; Swift | Apple classifier, 0.75 overlap; valuable for its published error log, see false triggers below |
| [voidengineer-911/whisky-claude](https://github.com/voidengineer-911/whisky-claude) | 0 / 2026-12-19 / AGPL-3.0; Swift menu bar | Apple classifier, any of several percussive labels >= 0.55, 1.5 s cooldown — [ClapDetector.swift](https://github.com/voidengineer-911/whisky-claude/blob/master/WhiskyClaude/ClapDetector.swift) |
| [tlqhrm/ImHear](https://github.com/tlqhrm/ImHear) | 3 / 2026-05-19 / MIT; Swift menu bar | Detects speech, not snaps, but is a clean MIT example of status item + enable toggle + `SNClassifySoundRequest` (0.5 s window, 0.5 overlap) — [main.swift L1176](https://github.com/tlqhrm/ImHear/blob/master/ImHear/main.swift) |
| [llami-team/wake-me](https://github.com/llami-team/wake-me) | 28 / 2025-02-03 / MIT; browser | TensorFlow.js speech-commands model, score > 0.95 — [vanilla.ts](https://github.com/llami-team/wake-me/blob/main/src/vanilla.ts) |
| [imajoriri/finger-snap](https://github.com/imajoriri/finger-snap) | 14 / 2018-12-09 / none; Python, tested on macOS 10.14 | Peak > 0.3, then FFT into an old TensorFlow 1 model, probability >= 0.5 — [detection_only.py](https://github.com/imajoriri/finger-snap/blob/master/detection_only.py) |
| [gacktomo/finger-snap-controller](https://github.com/gacktomo/finger-snap-controller) | 4 / 2016-12-23 / MIT; Python on Mac (osascript) | Any sample > 30000 of 32767, i.e. any very loud sound; toggles mute — [mic.py](https://github.com/gacktomo/finger-snap-controller/blob/master/mic.py) |
| [gayatri1085/Finger-Snap-detection](https://github.com/gayatri1085/Finger-Snap-detection) | 0 / 2026-02-17 / none | Mean volume > 0.5 only — [snap.py](https://github.com/gayatri1085/Finger-Snap-detection/blob/main/snap.py) |
| [CokieForever/snap-detector](https://github.com/CokieForever/snap-detector) | 11 / 2013-05-21 / GPL-2.0; C | Source not read; dead since 2013 |

#### D. Clap projects (not snap; mostly launchers)
- [MateuszMlynekHub/launcher](https://github.com/MateuszMlynekHub/launcher): 137 stars, 2026-04-09, no licence, Windows tray. PANNs neural network; its default trigger set includes "Finger snapping", threshold 0.12, 3 s cooldown — [workspace.py L701-718](https://github.com/MateuszMlynekHub/launcher/blob/master/workspace.py).
- [xdevdev/ClapToChange](https://github.com/xdevdev/ClapToChange): 0 stars, 2021-01-24, MIT. Claps -> slides by RMS volume.
- [kingsleyjudewin/presentai-remote](https://github.com/kingsleyjudewin/presentai-remote): 0 stars, 2026-11-29, no licence. Clap -> next slide, double clap -> previous, but needs ESP32 hardware and a Google Slides extension (README only).
- Metadata only, detection source not read in full: [tom-s/clap-detector](https://github.com/tom-s/clap-detector) (57 stars, last code commit on default branch 2021-03-10, no licence, Node), [nikhiljohn10/pi-clap](https://github.com/nikhiljohn10/pi-clap) (80, 2020-11-21, MIT, Raspberry Pi), [TzurSoffer/clapDetection](https://github.com/TzurSoffer/clapDetection) (24, 2026-04-11, MIT), [Yutarop/two_claps_open](https://github.com/Yutarop/two_claps_open) (45, 2025-06-26, MIT), [scAIentist/jarvis-clap](https://github.com/scAIentist/jarvis-clap) (4, 2026-11-13, none; clap threshold 0.35, gap 0.08-0.7 s), [denkhub-io/clapper](https://github.com/denkhub-io/clapper) (5, 2026-04-10, MIT), [daweedm/bash-clap](https://github.com/daweedm/bash-clap) (3, 2017-03-21, GPL-3.0).

#### E. Building blocks and mature platforms
- **[Hammerspoon](https://github.com/Hammerspoon/hammerspoon)**: 16,606 stars, MIT, last commit 2026-11-22, latest release 1.1.1 (2026-02-26). Its `hs.noises` module recognises only "sssss" and lip pops, not snaps. Its author uses "sss" to scroll down and pop to scroll up — [noises.lua](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/noises/noises.lua). It works on 512-sample blocks at 44.1 kHz (~12 ms) with an FFT template match — [detectors.h](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/noises/detectors.h), [detectors.cpp](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/noises/detectors.cpp).
- **[Talon](https://talonvoice.com)**: closed-source, macOS/Windows/Linux. Home page advertises "Pop to click, hiss to scroll". Version 1.0 (2026-09-20) added `noise(pop)` and `noise(dental_click)` bindings; Parrot integration recognises custom noises — [changelog](https://talonvoice.com/dl/latest/changelog.html). No built-in snap was found in the changelog.
- **[chaosparrot/parrot.py](https://github.com/chaosparrot/parrot.py)**: 167 stars, MIT, 2026-12-20, Python. Train your own noise recogniser and map it to keys. README lists macOS.
- **[georgemandis/cacophony](https://github.com/georgemandis/cacophony)**: 1 star, 2026-06-13, no licence, Zig. Command-line wrapper around Apple's classifier, installable with Homebrew, with a `listen` mode.
- **[arraypress/swift-sound-classifier](https://github.com/arraypress/swift-sound-classifier)**: 1 star, 2026-10-24, MIT, Swift wrapper around the same classifier (source not read).

#### F. Commercial and older Mac tools
- **ClapSnap**: macOS menu bar app; double clap or double snap opens a set of apps; EUR 4.50 one-time; founded April 2026 — [TrustMRR listing](https://trustmrr.com/startup/clapsnap). A third-party listing; the product's own site did not resolve on 2026-12-24.
- **iClapper Pro**: 2012 paid Mac app, one to three claps, adjustable loudness, actions in AppleScript — [Lifehacker Japan, 2012-06-19](https://www.lifehacker.jp/article/120619iclapper/).
- **False friends**: [deniza-png/snap](https://github.com/deniza-png/snap) (135 stars) is a Chrome extension for Google Meet; "snap" window managers are unrelated.

### Inferences
- The shortest safe route is a very small menu bar helper: slingshot or airglide's MIT detection approach plus a key press. That is technically still "an app" to macOS (it needs its own microphone and Accessibility permission), but it has no window. Hammerspoon alone cannot hear snaps.
- Snap-pro could do the job today only by pointing it at a script that presses Right Arrow. It opens a window, is unlicensed, and its thresholds are unproven.

### Gaps
- GitHub search is incomplete; private, renamed or poorly described projects would be missed.
- Whether ClapSnap still sells, and whether iClapper still exists, could not be confirmed. The hackathon project [Snappy](https://devpost.com/software/snappy-x8t4wq) returned HTTP 403.

## Do they listen continuously, what do they trigger, and is there a toggle?

### Takeaway
Yes: every audio project whose source was read keeps the microphone stream open while enabled, and "off" means stopping it. None was seen using a wake step before the snap.

### Cited Findings
- Turning off is a real stop in the Swift projects: remove the tap, stop `AVAudioEngine`, remove requests — [slingshot Capture.swift `stop()`](https://github.com/Giri-Aayush/slingshot/blob/main/Sources/Slingshot/Capture.swift), [snap-pro L75-85](https://github.com/nicognaW/snap-pro/blob/stable/snap/SoundClassifier.swift).
- While listening, macOS shows the orange microphone indicator; stopping the engine removes it — [KnockKnock KNOWN_ISSUES](https://github.com/carelessdept/KnockKnock/blob/main/Documentation/KNOWN_ISSUES.md).
- Slide control: clapperpod posts a `CGEvent` key press (Right Arrow, Page Down or Space) to the frontmost app and needs Accessibility permission — [KeySender.swift](https://github.com/mikispag/clapperpod/blob/main/Sources/ClapperPod/KeySender.swift). Its README names Keynote, PowerPoint, Google Slides and PDF viewers, and says it was tested on macOS 27 with a PowerPoint slide show — [README](https://github.com/mikispag/clapperpod).
- Clapperpod has no window (`.accessory` policy, `NSStatusItem`, "Enabled" menu item) — [AppDelegate.swift](https://github.com/mikispag/clapperpod/blob/main/Sources/ClapperPod/AppDelegate.swift).
- Rebuilding with an ad hoc signature makes macOS forget the Accessibility grant; a stable signing identity avoids it — [clapperpod README](https://github.com/mikispag/clapperpod).

### Inferences
- One key could cover both uses: Page Down advances most slide shows and scrolls most documents. Not tested per app here.
- Clapperpod is the best design model for the toggle, but it has no licence: rewrite the idea, do not copy the code, or ask the author.

### Gaps
- Battery and CPU cost was not measured. KnockKnock claims 0.35-0.65% idle CPU for its own maths-based detector, which is the author's figure and does not apply to Apple's classifier.

## What do code and issues reveal about false triggers and latency?

### Takeaway
False triggers are the main risk: claps, mouth pops, typing and chair noises are repeatedly confused with snaps. Projects respond with very high thresholds, two matching results, cooldowns, or a required double snap. The classifier window sets the latency.

### Cited Findings
- **Window trap, checked on this Mac (macOS 27)**: a request for a 0.2 s or 0.25 s window is silently changed to 0.5 s, and the default window is 3.0 s. This was a short local Swift check of Apple's `SNClassifySoundRequest` ([API page](https://developer.apple.com/documentation/soundanalysis/snclassifysoundrequest)), not from the page. So snap-pro's requested 0.2 s ([L29](https://github.com/nicognaW/snap-pro/blob/stable/snap/SoundClassifier.swift)) is really 0.5 s.
- slingshot, TACT and whisky-claude never set the window, so on this OS they use 3.0 s. TACT's notes say "~1 second" ([findings.md](https://github.com/NakyeongKimm/TACT/blob/main/docs/findings.md)) and whisky-claude says 500 ms ([ClapDetector.swift L7](https://github.com/voidengineer-911/whisky-claude/blob/master/WhiskyClaude/ClapDetector.swift)); both disagree with the local check.
- TACT logged Apple's `finger_snapping` scores for sounds that were NOT snaps: mouth pops 0.878-0.939, crisp claps up to 0.939 in one table, soft claps 0.512-0.666, tongue clicks 0.540-0.810 — [findings.md](https://github.com/NakyeongKimm/TACT/blob/main/docs/findings.md). Very small study (4 participants across sessions), and it did not test real finger snaps.
- airglide's source says "Short bursts of clapping can resemble a finger snap at their edges", its reason for 0.99 — [SoundMonitor.swift L13-14](https://github.com/castor639/airglide/blob/main/Sources/Airglide/SoundMonitor.swift).
- slingshot calls a snap and a clap "near-identical transients", and warns that a far-field Bluetooth speaker microphone hears neither — [SoundRouting.swift](https://github.com/Giri-Aayush/slingshot/blob/main/Sources/SlingshotCore/SoundRouting.swift), [README](https://github.com/Giri-Aayush/slingshot).
- wake-me has an open issue: on MacBooks it reacts to typing and to leaning back in a chair — [issue #1](https://github.com/llami-team/wake-me/issues/1).
- whisky-claude's author dropped double-clap detection as unreliable with Apple's classifier — [ClapDetector.swift L5-12](https://github.com/voidengineer-911/whisky-claude/blob/master/WhiskyClaude/ClapDetector.swift).
- Hammerspoon's documentation says "sss" has "often" false positives, since it occurs in speech, while the lip pop is "almost zero" — [noises.lua](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/noises/noises.lua). After macOS Mojave it went silent because of a missing microphone permission prompt, fixed 2019 — [issue #2011](https://github.com/Hammerspoon/hammerspoon/issues/2011).
- Requiring a double snap adds waiting: KnockKnock allows up to 550 ms, SnapLauncher up to 700 ms between snaps (sources above).

### Inferences
- Thresholds across Apple-classifier projects run from 0.45 to 0.99, so none is a trusted default. It must be calibrated on the user's Mac, room and snap.
- Useful combination for a presenter: 0.5-0.75 s window with a result every ~0.1 s, two matching results, snap must beat clap and speech, ~1 s cooldown, and ignore sounds shortly after typing. Untested as a set.
- A double snap is safer in a live talk (applause, a dropped pen) at the cost of up to ~0.5 s more delay.
- KnockKnock's "zero-false-positive" claim relies on the accelerometer and covers knocks. In fusion mode its snap path accepts nearly any short sharp sound that does not shake the laptop.

### Gaps
- No repository publishes a measured hit rate, false-trigger rate or end-to-end delay for real finger snaps.

## Which to reuse, which only to reference, which are dead?

### Takeaway
Reuse code from slingshot, airglide, ImHear and SnapLauncher (all MIT). Copy only ideas from clapperpod, snap-pro and agentpet-mac (no licence). Skip the rest.

### Cited Findings
- **Reusable (MIT)**: [slingshot](https://github.com/Giri-Aayush/slingshot) detector and microphone pinning; [airglide](https://github.com/castor639/airglide) gate logic; [ImHear](https://github.com/tlqhrm/ImHear) menu bar plus classifier shell; [SnapLauncher](https://github.com/Msuprune/SnapLauncher) lightweight detector and calibration (would need porting from Python).
- **Reference only (no licence)**: [clapperpod](https://github.com/mikispag/clapperpod), [snap-pro](https://github.com/nicognaW/snap-pro), [agentpet-mac](https://github.com/caraxces/agentpet-mac), [KnockKnock](https://github.com/carelessdept/KnockKnock) (MIT claimed in README, LICENSE file missing).
- **Reference only (other reasons)**: [TACT](https://github.com/NakyeongKimm/TACT) for error data; [clap-to-advance](https://github.com/spartacus04/clap-to-advance) (Linux key sending, volume-only detection); [whisky-claude](https://github.com/voidengineer-911/whisky-claude) (AGPL).
- **Alternative without snaps**: [Hammerspoon](https://github.com/Hammerspoon/hammerspoon) lip pop is maintained and scriptable today, but the user would pop their lips instead of snapping.
- **Dormant (no commits for over 3 years)**: [snap-detector](https://github.com/CokieForever/snap-detector) 2013, [finger-snap-controller](https://github.com/gacktomo/finger-snap-controller) 2016, [thume.popclick](https://github.com/trishume/thume.popclick) 2016 (superseded by `hs.noises`), [bash-clap](https://github.com/daweedm/bash-clap) 2017, [imajoriri/finger-snap](https://github.com/imajoriri/finger-snap) 2018, [pi-clap](https://github.com/nikhiljohn10/pi-clap) 2020, [ClapToChange](https://github.com/xdevdev/ClapToChange) 2021, [snap-point](https://github.com/Dodant/snap-point) 2023.

### Inferences
- Adoption of every snap-to-action Mac project except airglide is close to zero, so treat them as examples, not proven products.

### Gaps
- None of the code was built or run on macOS 27, so compatibility is unverified. Only clapperpod's README and KnockKnock claim macOS 27 use.
