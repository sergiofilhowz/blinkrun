import CoreGraphics
@_spi(Modules) import QuartzCore

// What `blinkrun ios` does with an app that is open. `shot` has fingers and keys do some steps and takes a picture. Without any of
// it the app goes on for as long as the process does.

@MainActor enum OpenApp {
    private static let around = ProcessInfo.processInfo.environment
    static func go() -> Never {
        if around["BLINKRUN_STAGE"] == "shot" { shoot() }
        while true { RunLoop.main.run(until: .distantFuture) }
    }

    // MARK: A picture

    private static func shoot() -> Never {
        Status.now.hour = around["BLINKRUN_HOUR"]
        Status.now.charging = true
        // An app's own opening may rest for a while before the first screen comes.
        settle(0.6, most: 6)
        for s in (around["BLINKRUN_STEPS"] ?? "").split(separator: "\n") {
            do { try step(String(s)) } catch { end("\(s): \(error)") }
        }
        write(to: around["BLINKRUN_SHOT"] ?? "shot.png")
        exit(0)
    }
    private static func end(_ why: String) -> Never { FileHandle.standardError.write(Data("\(why)\n".utf8)); exit(1) }
    private static func write(to path: String) {
        let place = URL(fileURLWithPath: path)
        do {
            try FileManager.default.createDirectory(at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
            try UIScreen.main.picture().pngData()!.write(to: place)
        } catch { end("\(path) can't be written: \(error.localizedDescription)") }
    }
    /// Lets the app go on until its screen has been the same for so long, or until nobody would wait for longer.
    private static func settle(_ still: Double, most: Double) {
        let from = CACurrentMediaTime()
        var since = from, last = UIScreen.main.list(scale: 1)
        while CACurrentMediaTime() - from < most {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.03))
            Frame.moves = false
            let now = UIScreen.main.list(scale: 1)
            if Frame.moves || !now.isSame(as: last) { (last, since) = (now, CACurrentMediaTime()) } else if CACurrentMediaTime() - since >= still { return }
        }
    }

    // MARK: Steps

    struct Lost: Error, CustomStringConvertible { let description: String }
    /// The middle of what somebody who listens to the screen hears called like that: by all of its name, or by how it begins. The
    /// windows at the front come first.
    private static func place(of name: String) throws -> CGPoint {
        let all = things(), low = name.lowercased()
        let found = all.first { $0.names.contains(name) } ?? all.first { $0.names.contains { $0.lowercased() == low } } ?? all.first { $0.names.contains { $0.lowercased().hasPrefix(low) } }
        if let r = found?.room { return CGPoint(x: r.midX, y: r.midY) }
        let there = all.compactMap(\.names.first).map { "“\($0)”" }
        throw Lost(description: "nothing on the screen is called “\(name)”. " + (there.isEmpty ? "Nothing there has a name." : "There is \(there.joined(separator: ", "))."))
    }
    private static func things() -> [(names: [String], room: CGRect)] {
        var out: [(names: [String], room: CGRect)] = [], known = Set<ObjectIdentifier>()
        let whole = UIScreen.main.bounds
        func look(_ o: NSObject) {
            if let v = o as? UIView, v.isHidden || v.alpha < 0.01 { return }
            guard known.insert(ObjectIdentifier(o)).inserted else { return }
            let names = [o.accessibilityLabel, (o as? any UIAccessibilityIdentification)?.accessibilityIdentifier, o.accessibilityValue, (o as? UITextField)?.placeholder].compactMap { $0 }.filter { !$0.isEmpty }
            let room = o.accessibilityFrame.intersection(whole)
            if !names.isEmpty, !room.isNull, room.width > 0, room.height > 0 { out.append((names, room)) }
            for one in (o.accessibilityElements ?? []).reversed() { if let one = one as? NSObject { look(one) } }
            for one in ((o as? UIView)?.subviews ?? []).reversed() { look(one) }
        }
        for w in UIWindow.seen.reversed() { look(w) }
        return out
    }
    /// `X,Y`, or the name of something
    private static func point(_ s: String) throws -> CGPoint {
        let two = s.split(separator: ",").map { Double($0.trimmingCharacters(in: .whitespaces)) }
        if two.count == 2, let x = two[0], let y = two[1] { return CGPoint(x: x, y: y) }
        return try place(of: s)
    }
    private static func window(at p: CGPoint) throws -> UIWindow {
        guard let w = UIWindow.seen.last(where: { $0.hitTest($0.convert(p, from: nil), with: nil) != nil }) ?? UIApplication.shared.keyWindow else { throw Lost(description: "the app shows no window") }
        return w
    }
    private static func wait(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
    private static func drag(from a: CGPoint, to b: CGPoint, in seconds: Double) throws {
        let f = Finger(a, in: try window(at: a)), from = CACurrentMediaTime()
        f.down()
        while true {
            wait(1 / 60)
            let k = min(1, (CACurrentMediaTime() - from) / seconds)
            f.move(to: CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k))
            if k >= 1 { break }
        }
        f.up()
    }
    private static let keys: [String: UIKeyboardHIDUsage] = ["return": .keyboardReturnOrEnter, "escape": .keyboardEscape, "delete": .keyboardDeleteOrBackspace, "tab": .keyboardTab, "up": .keyboardUpArrow, "down": .keyboardDownArrow, "left": .keyboardLeftArrow, "right": .keyboardRightArrow]
    private static func press(_ code: UIKeyboardHIDUsage, _ letters: String) throws {
        guard let w = UIWindow.seen.last(where: { $0.holder != nil }) ?? UIApplication.shared.keyWindow else { throw Lost(description: "the app shows no window") }
        w.type(code, letters)
    }
    private static func step(_ s: String) throws {
        let words = s.split(separator: " ", maxSplits: 1).map(String.init), rest = words.count > 1 ? words[1] : ""
        switch words[0] {
        case "tap": let p = try point(rest), f = Finger(p, in: try window(at: p)); f.down(); wait(0.05); f.up()
        case "double": let p = try point(rest), w = try window(at: p); for n in 1...2 { let f = Finger(p, in: w, taps: n); f.down(); wait(0.05); f.up(); wait(0.05) }
        case "hold": let p = try point(rest), f = Finger(p, in: try window(at: p)); f.down(); wait(0.8); f.up()
        case "swipe":
            let parts = rest.split(separator: " ", maxSplits: 1).map(String.init), whole = UIScreen.main.bounds
            let ways: [String: CGPoint] = ["up": CGPoint(x: 0, y: -300), "down": CGPoint(x: 0, y: 300), "left": CGPoint(x: -200, y: 0), "right": CGPoint(x: 200, y: 0)]
            guard let way = parts.first.flatMap({ ways[$0] }) else { throw Lost(description: "swipe up, down, left or right") }
            let from = parts.count > 1 ? try point(parts[1]) : CGPoint(x: whole.midX - way.x / 2, y: whole.midY - way.y / 2)
            try drag(from: from, to: CGPoint(x: from.x + way.x, y: from.y + way.y), in: 0.2)
        case "drag":
            let ends = rest.components(separatedBy: " to ")
            guard ends.count == 2 else { throw Lost(description: "drag A to B, each a name or X,Y") }
            try drag(from: try point(ends[0]), to: try point(ends[1]), in: 0.5)
        case "type": for c in rest { try press(UIKeyboardHIDUsage(rawValue: 0), String(c)) }
        case "key":
            guard let code = keys[rest] else { throw Lost(description: "the keys are \(keys.keys.sorted().joined(separator: ", "))") }
            try press(code, "")
        case "wait":
            if let seconds = Double(rest) { wait(seconds); return }
            let until = CACurrentMediaTime() + 10
            while true { do { _ = try place(of: rest); return } catch { if CACurrentMediaTime() > until { throw error }; wait(0.05) } }
        case "look": UIScreen.main.style = rest == "dark" ? .dark : .light
        case "shot": write(to: rest); return
        default: throw Lost(description: "a step is tap, double, hold, swipe, drag, type, key, wait, look or shot")
        }
        settle(0.15, most: 3)
    }
}
