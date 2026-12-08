import Testing
import Foundation
@testable import MyAssistantCore

@MainActor @Suite struct PrivacyTests {
    @Test func privacyBlurDefaultsOffAndDecodesFromOldState() throws {
        let old = #"{"settings":{"playTone":false}}"#.data(using: .utf8)!
        let s = try JSONDecoder().decode(PersistedState.self, from: old)
        #expect(!s.settings.privacyBlur)
        var on = PersistedState()
        on.settings.privacyBlur = true
        let back = try JSONDecoder().decode(PersistedState.self, from: JSONEncoder().encode(on))
        #expect(back.settings.privacyBlur)
    }

    @Test func shareLabelMatrix() {
        #expect(shareLabel(capturing: false, hiddenFromSharing: true) == nil)
        #expect(shareLabel(capturing: false, hiddenFromSharing: false) == nil)
        #expect(shareLabel(capturing: true, hiddenFromSharing: true) == .notShared)
        #expect(shareLabel(capturing: true, hiddenFromSharing: false) == .shared)
    }
}

@Suite struct ShareDebouncerTests {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func debouncerIgnoresShortFlicker() {
        var d = ShareDebouncer()
        do { let v = d.update(signal: true, now: t0); #expect(!v) }
        do { let v = d.update(signal: true, now: t0.addingTimeInterval(1)); #expect(!v) }
        do { let v = d.update(signal: false, now: t0.addingTimeInterval(1.5)); #expect(!v) }
        do { let v = d.update(signal: true, now: t0.addingTimeInterval(2)); #expect(!v) }
        do { let v = d.update(signal: true, now: t0.addingTimeInterval(3.9)); #expect(!v) }
        do { let v = d.update(signal: true, now: t0.addingTimeInterval(4)); #expect(v) }
    }

    @Test func debouncerTurnsOffImmediately() {
        var d = ShareDebouncer()
        _ = d.update(signal: true, now: t0)
        do { let v = d.update(signal: true, now: t0.addingTimeInterval(2)); #expect(v) }
        do { let v = d.update(signal: false, now: t0.addingTimeInterval(2.1)); #expect(!v) }
    }
}
