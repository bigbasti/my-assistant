# Privacy Blur + "NOT SHARED" Indicator Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Messages-header eye a privacy-blur toggle and show a "NOT SHARED"/"SHARED" label while the screen is being captured.

**Architecture:** A persisted `AppSettings.privacyBlur` flag drives a per-card blur modifier. A `ScreenShareDetector` polls the private `CGSIsScreenWatcherPresent`/`SLSIsScreenWatcherPresent` (via `dlsym`) every 1 s, debounces through a pure `ShareDebouncer`, and writes `AppModel.isScreenCaptured`. A pure `shareLabel(capturing:hiddenFromSharing:)` picks the label text.

**Tech Stack:** Swift 6.2, SwiftUI, AppKit, Swift Testing (`swift run MyAssistantTests [--filter X]`).

**Spec:** `docs/superpowers/specs/2026-12-08-privacy-blur-design.md`

## Global Constraints

- No new permission prompts; no window-title matching.
- Missing private symbols → detector reports `false` (no label).
- Becomes "sharing" only after the signal is continuously true ≥ 2 s; turns off immediately. Poll interval 1 s.
- Label texts exactly `NOT SHARED` (setting on) and `SHARED` (orange, setting off).
- `privacyBlur` default `false`, persisted, decodes from old state without the key.
- Headers, counts, status dots and the eye are never blurred; cards remain clickable.

## Review Focus

- Old persisted JSON without `privacyBlur` → decodes, blur off (test in Task 1).
- Signal flickers true for < 2 s (screenshot) → no label (test in Task 2).
- Signal true, then false, then true again → the 2 s countdown restarts (test in Task 2).
- Setting "hide from sharing" off while sharing → "SHARED", never "NOT SHARED" (test in Task 1).
- Open to-do note editor (`TodoDetail`) must blur too, not only the row title (manual check in Task 3).

---

### Task 1: Setting + label logic

**Files:**
- Modify: `Sources/MyAssistantCore/Stores/Persistence.swift` (AppSettings field + decoder line)
- Create: `Sources/MyAssistantCore/UI/PrivacyBlur.swift`
- Test: `Tests/MyAssistantTests/PrivacyTests.swift`

**Interfaces:**
- Produces: `AppSettings.privacyBlur: Bool`; `enum ShareLabel: Equatable { case notShared, shared }`; `func shareLabel(capturing: Bool, hiddenFromSharing: Bool) -> ShareLabel?`

- [ ] **Step 1: Write failing tests** `privacyBlurDefaultsOffAndDecodesFromOldState` (decode `{"settings":{"playTone":false}}` → `!privacyBlur`; round-trip with `true` keeps `true`) and `shareLabelMatrix` (`(false,_)→nil`, `(true,true)→.notShared`, `(true,false)→.shared`).
- [ ] **Step 2: Run** `swift run MyAssistantTests --filter PrivacyTests` → compile failure.
- [ ] **Step 3: Implement** field + `decodeIfPresent(... ) ?? false`; `ShareLabel` and `shareLabel` in `PrivacyBlur.swift`.
- [ ] **Step 4: Run** same filter → PASS; full `swift run MyAssistantTests` → PASS.
- [ ] **Step 5: Commit** `feat: privacy blur setting and share label logic`.

### Task 2: Screen share detector

**Files:**
- Create: `Sources/MyAssistantCore/System/ScreenShareDetector.swift`
- Modify: `Sources/MyAssistantCore/App/AppModel.swift` (add `public var isScreenCaptured = false`, observable, not persisted)
- Modify: `Sources/MyAssistant/MyAssistantApp.swift` (lazy `shareDetector`, `start()` in both launch branches next to `sharingGuard.start()`)
- Test: `Tests/MyAssistantTests/PrivacyTests.swift`

**Interfaces:**
- Produces:
  - `struct ShareDebouncer { init(delay: TimeInterval = 2); mutating func update(signal: Bool, now: Date) -> Bool }`
  - `@MainActor final class ScreenShareDetector { init(model: AppModel, probe: @escaping () -> Bool = ScreenShareDetector.systemProbe); func start(); func stop(); nonisolated static func systemProbe() -> Bool }`

- [ ] **Step 1: Write failing tests** `debouncerIgnoresShortFlicker` (true at t0, t0+1 → false; false at t0+1.5; true at t0+2, t0+3.9 → false; t0+4 → true), `debouncerTurnsOffImmediately` (after reaching true, `update(false)` → false).
- [ ] **Step 2: Run** `swift run MyAssistantTests --filter PrivacyTests` → FAIL.
- [ ] **Step 3: Implement.** `ShareDebouncer` stores `trueSince: Date?`. `systemProbe` resolves `SLSIsScreenWatcherPresent` then `CGSIsScreenWatcherPresent` once via `dlsym(UnsafeMutableRawPointer(bitPattern: -2) /* RTLD_DEFAULT */, …)`, cast to `@convention(c) () -> Bool`; returns `false` if neither exists. Detector: 1 s `Timer` on main run loop, writes `model.isScreenCaptured` only when changed.
- [ ] **Step 4: Run** tests → PASS; `swift build` → success.
- [ ] **Step 5: Commit** `feat: detect active screen capture`.

### Task 3: Header button, label, blur

**Files:**
- Modify: `Sources/MyAssistantCore/UI/PrivacyBlur.swift` (add view modifier)
- Modify: `Sources/MyAssistantCore/UI/RootView.swift` (messages header, card blur, event blur)
- Modify: `Sources/MyAssistantCore/UI/TodoSection.swift` (row + detail blur)

**Interfaces:**
- Consumes: Task 1 + Task 2 symbols.
- Produces: `extension View { func privacyBlurred(_ on: Bool) -> some View }` — `.blur(radius: on ? 8 : 0)` with `.animation(.easeInOut(duration: 0.2), value: on)`.

- [ ] **Step 1: Messages header.** Replace the conditional `eye.slash` image with an always-visible plain `Button` toggling `model.settings.privacyBlur` + `model.save()`; icon `eye` / `eye.slash`; help "Blur contents" / "Show contents". Since `header()` puts `Spacer()` after `trailing()`, add an optional `center` view to `header` that, when present, replaces the Spacer with `Spacer(); center; Spacer()` so the label sits centered between eye and dots. Label: `Text("NOT SHARED")` `.font(.caption2.bold())`, secondary style; `.shared` → `Text("SHARED")` orange; help text explains.
- [ ] **Step 2: Blur.** Apply `.privacyBlurred(model.settings.privacyBlur)` to each `NotificationCard`, each `eventCard`, and each `TodoRow` (its `TodoDetail` is rendered inside the row at `TodoSection.swift:133`, so it is covered).
- [ ] **Step 3: Verify** `swift build` and `swift run MyAssistantTests` → PASS. Run the app with `--demo` (see `DemoData.isEnabled`) and check: toggle blurs/unblurs all cards incl. an open to-do note; headers stay sharp; label appears during a Teams/QuickTime screen recording within ~2–3 s.
- [ ] **Step 4: Commit** `feat: privacy blur toggle and NOT SHARED indicator`.
