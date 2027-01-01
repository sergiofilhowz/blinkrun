import Foundation

/// The main loop of an app. While a finger scrolls, and until what it threw rests, it turns in a mode of its own: a timer that was only scheduled waits
/// for the end of it, as does all else that nobody asked for in the common modes.
@MainActor enum MainLoop {
    private final class One { weak var view: UIScrollView?; init(_ v: UIScrollView) { view = v } }
    private static var scrolling: [One] = []
    private static var mode: RunLoop.Mode { scrolling.contains { $0.view != nil } ? .tracking : .default }
    static func scrolls(_ v: UIScrollView, _ on: Bool) {
        scrolling.removeAll { $0.view == nil || $0.view === v }
        if on { scrolling.append(One(v)) }
        // A loop that the app turns itself goes on as it is.
        if RunLoop.main._depth == 1, RunLoop.main.currentMode != mode { CFRunLoopStop(CFRunLoopGetMain()) }
    }
    static func go() -> Never { while true { RunLoop.main.run(mode: mode, before: .distantFuture) } }
}

extension Timer {
    /// One of the system's own, which doesn't wait for a list to rest
    @_spi(Modules) public static func inAnyMode(withTimeInterval s: TimeInterval, repeats: Bool, block: @escaping @Sendable (Timer) -> Void) -> Timer {
        let t = Timer(timeInterval: s, repeats: repeats, block: block)
        RunLoop.main.add(t, forMode: .common)
        return t
    }
}
