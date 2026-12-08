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
