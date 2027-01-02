@_spi(Modules) import CoreText
import Foundation
import Native

/// The pages of an app run on a thread of their own, in packages/webview; `wire.kova` there is the other side of this: numbers from the lowest byte on,
/// texts with how long they are before them. Nothing is started before the first page is shown something.
@MainActor enum Pages {
    /// Who hears what is said of a page
    static var views: [UInt32: Held] = [:]
    struct Held { weak var view: WKWebView? }
    private static var ears: (any DispatchSourceRead)?, waiting: [[UInt8]] = [], said = 0, numbers: UInt32 = 0, isGone = false
    /// Every view, store, script and navigation has one of its own.
    static func number() -> UInt32 { numbers += 1; return numbers }

    /// Stores that the pages have, by their numbers
    static var stores: [UInt32: WKWebsiteDataStore] = [:]
    /// Who waits for an answer that comes when it comes
    private static var later: [UInt32: (inout Reader) -> Void] = [:]
    static func later(_ take: @escaping (inout Reader) -> Void) -> UInt32 { let n = number(); later[n] = take; return n }

    /// Whom the app may speak to so that anybody can read it, by its Info.plist (`NSAppTransportSecurity`)
    private static func tellGuards() {
        func yes(_ a: Any?) -> Bool? { (a as? Bool) ?? (a as? NSNumber)?.boolValue }
        let rules = Bundle.main.infoDictionary?["NSAppTransportSecurity"] as? [String: Any] ?? [:], named = rules["NSExceptionDomains"] as? [String: Any] ?? [:]
        // What is said of web content goes before what is said of all.
        let isOpen = Bundle.main.bundleIdentifier == nil || (yes(rules["NSAllowsArbitraryLoadsInWebContent"]) ?? yes(rules["NSAllowsArbitraryLoads"]) ?? false)
        var n = Note(.guards, 0)
        n.flag(isOpen)
        n.word(UInt32(named.count))
        for (k, v) in named {
            let v = v as? [String: Any] ?? [:]
            n.text(k.lowercased())
            n.flag(yes(v["NSIncludesSubdomains"]) ?? false)
            n.flag(yes(v["NSExceptionAllowsInsecureHTTPLoads"]) ?? yes(v["NSTemporaryExceptionAllowsInsecureHTTPLoads"]) ?? false)
        }
        tell(n)
    }
    static func tell(_ n: Note) {
        guard let (good, bell) = _native_host(40, n.bytes) else { unready("web pages outside of `blinkrun ios`") }
        guard good, ears == nil, !isGone else { return }
        // The pages have threads of their own.
        _Hour.hasCompany()
        var r = Reader(bell)
        let all = DispatchSource.makeReadSource(fileDescriptor: Int32(bitPattern: r.word()), queue: .main)
        all.setEventHandler { MainActor.assumeIsolated { hear() } }
        all.resume()
        ears = all
        tellGuards()
    }
    /// How wide the letters of the system's font are, before the first page needs them
    static func tellLetters() {
        guard !knowsLetters else { return }
        knowsLetters = true
        var n = Note(.letters, 0)
        n.word(UInt32(SystemLetters.ranges.count))
        for x in SystemLetters.ranges { n.word(x) }
        n.data(SystemLetters.widths.withUnsafeBytes { Array($0) })
        n.word(UInt32(SystemLetters.sizes.count))
        for s in SystemLetters.sizes { n.real(s.size); n.real(s.large); n.real(s.more) }
        let pairs = SystemLetters.pairs
        n.word(UInt32(pairs.count))
        for (k, by) in pairs { n.word(k); for x in by { n.word16(UInt16(bitPattern: x)) } }
        tell(n)
    }
    private static var knowsLetters = false
    /// The answer to a page that stands still for it
    static func answer(_ bytes: [UInt8]) { _ = _native_host(42, bytes) }
    /// When the last thing that was passed on was what a script gave
    private static var answered: ContinuousClock.Instant?
    /// What was said is passed on in its order, also if whoever hears it turns the run loop meanwhile.
    private static func hear() {
        listen()
        while said < waiting.count {
            let n = waiting[said]
            // Whoever awaits a script goes on before the app hears what else came of it, as with a page in another process.
            if let answered, n[0] == Says.action.rawValue || n[0] == Says.state.rawValue || n[0] == Says.history.rawValue {
                let rest = ContinuousClock.now.duration(to: answered + .milliseconds(2))
                if rest > .zero { return DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(2)) { MainActor.assumeIsolated { hear() } } }
            }
            answered = n[0] == Says.result.rawValue ? .now : nil
            said += 1
            if said == waiting.count { waiting = []; said = 0 }
            pass(n)
        }
    }
    private static func listen() {
        guard let (_, bytes) = _native_host(41, []) else { return }
        var r = Reader(bytes)
        while !r.isOver { waiting.append(r.data()) }
    }
    private static func pass(_ bytes: [UInt8]) {
        var r = Reader(bytes)
        let kind = r.byte(), view = views[r.word()]?.view
        switch Says(rawValue: kind) {
        case .task: Tasks.begin(&r, view)
        case .taskEnds: Tasks.end(&r)
        case .answer: later.removeValue(forKey: r.word())?(&r)
        case .cookiesMoved: stores[r.word()]?.httpCookieStore.moved()
        case .saved: WKDownload.hears(&r)
        case .challenge: Challenges.asks(&r, view)
        case .kept: stores[r.word()]?.keeps(&r)
        case let kind?: if let view { view.hears(kind, &r) } else if kind.stands { answer([]) }
        case nil: fatalError("what a web page says isn't understood: \(kind)")
        }
    }
    /// The answer to something that is asked at once, as a test asks for what is in a page. What is said before it is passed on later. Nil when a page
    /// stands still, or nobody answers in time.
    static func ask(_ n: Note, _ number: UInt32, within seconds: Double = 2) -> Reader? {
        tell(n)
        let until = DispatchTime.now() + seconds
        while DispatchTime.now() < until {
            listen()
            for i in said ..< waiting.count {
                var r = Reader(waiting[i])
                let kind = Says(rawValue: r.byte())
                _ = r.word()
                if kind?.stands == true { return nil }
                if kind == .answer, r.word() == number { waiting.remove(at: i); return r }
            }
            usleep(200)
        }
        return nil
    }
}

enum Says: UInt8 { case tiles = 1, size, scroll, parts, starts = 9, action, response, begun, moved, committed, read, finished, failed, state, history, result, message, dialog, popup, task, taskEnds, focus, closed, answer, cookiesMoved, fills, kept, chooses, saved, goesWithin, challenge, chosen, copied, film, found }
extension Says {
    /// The page stands still until it has its answer.
    var stands: Bool { self == .dialog || self == .popup || self == .goesWithin }
}
enum Asks: UInt8 { case opens = 1, closes, sizes, scrolls, looks, stores, letters, scrollsPart, ways, loads = 10, shows, goes, reloads, stops, keeps, recalls, decides = 20, heads, feeds, ends, runs = 30, scripts, listens, replies, rules, usesRules, saves, dropsSaved, touches = 40, types, presses, focuses, pans, chooses, holds, picks, edits, hasCopied, snaps = 50, finds, reads, film, films, fills, guards, seeks, showsFound, takesPicture, cookies = 60, setsCookie, dropsCookie, records, clears, shutsCookies, prints }

struct Note {
    private(set) var bytes: [UInt8]
    /// `pageZoom` of the view that it is from: what is so many points long there is as much shorter for the page.
    var zoom: CGFloat = 1
    init(_ kind: Asks, _ view: UInt32) { bytes = [kind.rawValue]; word(view) }
    init() { bytes = [] }
    mutating func byte(_ x: UInt8) { bytes.append(x) }
    mutating func flag(_ x: Bool) { bytes.append(x ? 1 : 0) }
    mutating func word16(_ x: UInt16) { bytes.append(UInt8(truncatingIfNeeded: x)); bytes.append(UInt8(x >> 8)) }
    mutating func word(_ x: UInt32) { withUnsafeBytes(of: x.littleEndian) { bytes.append(contentsOf: $0) } }
    mutating func real(_ x: Double) { withUnsafeBytes(of: x.bitPattern.littleEndian) { bytes.append(contentsOf: $0) } }
    mutating func long(_ x: CGFloat) { real(x / zoom) }
    /// From above clockwise
    mutating func edges(_ e: UIEdgeInsets) { for x in [e.top, e.right, e.bottom, e.left] { long(x) } }
    mutating func data(_ x: [UInt8]) { word(UInt32(x.count)); bytes.append(contentsOf: x) }
    mutating func adds(_ n: Note) { bytes.append(contentsOf: n.bytes) }
    mutating func adds(bytes b: [UInt8]) { bytes.append(contentsOf: b) }
    mutating func text(_ x: String) { data(Array(x.utf8)) }
    mutating func fields(_ all: [(String, String)]) { word(UInt32(all.count)); for (k, v) in all { text(k); text(v) } }

    /// Whole values: what has no copy among them, an object of the app's, is no value.
    mutating func value(_ v: Any?) -> Bool {
        guard let v else { byte(0); return true }
        switch v {
        case is NSNull: byte(1)
        case let n as NSNumber: if CFGetTypeID(n) == CFBooleanGetTypeID() { byte(n.boolValue ? 3 : 2) } else { byte(4); real(n.doubleValue) }
        case let s as NSString: byte(5); text(s as String)
        case let d as NSDate: byte(6); real(d.timeIntervalSince1970 * 1000)
        case let a as NSArray:
            byte(7); word(UInt32(a.count))
            for x in a { if !value(x) { return false } }
        case let d as NSDictionary:
            byte(8); word(UInt32(d.count))
            for (k, x) in d { guard let k = k as? String else { return false }; text(k); if !value(x) { return false } }
        default: return false
        }
        return true
    }
}

struct Reader {
    private let bytes: [UInt8]
    private var at = 0
    /// As a note's
    var zoom: CGFloat = 1
    init(_ bytes: [UInt8]) { self.bytes = bytes }
    var isOver: Bool { at >= bytes.count }
    mutating func rest() -> [UInt8] { defer { at = bytes.count }; return Array(bytes[at...]) }
    mutating func byte() -> UInt8 { at += 1; return bytes[at - 1] }
    mutating func flag() -> Bool { byte() != 0 }
    mutating func word() -> UInt32 { at += 4; return UInt32(bytes[at - 4]) | UInt32(bytes[at - 3]) << 8 | UInt32(bytes[at - 2]) << 16 | UInt32(bytes[at - 1]) << 24 }
    mutating func real() -> Double { let low = word(); return Double(bitPattern: UInt64(low) | UInt64(word()) << 32) }
    mutating func long() -> CGFloat { real() * zoom }
    mutating func point() -> CGPoint { CGPoint(x: long(), y: long()) }
    mutating func rect() -> CGRect { CGRect(origin: point(), size: CGSize(width: long(), height: long())) }
    mutating func data() -> [UInt8] { let n = Int(word()); at += n; return Array(bytes[at - n ..< at]) }
    mutating func text() -> String { String(decoding: data(), as: UTF8.self) }
    mutating func fields() -> [(String, String)] { (0 ..< word()).map { _ in let k = text(); return (k, text()) } }

    /// The head of an answer, and its fields
    mutating func answer() -> (URLResponse, [String: String]) {
        let url = URL(string: text()) ?? URL(string: "about:blank")!, status = Int(word()), isHTTP = flag(), promised = Int(real()), all = Dictionary(fields()) { $0 + ", " + $1 }
        let kind = all.first { $0.key.lowercased() == "content-type" }?.value.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) } ?? []
        let long = all.first { $0.key.lowercased() == "content-length" }.flatMap { Int($0.value) } ?? promised
        let plain = URLResponse(url: url, mimeType: kind.first, expectedContentLength: long, textEncodingName: kind.dropFirst().first { $0.lowercased().hasPrefix("charset=") }.map { String($0.dropFirst(8)) })
        return (isHTTP ? HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: all) ?? plain : plain, all)
    }

    /// A value of a page, as Apple gives it: `undefined` is nothing, `null` an object of its own.
    mutating func value() -> Any? { var seen: [NSObject] = []; return value(&seen) }
    private mutating func value(_ seen: inout [NSObject]) -> Any? {
        switch byte() {
        case 0: return nil
        case 1: return NSNull()
        case 2: return NSNumber(value: false)
        case 3: return NSNumber(value: true)
        case 4: return NSNumber(value: real())
        case 5: return text()
        case 6: return Date(timeIntervalSince1970: real() / 1000)
        case 7:
            let all = NSMutableArray()
            seen.append(all)
            for _ in 0 ..< word() { all.add(value(&seen) ?? NSNull()) }
            return all
        case 8:
            let all = NSMutableDictionary()
            seen.append(all)
            for _ in 0 ..< word() { let k = text(); all[k] = value(&seen) ?? NSNull() }
            return all
        default: return seen[Int(word())]
        }
    }
}
