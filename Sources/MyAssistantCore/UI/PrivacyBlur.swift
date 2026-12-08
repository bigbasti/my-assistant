import SwiftUI

public enum ShareLabel: Equatable, Sendable {
    case notShared, shared
}

/// What the header says while the screen is being captured; `nil` when nothing is capturing.
public func shareLabel(capturing: Bool, hiddenFromSharing: Bool) -> ShareLabel? {
    guard capturing else { return nil }
    return hiddenFromSharing ? .notShared : .shared
}
