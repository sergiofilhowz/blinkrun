import Darwin

// Where the phone is, as far as anybody said: the command, a test of the interface, or nobody. Maps and Core Location ask here.

public enum _WhereItIs {
    /// Latitude, longitude, height, how sure of it across and up, the way it goes, how sure of that, how fast, how sure of that
    nonisolated(unsafe) public private(set) static var now: [Double]? = ProcessInfo.processInfo.environment["BLINKRUN_PLACE"].flatMap(read)
    /// Whoever wants to know that it is elsewhere
    nonisolated(unsafe) public static var heard: [() -> Void] = []
    private static func read(_ s: String) -> [Double]? {
        let all = s.split(whereSeparator: { $0 == "," || $0 == " " }).compactMap { Double($0) }
        guard all.count >= 2, abs(all[0]) <= 90, abs(all[1]) <= 180 else { return nil }
        return all + [0, 5, -1, -1, -1, -1, -1].dropFirst(all.count - 2)
    }
    /// `48.8584,2.2945`, or nothing for a phone that doesn't know where it is
    public static func say(_ words: String) { now = read(words); heard.forEach { $0() } }
}
nonisolated(unsafe) private var noted: Set<String> = []
private let noting = NSLock()
/// Says once on the console what is otherwise than on a phone although the app goes on.
public func _noted(_ what: String) { if noting.withLock({ noted.insert(what).inserted }) { fputs("blinkrun: \(what)\n", stderr) } }
