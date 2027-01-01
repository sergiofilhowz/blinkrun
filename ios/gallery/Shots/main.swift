import Foundation
@testable import Gallery
import SwiftUI
import UniformTypeIdentifiers
@_spi(Modules) import QuartzCore
@_spi(Fingers) @_spi(Modules) import UIKit

// The gallery's screens as pictures: `Shots FOLDER [dark] [NAME ...]` writes FOLDER/NAME.png for each, and says how long it took.
// `NAME:step,step` does something first: a step is the label of what a finger taps, `hold=label` a long press, `press=label` a finger that
// is still down in the picture, `twice=label` two taps, `left=label` and `right=label` a swipe, and `XxY` instead of a label is a place, and `wait` nothing
// for a moment; `flick=AxBxCxDxSPEED` and `pull=AxBxCxDxSPEED` go from A, B to C, D, `carry=` after a long press, and `drop` lets go; `type=` taps keys, the last RETURN say. `film=SECONDS` as the last makes many, one after the other. With `NAME~more:…` the picture is called NAMEmore. A space in a label is written as `_`.

@MainActor func wait(_ s: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
/// All that lie on the screen, the keyboard over the others.
@MainActor func windows(_ w: UIWindow) -> [UIWindow] { [w] + (w.windowScene?.windows ?? []).filter { $0 !== w && $0 !== Keyboard.window } + [Keyboard.window].compactMap { $0 } }
/// The middle of what is read like that, on the screen.
@MainActor func place(of label: String, in window: UIWindow) -> CGPoint? {
    func look(_ o: NSObject) -> CGRect? {
        if let v = o as? UIView, v.isHidden { return nil }
        if o.accessibilityLabel == label, o.accessibilityFrame.width > 0 { return o.accessibilityFrame }
        for one in (o.accessibilityElements ?? []).reversed() { if let one = one as? NSObject, let r = look(one) { return r } }
        for one in ((o as? UIView)?.subviews ?? []).reversed() { if let r = look(one) { return r } }
        return nil
    }
    for w in windows(window).reversed() { if let r = look(w) { return CGPoint(x: r.midX, y: r.midY) } }
    return nil
}
@MainActor func step(_ s: String, in window: UIWindow) -> Finger? {
    let parts = s.split(separator: "=", maxSplits: 1).map(String.init), kind = parts.count > 1 ? parts[0] : "tap", what = parts.last!.replacingOccurrences(of: "_", with: " ")
    if what == "wait" { wait(0.3); return nil }
    let two = what.split(separator: "x").compactMap { Double($0) }, at = two.count == 2 ? CGPoint(x: two[0], y: two[1]) : place(of: what, in: window)
    // From, to, and points in a second: a finger that lets go as fast as it is, or one that stays there.
    if kind == "flick" || kind == "pull" || kind == "carry" {
        let n = what.split(separator: "x").compactMap { Double($0) }
        guard n.count == 5 else { print("\(s) is no way for a finger"); return nil }
        let a = CGPoint(x: n[0], y: n[1]), b = CGPoint(x: n[2], y: n[3]), far = hypot(b.x - a.x, b.y - a.y), f = Finger(a, in: window)
        f.down()
        if kind == "carry" { wait(1.5) }
        let from = CACurrentMediaTime()
        while true {
            wait(1.0 / 60)
            let k = min(1, (CACurrentMediaTime() - from) * n[4] / far)
            f.move(to: CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k))
            if k >= 1 { break }
        }
        if kind != "flick" { wait(0.1); return f }
        f.up()
        return nil
    }
    // On the keys, one after the other; RETURN is the one that ends a line.
    if kind == "type" {
        func key(_ names: [String]) -> Bool {
            guard let keys = Keyboard.window, let name = names.first(where: { place(of: $0, in: keys) != nil }), let at = place(of: name, in: keys) else { return false }
            let f = Finger(at, in: keys)
            f.down(); f.up(); wait(0.05)
            return true
        }
        for c in what.replacingOccurrences(of: "RETURN", with: "\n") {
            let names = c == " " ? ["space"] : c == "\n" ? ["return", "Search", "Go", "Done", "Send", "Next"] : [String(c), c.uppercased(), c.lowercased()]
            if !key(names), !(key(["numbers", "letters"]) && key(names)) { print("no key is called \(c)") }
        }
        return nil
    }
    guard let at else { print("nothing is called \(what)"); return nil }
    let on = windows(window).last { !$0.isHidden && $0.hitTest($0.convert(at, from: nil), with: nil) != nil } ?? window
    let f = Finger(at, in: on)
    f.down()
    switch kind {
    case "hold": wait(0.6); f.up()
    case "press": wait(0.6); return f
    case "twice": f.up(); let g = Finger(at, in: on, taps: 2); g.down(); g.up()
    case "left", "right": for i in 1...20 { f.move(to: CGPoint(x: at.x + CGFloat(i) * (kind == "left" ? -8 : 8), y: at.y)); wait(0.01) }; f.up()
    default: f.up()
    }
    wait(0.1)
    return nil
}

@MainActor func shoot() throws {
    let words = Array(CommandLine.arguments.dropFirst()), dark = words.contains("dark"), wanted = words.dropFirst().filter { $0 != "dark" }
    guard let folder = words.first else { print("which folder?"); exit(2) }
    // What an app's start does.
    startTypes()
    UIScreen.main.style = dark ? .dark : .light
    // As the pictures from Apple's simulator have it.
    Status.now.hour = "09:41"
    Status.now.charging = true
    // Apple's pictures have the line at the bottom only now and then.
    Status.now.line = ProcessInfo.processInfo.environment["LINE"] != nil

    for one in wanted.isEmpty ? Screens.all.map(\.name) : Array(wanted) {
        let parts = one.split(separator: ":", maxSplits: 1).map(String.init), name = parts[0].split(separator: "~").map(String.init)
        guard Screens.all.contains(where: { $0.name == name[0] }) || name[0] == "motions" || name[0].hasPrefix("top") || name[0].hasPrefix("searches") else { continue }
        let began = Date(), window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        window.backgroundColor = .systemBackground
        window.rootViewController = UIHostingController(rootView: Gallery(name: name[0]))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        // What a screen does as it appears is done by then, also where the machine has much else to do: that takes turns of the loop, not only time.
        for _ in 0..<5 { wait(0.01) }
        // Its second sheet comes a second after the first.
        if name[0] == "sheetsheet" { wait(2) }
        let laid = Date()
        var down: [Finger] = []
        let steps = parts.count > 1 ? parts[1].split(separator: ",") : []
        for s in steps where !s.hasPrefix("film=") { if s == "drop" { down.forEach { $0.up() }; down = [] } else if let f = step(String(s), in: window) { down.append(f) } }
        // A film: pictures as fast as they come, each with the moment it is of.
        if let last = steps.last, last.hasPrefix("film="), let long = Double(last.dropFirst(5)) {
            let from = CACurrentMediaTime()
            var n = 0
            while CACurrentMediaTime() - from < long {
                wait(0.005)
                Frame.stands = CACurrentMediaTime()
                try window.screen.picture().pngData()!.write(to: URL(fileURLWithPath: folder).appendingPathComponent(String(format: "%@-%03d.png", name.joined(), n)))
                print(n, String(format: "%.3f", Frame.time - from))
                Frame.stands = nil
                n += 1
            }
            window.isHidden = true
            continue
        }
        // What turns once a second is always seen in the same place.
        // What the system moves by itself is where it goes by then: the digits that roll take longest, 1.2 s.
        Frame.stands = (CACurrentMediaTime() + (ProcessInfo.processInfo.environment["PART"] == nil ? 1.5 : 0)).rounded(.up)
        defer { Frame.stands = nil }
        let ready = Date(), picture = window.screen.picture(), done = Date()
        try picture.pngData()!.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name.joined() + (dark ? "-dark" : "") + ".png"))
        print(name.joined(), "laid out in \(Int(laid.timeIntervalSince(began) * 1000 - 50)) ms, painted in \(Int(done.timeIntervalSince(ready) * 1000)) ms")
        down.forEach { $0.up() }
        window.isHidden = true
    }
}
try MainActor.assumeIsolated { try shoot() }
exit(0)
