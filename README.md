<p align="center">
  <img src="assets/hero.svg" alt="Animation: a finger snap spikes in a sound trace, and the slide on a Mac screen moves to the next one." width="100%">
</p>

Snap is a menu bar switch for the Mac. While it is on, one finger snap moves your slideshow forward or scrolls your document down. While it is off, the microphone is released.

It has no window and no Dock icon. Sound is analysed on your Mac by Apple's built-in classifier, and nothing is recorded or sent anywhere.

## What one snap does

<p align="center">
  <img src="assets/one-snap.svg" alt="Animation of three cases: a playing show moves to the next slide, a document moves down one screen, and a deck being edited does not move." width="100%">
</p>

| In front | One snap |
|---|---|
| Keynote or PowerPoint, show playing | Next slide |
| Preview, Pages or Safari | Down about one screen |
| Keynote or PowerPoint, editing | Nothing, so it cannot move your objects |
| Any other app | Nothing |

Snaps only go forward. Use the keyboard to go back.

## Install

You need Apple's command line tools (`xcode-select --install`). Snap has only been tested on macOS 27.2 with Apple silicon.

```sh
gh repo clone reshmanth-sai/fingersnap
cd fingersnap
./build.sh
```

This builds Snap, installs it as `/Applications/Snap.app` and opens it. Then:

1. Click the waveform icon in the menu bar and choose **Listen for Snaps**.
2. Allow **Microphone**, to hear snaps, and **Accessibility**, to press keys.
3. Open Keynote or PowerPoint and allow Snap to control it. Snap only asks whether a show is playing.

To open Snap at login, run this once. It still starts switched off.

```sh
/Applications/Snap.app/Contents/MacOS/Snap --open-at-login
```

<details>
<summary><b>Keep your permissions when you rebuild</b></summary>

<br>

macOS ties permissions to an app's signature. Without a certificate, every build looks like a new app and you must approve it again.

To avoid that, create a self-signed certificate of type **Code Signing** named exactly `Snap Local Signing`, using Certificate Assistant in Keychain Access. `build.sh` finds it by name. If macOS asks whether `codesign` may use the key, choose **Always Allow**.

</details>

## How well it hears

Measured on public recordings, not a live microphone, so expect somewhat lower numbers in a real room.

| | Result |
|---|---|
| Single snaps caught | 97.7% of 133 clips |
| Single snaps counted twice | None |
| Closest reliable spacing between snaps | About 0.75 s |
| Typical delay after a snap | About 0.2 s, before the key press |
| False triggers while someone talks | 1.9 per hour, over 5.4 hours of read speech |

**Snap in a pause, not mid-sentence.** Speech hides snaps. In a test with a slightly slower setting, only 26% were caught when the snap was as loud as the voice.

**Watch out for look-alikes.** Some claps, opening cans and water drops also count as snaps, so applause can move a slide. Switch Snap off before the clapping starts.

## How it works

1. The microphone feeds Apple's [SoundAnalysis](https://developer.apple.com/documentation/soundanalysis) classifier, which already knows the label `finger_snapping`.
2. It scores half a second of sound, eight times a second. A score of 0.8 or more is a snap.
3. High scores less than 0.4 s apart belong to the same snap, so one snap counts once.
4. Snap checks which app is in front, then sends Right Arrow, Page Down or nothing.

| File | What it is |
|---|---|
| [`Snap.swift`](Snap.swift) | The whole app |
| [`build.sh`](build.sh) | Builds, signs, checks and installs it |
| [`snap-test.swift`](snap-test.swift) | Logs the snaps your microphone hears and presses no keys |
| [`reports/`](reports), [`research_notes/`](research_notes) | The research, including the first benchmark, run with a one-second window |

To see how well it hears you in your own room, run `./snap-test.swift` and start snapping.

## Licence

[MIT](LICENSE)
