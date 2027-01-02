// What the person lets an app do with the phone: asked once, and kept with the app.

public enum _Permissions {
    public enum Status: Int, Sendable { case undetermined, denied, granted }
    /// Shows a question of the system's over the app and gives the number of the answer; `what`: what it is about, by its name here. Nobody does in a test that runs inside of the
    /// app: nobody is there to answer, so what the test says counts.
    nonisolated(unsafe) public static var show: ((_ what: String, _ title: String, _ message: String?, _ answers: [String], _ then: @escaping (Int) -> Void) -> Void)?
    private static let lock = NSRecursiveLock()
    /// Who waits for an answer
    nonisolated(unsafe) private static var asking: [String: [(Bool) -> Void]] = [:]
    nonisolated(unsafe) private static var known: [String: Int]?
    private static func path(_ home: String) -> String { home + "/Library/.permissions" }
    private static func read(_ home: String) -> [String: Int] { Files.read(path(home)).flatMap { try? JSONDecoder().decode([String: Int].self, from: Data($0)) } ?? [:] }
    private static var all: [String: Int] { get { if known == nil { known = read(NSHomeDirectory()) }; return known! } set { known = newValue } }
    private static func write(_ all: [String: Int], _ home: String) { try? JSONEncoder().encode(all).write(to: URL(fileURLWithPath: path(home))) }
    public static func status(_ what: String) -> Status { lock.withLock { Status(rawValue: all[what] ?? 0) ?? .undetermined } }
    public static func set(_ what: String, _ s: Status) { lock.withLock { all[what] = s == .undetermined ? nil : s.rawValue; if show != nil { write(all, NSHomeDirectory()) } } }
    /// Forgets the answer of an app that isn't open, by its home.
    public static func forget(_ what: String, home: String) { var all = read(home); if all.removeValue(forKey: what) != nil { write(all, home) } }
    /// Whether it may, once somebody has said so. `reason`: the key in the app's Info.plist that says what for, without which an app may not
    /// even ask. `title`: with “%@” where the app's name is, or what comes after it. `otherwise`: what the person says where nobody can be asked
    public static func ask(_ what: String, _ title: String, _ message: String? = nil, reason: String? = nil, allow: String = "Allow", deny: String = "Don’t Allow", otherwise: Bool, _ then: @escaping (Bool) -> Void) {
        let s = status(what)
        guard s == .undetermined else { return then(s == .granted) }
        guard let show else { set(what, otherwise ? .granted : .denied); return then(otherwise) }
        // Who asks again meanwhile gets the same answer.
        if lock.withLock({ asking[what]?.append(then) }) != nil { return }
        func end(_ yes: Bool) { set(what, yes ? .granted : .denied); lock.withLock { asking.removeValue(forKey: what) }?.forEach { $0(yes) } }
        var message = message
        if let reason {
            guard let said = Bundle.main.object(forInfoDictionaryKey: reason) as? String, !said.isEmpty else {
                fatalError("This app has crashed because it attempted to access privacy-sensitive data without a usage description.  The app's Info.plist must contain an \(reason) key with a string value explaining to the user how the app uses this data.")
            }
            message = said
        }
        lock.withLock { asking[what] = [then] }
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
        DispatchQueue.main.async { show(what, title.contains("%@") ? title.replacingOccurrences(of: "%@", with: name) : "“\(name)” \(title)", message, [deny, allow]) { end($0 == 1) } }
    }
}

/// What an app has said that it does while nobody looks at it, by the names that it gives the phone. SwiftUI's scenes say it, and so does `BackgroundTasks`.
public enum _BackgroundWork { nonisolated(unsafe) public static var named: Set<String> = [] }
