import AppKit

/// Reports "sharing" only once the capture signal has stayed on for `delay` seconds,
/// so the brief blip of a screenshot doesn't count. Turns off as soon as the signal drops.
public struct ShareDebouncer: Sendable {
    private let delay: TimeInterval
    private var trueSince: Date?

    public init(delay: TimeInterval = 2) { self.delay = delay }

    public mutating func update(signal: Bool, now: Date) -> Bool {
        guard signal else { trueSince = nil; return false }
        let since = trueSince ?? now
        trueSince = since
        return now.timeIntervalSince(since) >= delay
    }
}

/// Detects whether any app (Teams, Zoom, Meet, a recorder…) is capturing the screen, using the
/// same private WindowServer signal that drives the purple menu-bar indicator. Needs no permission.
@MainActor
public final class ScreenShareDetector {
    private let model: AppModel
    private let probe: () -> Bool
    private var debouncer = ShareDebouncer()
    private var timer: Timer?

    public init(model: AppModel, probe: @escaping () -> Bool = ScreenShareDetector.systemProbe) {
        self.model = model
        self.probe = probe
    }

    public func start() {
        poll()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func poll() {
        let sharing = debouncer.update(signal: probe(), now: Date())
        if model.isScreenCaptured != sharing { model.isScreenCaptured = sharing }
    }

    private typealias WatcherFn = @convention(c) () -> Bool

    private nonisolated static let watcher: WatcherFn? = {
        let handle = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        for name in ["SLSIsScreenWatcherPresent", "CGSIsScreenWatcherPresent"] {
            if let sym = dlsym(handle, name) { return unsafeBitCast(sym, to: WatcherFn.self) }
        }
        return nil
    }()

    /// `false` when the private symbol is missing, so the panel never claims a share it can't see.
    public nonisolated static func systemProbe() -> Bool { watcher?() ?? false }
}
