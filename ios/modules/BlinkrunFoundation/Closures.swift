import Foundation

// Apple marks these so that a closure given on the main actor stays there without a word (`@preconcurrency`); Linux's own
// ask for more than an app written for an iPhone gives. The same functions, with the mark: as an app imports this module
// and not Foundation, these are the ones it finds.

extension NotificationCenter {
    @preconcurrency @discardableResult public func addObserver(forName n: Notification.Name?, object o: Any?, queue q: OperationQueue?, using f: @escaping @Sendable (Notification) -> Void) -> any NSObjectProtocol { self.Foundation::addObserver(forName: n, object: o, queue: q, using: f) }
}
extension Timer {
    @preconcurrency @discardableResult public class func scheduledTimer(withTimeInterval t: TimeInterval, repeats: Bool, block: @escaping @Sendable (Timer) -> Void) -> Timer { Timer.Foundation::scheduledTimer(withTimeInterval: t, repeats: repeats, block: block) }
}
extension Timer { @preconcurrency public convenience init(timeInterval t: TimeInterval, repeats: Bool, block: @escaping @Sendable (Timer) -> Void) { self.init(fire: Date(timeIntervalSinceNow: t), interval: t, repeats: repeats, block: block) } }
extension OperationQueue {
    @preconcurrency public func addOperation(_ f: @escaping @Sendable () -> Void) { self.Foundation::addOperation(f) }
}
// `init()` can't be written here, as it is NSObject's; one whose only argument may be left out is called the same way.
extension NSAttributedString { public convenience init(nothing: Void = ()) { self.init(string: "") } }
