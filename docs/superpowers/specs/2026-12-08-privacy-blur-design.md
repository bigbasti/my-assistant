# Privacy blur toggle and "NOT SHARED" indicator

## Intent

Let the user hide the panel's contents from people looking over their shoulder with one click, and show at a glance during a Teams, Zoom or Meet share whether the panel is visible to viewers.

## Goals

- The eye in the Messages header becomes a button. Clicking it toggles between `eye` and `eye.slash`.
- With `eye.slash`, every notification card, event card and to-do (including an open to-do note) stays in place but is blurred until it can't be read. Clicking again removes the blur.
- While a screen share or recording is running, a label sits in the header row between the eye and the status dots, centered in that free space:
  - "NOT SHARED" when *Hide panel from screen sharing* is on.
  - an orange "SHARED" warning when that setting is off.
  - no label when nothing is capturing the screen.

## Non-goals

- Hover-to-peek while blurred.
- Naming which app is sharing.
- Automatically blurring when a share starts.

## Anti-goals

- Never claim "NOT SHARED" when the panel is actually visible to viewers.
- Never require a new permission prompt.

## Approaches

1. **System capture signal (chosen).** The undocumented `CGSIsScreenWatcherPresent` / `SLSIsScreenWatcherPresent`, loaded at runtime with `dlsym`. It is true whenever any process captures the screen, needs no permission, and covers every sharing tool.
2. **Window-title matching.** Matches known windows: Zoom `zoom share toolbar window`, Teams `Sharing control bar`, Chromium `… is sharing your screen.` It needs Screen Recording permission, only catches listed tools, and titles vary by language.
3. **Both combined.** More code, plus a permission path to maintain.

The user chose 1. As my call, I'm adding a safety net: if neither symbol exists on a future macOS, the detector reports "not sharing" and shows no label rather than guessing. No title matching is used.

## Decided details

- **Detector:** `ScreenShareDetector` in `System/`.
  - It polls every 1 s.
  - "Sharing" turns on only after the signal has been true for about 2 s, so screenshot flicker is ignored. It turns off immediately.
  - It publishes `AppModel.isScreenCaptured`.
- **Blur state:** stored in a new `AppSettings.privacyBlur` field (default `false`), so a privacy-blurred panel stays blurred after a relaunch. *(My call.)*
- **What gets blurred:** headers, counts, status dots and the eye stay sharp. Blur is applied per card, with a radius of about 8 and animated. Cards remain clickable. *(My call.)*
- **Visibility of the eye:** the eye is now always visible. The "hidden from sharing" meaning moves to the new label.

## Left to the builder

The exact blur radius, the label's typography, and where the per-card blur modifier lives.
