# Slide and scroll control: what one snap should send, per app

Checked 2026-12-24. This Mac: macOS 27.2.1 (26B131), SDK MacOSX27.2. Installed: Keynote 14.5 (`com.apple.iWork.Keynote`), Keynote Creator Studio 16.0 (`com.apple.Keynote`), PowerPoint 16.118, Word 16.118, Pages 14.5 and 16.0, Preview 11.0, Safari 27.2, Chrome 159.

**Nothing here was run live.** No app was launched or controlled and no event was sent. "Documented" means a vendor page, SDK header or installed scripting dictionary says so. "Unverified" means it needs a live test.

Local sources (cited by short name):
- [KN.sdef](file:///Applications/Keynote.app/Contents/Resources/Keynote.sdef); the Creator Studio copy differs only by one added transition type
- [PPT.sdef](file:///Applications/Microsoft%20PowerPoint.app/Contents/Resources/PowerPoint.sdef)
- [Word.sdef](file:///Applications/Microsoft%20Word.app/Contents/Resources/Word.sdef)
- [CGEvent.h](file:///Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/System/Library/Frameworks/CoreGraphics.framework/Headers/CGEvent.h) and CGEventTypes.h beside it
- [StandardKeyBinding.dict](file:///System/Library/Frameworks/AppKit.framework/Resources/StandardKeyBinding.dict)

## Which key or event works in each app, and is one key safe everywhere?

### Takeaway
No single key is safe everywhere. Use two actions: **Right Arrow when a slideshow is playing, Page Down when a document is in front.** Two traps: Apple lists Fn-Down Arrow (which is Page Down on a Mac laptop) as "Go to last slide" while Keynote is presenting, and Right Arrow nudges a selected object while a deck is being edited.

### Cited Findings

| App and state | Send | Documented effect | Edit risk | Status |
|---|---|---|---|---|
| Keynote, playing | Right Arrow, or Apple Event `show next` | Right Arrow or Down Arrow: "Advance to the next slide or build" — [Apple](https://support.apple.com/guide/keynote/tanfde4a3e6d/mac). `show next`: "Advance one build or slide" — KN.sdef | None documented | Documented, not run |
| Keynote, playing: do NOT use Page Down | - | "Go to last slide: End or Fn-Down Arrow" — [Apple](https://support.apple.com/guide/keynote/tanfde4a3e6d/mac); Fn-Down Arrow is Page Down — [Apple](https://support.apple.com/en-us/102650) | Could jump to the end | Documented conflict, not run |
| Keynote, playing: avoid Space | - | Advances — [Apple](https://support.apple.com/guide/keynote/tan72233051/mac); but Space is also "Play the video" — [Apple](https://support.apple.com/guide/keynote/tanfde4a3e6d/mac) | None | Documented |
| Keynote, editing | Page Down | "Move to the next slide: Fn-Down Arrow or Page Down" — [Apple](https://support.apple.com/guide/keynote/tanfde4a3e6d/mac) | Right Arrow moves a selected object one point (same page) | Documented |
| PowerPoint, slideshow | Right Arrow, or Apple Event `go to next slide` | N, Page Down, Right Arrow, Down Arrow, Space all do "next animation or advance to the next slide" (macOS tab) — [Microsoft](https://support.microsoft.com/en-us/topic/use-keyboard-shortcuts-to-deliver-powerpoint-presentations-1524ffce-bd2a-45f4-9a7f-f18b992b93a0) | None in the slide window | Documented, not run |
| PowerPoint, editing | Page Down | Not confirmed for Mac; the Microsoft Mac editing table was not read | Avoid Right Arrow and Space | Unverified |
| Google Slides, presenting | Right Arrow | "Next: Right arrow" (Mac table). Google does not list Page Down or Space for presenting — [Google](https://support.google.com/docs/answer/1696717?hl=en) | None | Documented |
| Google Slides, editing | Nothing, or scroll wheel | Down Arrow moves to the next slide in the film strip; arrow keys nudge a selected shape one pixel — [Google](https://support.google.com/docs/answer/1696717?hl=en) | Right Arrow can move a shape | Documented |
| Preview | Page Down | "Scroll down one screen at a time or view the next image" — [Apple](https://support.apple.com/guide/preview/keyboard-shortcuts-cpprvw0003/mac) | None documented | Documented |
| Preview, one whole page | Option-Down Arrow | "Move to next page" — same page | None documented | Documented |
| Pages | Page Down | "Scroll down one page without moving the insertion point" — [Apple](https://support.apple.com/guide/pages/tanc0ffef022/mac) | None. Option-Page Down moves the insertion point | Documented |
| Word | Page Down, or Apple Event `page scroll` / `large scroll` | "Move the cursor by scrolling the document view down by one screen" (Mac table) — [Microsoft](https://support.microsoft.com/en-us/office/keyboard-shortcuts-in-word-95ef89dd-7142-4b50-afb2-f762f663ceb2) | No text change, but the cursor moves and a selection would be lost (inference) | Documented |
| Safari | Page Down | "Scroll down a screen: Page Down or Space bar" — [Apple](https://support.apple.com/guide/safari/keyboard-shortcuts-and-gestures-cpsh003/mac) | Space types a space if a text field has focus (inference) | Documented |

- AppKit's default binding maps plain Page Down to `scrollPageDown:` and Option-Page Down to `pageDown:`. Right Arrow maps to `moveRight:`, a cursor move, not a scroll — StandardKeyBinding.dict (current system file).
- Key codes: Right Arrow 0x7C (124), Page Down 0x79 (121), Space 0x31 (49) — HIToolbox `Events.h`, SDK 27.2.

### Inferences
- Space is the worst choice: it is a printing character, so in Word, Pages or a web form it types a space or replaces the selection.
- Page Down is the safest **document** key. Right Arrow is the only key every vendor documents for a **playing slideshow**.
- Snap should do nothing in unknown apps, or be limited to an allow-list. Page Down in a chat box or spreadsheet is harmless to content but moves the view.
- A smaller, "scroll a bit" step needs a scroll-wheel event or Word's `small scroll`; Page Down always moves about one screen.

### Gaps
- Does Page Down really jump to the last Keynote slide on 14.5 and 16.0? Apple's table may contain an error, since Fn-Right Arrow is normally End. Test before relying on either reading. Right Arrow avoids the question.
- Page Down in a presenting Google Slides window: only a [third-party vendor](https://www.magicslides.app/google-slides-remote) claims it works.
- Page Down with focus in the Preview sidebar, or in a web app with its own scroll area (Google Docs), is unverified.

## Keyboard events, scroll-wheel events or Apple Events: reliability, permissions, frontmost?

### Takeaway
Keyboard events cover every app with one permission, but go to whatever is in front. Apple Events reach Keynote, PowerPoint and Word precisely and report state, but need an approval per app, and Preview offers no scroll command. Simplest design: keyboard events for the action; Apple Events only to detect a playing show and to prove the slide moved.

### Cited Findings

| Method | Permission | Target app must be in front? | Notes |
|---|---|---|---|
| `CGEventPost` keyboard | Event-posting access, granted through the Accessibility area | Yes in practice: key events go to the key window's first responder — [Apple, archived](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/EventOverview/EventArchitecture/EventArchitecture.html) | Check and request with `CGPreflightPostEventAccess` / `CGRequestPostEventAccess` (10.15+) — CGEvent.h |
| `CGEventPostToPid` | Same | Meant for a chosen process — CGEvent.h (10.11+) | Reliability for background windows unverified |
| Scroll-wheel event | Same | No, but the pointer must be over the target (next section) | Line or pixel units; about 10 pixels per line by default — CGEvent.h |
| Apple Events | Automation, one approval per target app | No for the scripting commands (inference from the dictionaries) | `AEDeterminePermissionToAutomateTarget` can check or prompt; the target must be running, and it returns `errAEEventWouldRequireUserConsent` if not yet approved — SDK `AppleEvents.h` |

- Keynote commands: `show next`, `show previous`, `start`, `stop` — KN.sdef.
- PowerPoint: `go to next slide` takes a `slide show view`, reached as `slideshow view` of a `slide show window` — PPT.sdef.
- Word: `page scroll`, `large scroll` (screens) and `small scroll` (lines), each with a `down` count — Word.sdef.
- Preview ships no .sdef of its own, and no scroll or page-turn command was found (bundle inspected).
- Hammerspoon uses the same mechanism: `CGEventPost(kCGSessionEventTap, …)` by default, and the deprecated `CGEventPostToPSN` when given an app. Its comment says the HID tap made no visible difference — [source](https://raw.githubusercontent.com/Hammerspoon/hammerspoon/master/extensions/eventtap/libeventtap_event.m). Its `keyStroke` helper waits 200 ms between key-down and key-up — [source](https://raw.githubusercontent.com/Hammerspoon/hammerspoon/master/extensions/eventtap/eventtap.lua).

**macOS 27.3 changes the permission step (this Mac is still on 27.2.1):**
- 27.3 splits "Device Control and Data Access" into **System & App Protection Override** and **Accessibility**, and shows an indicator while one app controls another through the override — [Apple 27.3 release notes](https://developer.apple.com/documentation/macos-release-notes/macos-27_3-release-notes).
- The Accessibility area is for apps entitled to provide assistive technologies; other apps get the override label — [Apple enterprise notes](https://support.apple.com/en-us/148830).
- The user can approve only specific apps and set each to "Ask First" or "At Any Time" — [Apple, 2026-11-16](https://support.apple.com/149699).
- 27.3 was reportedly released 2026-12-14 — [MetaWhisp, secondary](https://metawhisp.com/blog/system-app-protection-override-mac/).
- Existing approvals reportedly stay in effect after the update — [DEV post quoting Apple, secondary](https://dev.to/alanwest/macos-273-accessibility-warning-keeps-popping-up-dont-reset-your-permissions-55nj).
- Developers report that event posting falls under the override in 27.3 betas — [forum thread 860768](https://developer.apple.com/forums/thread/860768?answerId=920049022), [forum thread 859368](https://developer.apple.com/forums/thread/859368). Read only as search excerpts; the pages blocked automated reading.

### Inferences
- On 27.3 the user should pick "Choose Apps", list only the presentation and document apps, and set each to "At Any Time". "Ask First" would interrupt a talk.
- An Apple-Events-only build could avoid the override but would lose Preview. Whether 27.3 changed Automation prompts was not established.
- Address Keynote by bundle ID, not name, because two Keynotes are installed. A [2020 thread](https://macscripter.net/t/inconsistency-advancing-keynote-slide/72749) (Keynote 10.1) also fixed error -1708 that way.

### Gaps
- No source gives measured reliability or latency for any of the three methods.
- Whether per-app approval on 27.3 filters `CGEventPost` to the session, or only `postToPid` and the Accessibility API, is unknown.

## How does a scroll-wheel event choose its target?

### Takeaway
By pointer position, not by key window. During a talk the pointer may be on another display, so a scroll event is the riskier default.

### Cited Findings
- "Scroll events are delivered to the view under the mouse cursor"; the first responder is not involved — [Apple cocoa-dev list, 2015](https://lists.apple.com/archives/cocoa-dev/2015/Jun/msg00467.html). Old; read as a search excerpt only.
- Safari scrolls the window under the cursor whichever app has focus — [Mozilla bug 1046243](https://bugzilla.mozilla.org/show_bug.cgi?id=1046243). Old; search excerpt only.
- Events carry the fields `kCGMouseEventWindowUnderMousePointer` and `…ThatCanHandleThisEvent` — CGEventTypes.h, SDK 27.2.
- Some views reject synthetic scroll events: a virtual-machine view ignored them — [Apple forum 766014](https://developer.apple.com/forums/thread/766014) (search excerpt only).

### Inferences
- If gentle scrolling is wanted, set the event's location to the centre of the front window before posting. Whether that works without moving the real pointer is unverified.

### Gaps
- No current (macOS 26 or 27) Apple statement of the routing rule was found.

## How to tell a slideshow is playing, and read the slide number for a test?

### Takeaway
Keynote: read `playing`. PowerPoint: check for a `slide show window` and its `slide state`. Both expose the current slide number, so a test can read, send, wait, read again.

### Cited Findings
- Keynote `playing`: "Are any slideshows playing", read-only boolean on the application. It is hidden and sits in the Compatibility Suite of "deprecated" properties, in both installed Keynotes — KN.sdef.
- Keynote `current slide` of a document: "The currently selected slide, or the slide that would display if the presentation was started"; `slide number` is a read-only integer — KN.sdef.
- A public script reads `slide number of current slide` during playback and calls `show next` until it changes — [gist](https://gist.github.com/goldengrape/eb4359a6467c5196435e469708c95f11). In contrast, [rse/slideshow](https://github.com/rse/slideshow/blob/master/connector-osx-kn6.scpt) marks that same read "FIXME: wrong!" and could not detect play mode in Keynote 6. That repo was last pushed 2023-09.
- PowerPoint: application element `slide show window`; `slide state` is running, paused, black screen, white screen or done; `current show position` is a read-only integer; `presenter tool` has `current slide in show` — PPT.sdef.

Test snippets, written from the dictionaries and **never run**:
```applescript
-- Keynote (com.apple.Keynote for Creator Studio)
tell application id "com.apple.iWork.Keynote"
    if playing then return slide number of current slide of front document
end tell

-- PowerPoint
tell application id "com.microsoft.Powerpoint"
    if (count of slide show windows) > 0 then
        return current show position of slideshow view of slide show window 1
    end if
end tell
```

### Inferences
- Test on a deck **without builds**. `show next` and Right Arrow advance one build, so the slide number can correctly stay the same.
- Check that the app is running before scripting it; `tell application` can launch it.
- If Automation is refused, fall back to Page Down only in Preview, Pages, Word and Safari, and do nothing in Keynote.
- Google Slides has no scripting state. Chrome or Safari could report the tab address or title, but no documented rule for spotting presenting mode was found.

### Gaps
- Whether `current slide` follows the live show in Keynote 14.5 and 16.0. This is the first thing to test, because sources disagree.
- Whether PowerPoint 16.118 for Mac answers these properties correctly.

## What do Presenter View and a second display change?

### Takeaway
Right Arrow should still advance as long as the presentation app keeps keyboard focus. The risks are focus sitting on a Presenter View control, and Keynote playing "In Window".

### Cited Findings
- Keynote full screen hides the presenter display unless there is a second one; "In Window" gives two windows so other apps stay usable, and Space or Right Arrow starts it — [Apple](https://support.apple.com/guide/keynote/tan72233051/mac).
- In PowerPoint's Presenter View, Tab moves focus between controls, **Space activates the focused control**, and the Notes pane takes a Tab character as text — [Microsoft](https://support.microsoft.com/en-us/topic/use-keyboard-shortcuts-to-deliver-powerpoint-presentations-1524ffce-bd2a-45f4-9a7f-f18b992b93a0).
- `show next` was reported not to work when Keynote played "in Window", but worked in full screen when sent to the document — [MacScripter, Dec 2020, Keynote 10.1](https://macscripter.net/t/inconsistency-advancing-keynote-slide/72749). Old; may be fixed.
- PowerPoint has a separate `presenter view window` class, and a `show with presenter` setting — PPT.sdef.

### Inferences
- Another reason not to send Space. If the notes pane has focus, Right Arrow would only move the text cursor; `go to next slide` would not depend on focus.
- On a video call, the call app is often in front. Keyboard events then miss the deck, while Apple Events could still reach it.

### Gaps
- No live test with two displays; no source on focus after clicking in Presenter View.

## What breaks it: secure input, full screen, Spaces, rebuilds?

### Takeaway
The likeliest failure while building is losing permission after each rebuild. Sign with one stable identity. Secure input is documented to block key *listening*; nothing found says it blocks key *posting*.

### Cited Findings
- **Rebuilds:** ad hoc signed code ("Sign to Run Locally") has an identity "tied to that specific version of the code", so macOS "can't reliably track" it — [Apple TN3127](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements). Apple's engineer advises a stable signing identity, not unsigned or ad hoc — [forum 795739](https://developer.apple.com/forums/thread/795739) (search excerpt).
- **Secure input:** while any process has it on, the system stops passing key events to intercept processes — [Apple TN2150, archived and no longer updated](https://developer.apple.com/library/archive/technotes/tn2150/_index.html). `IsSecureEventInputEnabled()` returns true even when another process turned it on — SDK `CarbonEventsCore.h`.
- **27.3 bug, listed as fixed:** apps with the override could have trouble interacting with Safari and other WebKit apps — [Apple release notes](https://developer.apple.com/documentation/macos-release-notes/macos-27_3-release-notes).

### Inferences
- A snap listener uses the microphone, not a key tap, so TN2150's limit does not apply to hearing the snap. Skipping the action while secure input is on is a cheap safeguard against typing near a password field.
- Full screen and Spaces should not matter for keyboard events, because the active app still has the key window. Scroll events depend on what is under the pointer on the visible Space.
- A Terminal-run script takes its permission from the host app (Terminal, for example), not from itself. Not sourced here.

### Gaps
- No source confirms or denies that `CGEventPost` works while secure input is on.
- No source found on full screen or Spaces specifically.

### Recommended logic (inference from everything above)
1. If Keynote is in front: `playing` true → Right Arrow; otherwise → Page Down.
2. If PowerPoint is in front: a slide show window exists → Right Arrow; otherwise → Page Down (test first).
3. If Preview, Pages, Word or Safari is in front → Page Down.
4. Browser with Google Slides: no safe automatic answer. Page Down is unconfirmed while presenting and Right Arrow can nudge a shape while editing. Offer a manual "slides mode", or test Page Down.
5. Anything else → do nothing.

Live tests needed, in order: Keynote `current slide` while playing; Right Arrow in Keynote and PowerPoint; Page Down in Preview, Pages, Word and Safari; Page Down in presenting Google Slides; two displays with Presenter View; one repeat on macOS 27.3.
