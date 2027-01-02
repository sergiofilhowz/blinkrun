@_spi(Modules) import Accessibility
import CoreGraphics
import Foundation
import Native
import os
@_spi(Modules) import QuartzCore

// An app that a test of the interface has opened: another process, which asks what is on the screen and has fingers and keys do
// things. Each request is a line, answered in its turn. Who asks is XCUIAutomation/Application.swift.

/// A socket of this machine that has a path: its address, for `bind` and `connect`.
public func _socketAddress(_ path: String, _ f: (UnsafePointer<sockaddr>, socklen_t) -> Int32) -> Int32 {
    var a = sockaddr_un(), bytes = Array(path.utf8), folder: Int32 = -1
    defer { if folder >= 0 { close(folder) } }
    // There is room for about a hundred letters: a longer one goes by its folder.
    if bytes.count >= 100, let cut = path.lastIndex(of: "/") {
        folder = open(String(path[..<cut]), O_RDONLY | O_DIRECTORY)
        bytes = Array("/proc/self/fd/\(folder)\(path[cut...])".utf8)
    }
    guard bytes.count < MemoryLayout.size(ofValue: a.sun_path) else { errno = ENAMETOOLONG; return -1 }
    (a.sun_family, a.sun_len) = (sa_family_t(AF_UNIX), UInt8(MemoryLayout<sockaddr_un>.size))
    withUnsafeMutableBytes(of: &a.sun_path) { to in for (i, b) in bytes.enumerated() { to[i] = b } }
    return withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { f($0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
}

@MainActor enum AskedApp {
    private static var file: Int32 = -1, heard: [UInt8] = [], fingers: [Int: Finger] = [:], taps: [(time: Double, at: CGPoint, count: Int)] = []
    /// What the last look at the app found, by number
    private static var seen: [Thing] = []
    /// Since when somebody waits for the app to be at rest, or until when for the screen to come to rest as another one
    private static var waits: Double?, stirs: Double?, since: Double?, pause = Double.infinity
    /// The last time that something moved or was done to the app
    private static var moved = 0.0
    private static var shown: DisplayList?, due = 0.0, isWoken = false, looks = false

    static func go(_ path: String) -> Never {
        AccessibilitySettings.isAsked = true
        file = socket(AF_UNIX, SOCK_STREAM, 0)
        guard file >= 0, _socketAddress(path, { connect(file, $0, $1) }) == 0 else { exit(1) }
        send(Array("\(getpid()) \(_Hour.place)\n".utf8))
        _Hour.talks(by: file)
        let ears = DispatchSource.makeReadSource(fileDescriptor: file, queue: .main)
        ears.setEventHandler { MainActor.assumeIsolated { hear() } }
        ears.resume()
        let eye = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, 2_000_000) { _, _ in MainActor.assumeIsolated { look() } }
        CFRunLoopAddObserver(CFRunLoopGetMain(), eye, .commonModes)
        MainLoop.go()
    }
    /// A picture of the screen is asked of it as if it were to be seen: that is when things are laid out, and go on. As for who looks
    /// at an app (`OpenApp.live`), that is once the loop has done something, and while anything moves.
    private static func look() {
        guard !looks else { return }
        let now = CACurrentMediaTime()
        guard now >= due else { return wake(due - now) }
        looks = true
        defer { looks = false }
        (Frame.moves, Frame.plays) = (false, false)
        Frame.spinsNot = true
        defer { Frame.spinsNot = false }
        let list = UIScreen.main.list(scale: 1), same = shown.map { list.isSame(as: $0) } ?? false
        (shown, due) = (list, CACurrentMediaTime() + 1 / 60)
        if Frame.moves || !same && !Frame.plays { moved = now }
        // Something may go round for ever.
        if let w = waits {
            if now - moved >= 0.05 || now - w >= 3 { (waits, since) = (nil, nil); answer("1") } else if now >= pause { waits = nil; answer("0") }
        }
        // What goes on and on isn't worth a look each time.
        if let s = stirs, !same && !Frame.moves || now >= s { stirs = nil; answer("1") }
        if Frame.moves || waits != nil || stirs != nil { wake(1 / 60) }
    }
    private static func wake(_ seconds: Double) { if !isWoken { isWoken = true; Frame.after(seconds) { isWoken = false } } }
    private static func send(_ bytes: [UInt8]) {
        var at = 0
        while at < bytes.count {
            let n = bytes.withUnsafeBytes { write(file, $0.baseAddress! + at, bytes.count - at) }
            if n < 0, errno == EINTR { continue }
            if n <= 0 { exit(0) }
            at += n
        }
    }
    private static func answer(_ b: [UInt8]) { _Hour.sends(to: 0); send((0..<4).map { UInt8(truncatingIfNeeded: b.count >> ($0 * 8)) } + b) }
    private static func answer(_ s: String) { answer(Array(s.utf8)) }
    private static func hear() {
        var some = [UInt8](repeating: 0, count: 65536)
        let n = read(file, &some, some.count)
        if n == 0 { exit(0) }
        guard n > 0 else { return }
        heard += some[..<n]
        while let end = heard.firstIndex(of: 10) {
            let line = String(decoding: heard[..<end], as: UTF8.self)
            heard.removeSubrange(...end)
            var text = "", after = false
            for c in line { if after { text.append(c == "n" ? "\n" : c); after = false } else if c == "\\" { after = true } else { text.append(c) } }
            _Hour.took()
            obey(text)
        }
    }
    /// What only asks, and does nothing to the app
    private static let asks: Set = ["see", "audit", "rest", "stir", "state", "hit", "over", "part", "picture", "noted", "signposts"]
    private static func obey(_ line: String) {
        let cut = line.firstIndex(of: " ") ?? line.endIndex, word = line[..<cut], rest = String(line[cut...].dropFirst())
        let n = rest.split(separator: " ").map { Double($0) ?? 0 }
        func one() -> Thing? { n.first.flatMap { Int($0) < seen.count ? seen[Int($0)] : nil } }
        if !asks.contains(String(word)) { moved = CACurrentMediaTime() }
        switch word {
        case "see":
            let root = rest == "board" ? Thing.board() : Thing.deep { rest == "front" ? Thing.app() : Thing.whole() }
            seen = []
            var out: [UInt8] = []
            root.write(0, &out, &seen)
            return answer(out)
        case "audit":
            let root = Thing.deep { Thing.whole() }
            seen = []
            var out: [UInt8] = []
            root.write(0, &out, &seen)
            out.append(0x1D)
            for one in Audit.of(seen, UInt64(rest) ?? 0) { out += Array("\(one.at)\u{1F}\(one.type)\u{1F}\(one.compact)\u{1F}\(one.detail)".utf8); out.append(0x1E) }
            return answer(out)
        // With how long this one waits at most: it asks again then, as if it had never stopped.
        case "rest": let now = CACurrentMediaTime(); (waits, since, pause) = (since ?? now, since ?? now, now + (n.first ?? .infinity)); return
        case "stir": stirs = CACurrentMediaTime() + n[0]; return
        case "state": return answer("\(UIApplication.shared.applicationState.rawValue)")
        case "hit": if let p = one()?.hit() { return answer("\(Double(p.x)) \(Double(p.y))") }
        case "over": return answer(one()?.over ?? "")
        case "show": return answer(one()?.reveal() == true ? "1" : "0")
        case "part": if let p = one()?.part_ { return answer("\(Double(p))") }
        case "wheel": return answer(one()?.turnWheel(to: rest.split(separator: " ", maxSplits: 1).last.map(String.init) ?? "") == true ? "1" : "0")
        case "picture": return answer(UIScreen.main.shot().pngData().map { [UInt8]($0) } ?? [])
        // When, and for each finger its number and where it is
        case "down", "move", "up":
            let t = n[0], all = stride(from: 1, to: n.count - 2, by: 3).map { (id: Int(n[$0]), at: CGPoint(x: n[$0 + 1], y: n[$0 + 2])) }
            if word == "move" { Finger.move(all.compactMap { one in fingers[one.id].map { ($0, one.at) } }, at: t); break }
            if word == "up" { Finger.up(all.compactMap { fingers.removeValue(forKey: $0.id) }, at: t); break }
            taps.removeAll { t - $0.time >= 0.35 }
            let before = taps
            Finger.down(all.compactMap { one in
                let p = one.at, count = (before.last { hypot(p.x - $0.at.x, p.y - $0.at.y) < 30 }?.count ?? 0) + 1
                taps.append((t, p, count))
                guard let w = UIWindow.under(p) ?? UIApplication.shared.keyWindow else { return nil }
                let f = Finger(p, in: w, taps: count)
                fingers[one.id] = f
                return f
            }, at: t)
        case "type":
            guard UIWindow.seen.contains(where: { $0.holder is any UIKeyInput }) else { return answer("0") }
            for c in rest { write(c); for w in UIWindow.seen { w.layoutIfNeeded() } }
            return answer("1")
        case "key":
            let held = Int(n.first ?? 0), letters = String(rest.drop { $0 != " " }.dropFirst())
            var flags: UIKeyModifierFlags = []
            for (bit, flag) in [(1, UIKeyModifierFlags.alphaShift), (2, .shift), (4, .control), (8, .alternate), (16, .command)] where held & bit != 0 { flags.insert(flag) }
            press(letters, flags)
        // What a test and the app tell each other, and what the app says of how long things took
        case "note": _DarwinNotes.post(rest, here: true)
        case "noted": return answer(_DarwinNotes.posted.map { "\($0.value) \($0.key)" }.joined(separator: "\n"))
        case "signposts":
            let of = rest.components(separatedBy: "\u{1F}")
            return answer(of.count == 3 ? _Signposts.intervals(of[0], of[1], of[2]).map { "\($0.0) \($0.1)" }.joined(separator: "\n") : "")
        case "home": UIApplication.shared.go(away: true)
        case "back": UIApplication.shared.go(away: false)
        case "look": UIScreen.main.style = rest == "dark" ? .dark : .light
        case "place": _WhereItIs.say(rest)
        case "turn": if let o = UIDeviceOrientation(rawValue: Int(n.first ?? 1)) { Turning.hold(o) }
        case "open": if let u = URL(string: rest) { UIApplication.shared.take(u) }
        default: break
        }
        answer([])
    }
    private static let named: [String: UIKeyboardHIDUsage] = ["\u{8}": .keyboardDeleteOrBackspace, "\u{7F}": .keyboardDeleteOrBackspace, "\r": .keyboardReturnOrEnter, "\n": .keyboardReturnOrEnter, "\u{3}": .keyboardReturnOrEnter, "\t": .keyboardTab, "\u{1B}": .keyboardEscape, "\u{F700}": .keyboardUpArrow, "\u{F701}": .keyboardDownArrow, "\u{F702}": .keyboardLeftArrow, "\u{F703}": .keyboardRightArrow, "↑": .keyboardUpArrow, "↓": .keyboardDownArrow, "←": .keyboardLeftArrow, "→": .keyboardRightArrow, "\u{F728}": .keyboardDeleteForward, "\u{F729}": .keyboardHome, "\u{F72B}": .keyboardEnd, "\u{F72C}": .keyboardPageUp, "\u{F72D}": .keyboardPageDown]
    private static func press(_ letters: String, _ held: UIKeyModifierFlags) {
        guard let w = UIWindow.seen.last(where: { $0.holder != nil }) ?? UIApplication.shared.keyWindow else { return }
        let code = named[letters] ?? letters.lowercased().unicodeScalars.first.flatMap { (97...122).contains($0.value) ? UIKeyboardHIDUsage(rawValue: Int($0.value) - 97 + 4) : nil } ?? UIKeyboardHIDUsage(rawValue: 0)
        w.type(code, named[letters] == nil ? held.contains(.shift) ? shifted[letters] ?? letters.uppercased() : letters : "", holding: held)
    }
    /// What an American keyboard has over its numbers and signs
    private static let shifted = ["1": "!", "2": "@", "3": "#", "4": "$", "5": "%", "6": "^", "7": "&", "8": "*", "9": "(", "0": ")", "-": "_", "=": "+", "[": "{", "]": "}", "\\": "|", ";": ":", "'": "\"", ",": "<", ".": ">", "/": "?", "`": "~"]
    private static func write(_ c: Character) {
        // They come as from a keyboard with a wire: that on the screen stays as it is.
        Keyboard.isPassedBy = true
        defer { Keyboard.isPassedBy = false }
        if named[String(c)] != nil { press(String(c), []) } else if let input = UIWindow.seen.reversed().lazy.compactMap(\.holder).first as? any UIKeyInput { Writer.writes(String(c), in: input) }
    }
}
