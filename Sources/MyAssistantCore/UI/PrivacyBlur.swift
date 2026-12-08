import SwiftUI

public enum ShareLabel: Equatable, Sendable {
    case notShared, shared
}

/// What the header says while the screen is being captured; `nil` when nothing is capturing.
public func shareLabel(capturing: Bool, hiddenFromSharing: Bool) -> ShareLabel? {
    guard capturing else { return nil }
    return hiddenFromSharing ? .notShared : .shared
}

extension View {
    /// Blurs a card past readability while privacy mode is on; it stays in place and clickable.
    func privacyBlurred(_ on: Bool) -> some View {
        blur(radius: on ? 8 : 0)
            .animation(.easeInOut(duration: 0.2), value: on)
    }
}
