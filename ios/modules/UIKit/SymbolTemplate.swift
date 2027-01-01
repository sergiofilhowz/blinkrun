import CoreGraphics
import Foundation

/// An app's own symbol: a `symbolset` of its catalogue, with a file of SVG as Apple's app for symbols writes them. It has a drawing for each of nine
/// weights and three scales, or the small ones of the thinnest, the usual and the boldest, between which all others lie (SymbolLaw.swift).
nonisolated final class SymbolTemplate: @unchecked Sendable {
    enum Mode: String { case monochrome, hierarchical, multicolor }
    /// One of the shapes of a drawing: in hundredths of the letters' size, from the left margin and from the middle of a capital, and the layers that it is in.
    private struct Part { var path: CGPath, classes: [String] }
    private struct Drawing {
        var width: CGFloat, parts: [Part], box: CGRect
        var extent: SymbolExtent { SymbolExtent(left: box.minX / 100, width: box.width / 100, right: (width - box.maxX) / 100, up: -box.minY / 100, down: box.maxY / 100) }
    }
    /// A layer as a mode of colouring has it: its colour or rank by name, and what the file says of it.
    private struct Layer { var number: Int, name: String, says: [String: String] }

    let title: String
    /// How it wants to be coloured where nobody says it
    let wish: String?
    private var drawings: [String: Drawing] = [:], layers: [Mode: [Layer]] = [:], mixes = false, mirrored: SymbolTemplate?

    private static let lock = NSRecursiveLock()
    nonisolated(unsafe) private static var all: [String: SymbolTemplate?] = [:]
    static func of(_ folder: String) -> SymbolTemplate? {
        lock.withLock {
            if let t = all[folder] { return t }
            let t = read(folder)
            all[folder] = .some(t)
            return t
        }
    }
    private static func read(_ folder: String) -> SymbolTemplate? {
        guard let d = FileManager.default.contents(atPath: folder + "/Contents.json"), let says = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return nil }
        let some = (says["symbols"] as? [[String: Any]] ?? []).filter { ["universal", "iphone"].contains($0["idiom"] as? String ?? "universal") && $0["filename"] != nil }, wish = (says["properties"] as? [String: Any])?["symbol-rendering-intent"] as? String
        func make(_ e: [String: Any]?) -> SymbolTemplate? { (e?["filename"] as? String).flatMap { n in FileManager.default.contents(atPath: folder + "/" + n) }.flatMap { SymbolTemplate([UInt8]($0), title: String(folder.split(separator: "/").last!.dropLast(10)), wish: wish) } }
        let back = some.first { $0["language-direction"] as? String == "right-to-left" }, t = make(some.first { $0["language-direction"] as? String != "right-to-left" } ?? back)
        if let back { t?.mirrored = make(back) }
        return t
    }

    private init?(_ bytes: [UInt8], title: String, wish: String?) {
        (self.title, self.wish) = (title, wish)
        guard let f = SVGReader.opened(bytes) else { return nil }
        // Which form of the file it is: in the first the margins are another thing, and half a point is free on each side.
        let mark = Array("Template v.".utf8), version = (0..<max(0, bytes.count - mark.count - 1)).first { bytes[$0] == mark[0] && bytes[$0..<$0 + mark.count].elementsEqual(mark) }.map { Int(bytes[$0 + mark.count]) - 48 } ?? 2
        func line(_ id: String) -> (CGFloat, CGFloat)? { f.ids[id].flatMap { t in SVGReader.numbers(t.has["x1"] ?? "").first.flatMap { x in SVGReader.numbers(t.has["y1"] ?? "").first.map { (x, $0) } } } }
        /// What is inside, seen from `left` and the middle of a capital
        func drawn(_ n: String, _ left: CGFloat, _ middle: CGFloat) -> (parts: [Part], box: CGRect)? {
            guard let g = f.ids[n] else { return nil }
            var parts: [Part] = [], box = CGRect.null
            f.each(g, CGAffineTransform(translationX: -left, y: -middle)) { t, path in
                guard !path.isEmpty else { return }
                parts.append(Part(path: path, classes: (t.has["class"] ?? "").split(separator: " ").map(String.init)))
                // What the file strokes counts where the file says something of its layer, though nothing of it is seen.
                let s = f.said(t), wide = !parts.last!.classes.contains { $0.contains("-") && !f.says("." + $0).isEmpty } || s["stroke"] ?? "none" == "none" ? 0 : SVGReader.numbers(s["stroke-width"] ?? "1").first ?? 1
                box = box.union(path.boundingBox.insetBy(dx: -wide / 2, dy: -wide / 2))
            }
            return parts.isEmpty ? nil : (parts, box)
        }
        // Files of the first two versions have the margins of one drawing only, and what is free there is free beside each.
        var beside: (left: CGFloat, right: CGFloat)?
        if let left = line("left-margin")?.0, let right = line("right-margin")?.0, let d = drawn("Regular-M", left, 0) { beside = (d.box.minX, right - left - d.box.maxX) }
        for s in ["S", "M", "L"] {
            guard let foot = line("Baseline-" + s)?.1 else { continue }
            let middle = line("Capline-" + s).map { ($0.1 + foot) / 2 } ?? foot - 35.23
            for w in Self.weights {
                let n = w + "-" + s
                let own = line("left-margin-" + n).flatMap { l in line("right-margin-" + n).map { (left: l.0, right: $0.0) } }
                if let own, version != 1 {
                    if let d = drawn(n, own.left, middle) { drawings[n] = Drawing(width: own.right - own.left, parts: d.parts, box: d.box) }
                } else if let free = own == nil ? beside : (0.5, 0.5), let at = drawn(n, 0, middle)?.box.minX, let d = drawn(n, at - free.left, middle) {
                    drawings[n] = Drawing(width: d.box.maxX + free.right, parts: d.parts, box: d.box)
                }
            }
        }
        guard !drawings.isEmpty else { return nil }
        if let a = drawings["Ultralight-S"], let b = drawings["Regular-S"], let c = drawings["Black-S"], drawings.count < 27 { mixes = Self.fit(a, b) && Self.fit(b, c) }
        for m in [Mode.monochrome, .hierarchical, .multicolor] {
            var found: [Int: Layer] = [:]
            for c in Set(drawings.values.flatMap { $0.parts.flatMap(\.classes) }) where c.hasPrefix(m.rawValue + "-") {
                let p = c.dropFirst(m.rawValue.count + 1).split(separator: ":", maxSplits: 1)
                if let n = p.first.flatMap({ Int($0) }) { found[n] = Layer(number: n, name: p.count > 1 ? String(p[1]) : "", says: f.says("." + c)) }
            }
            layers[m] = found.values.sorted { $0.number < $1.number }
        }
    }
    private static let weights = ["Ultralight", "Thin", "Light", "Regular", "Medium", "Semibold", "Bold", "Heavy", "Black"], values: [CGFloat] = [-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62]
    /// Whether there is something between two drawings: they have the same steps.
    private static func fit(_ a: Drawing, _ b: Drawing) -> Bool {
        a.parts.count == b.parts.count && zip(a.parts, b.parts).allSatisfy { p, q in
            p.path.steps.count == q.path.steps.count && zip(p.path.steps, q.path.steps).allSatisfy { s, t in
                switch (s, t) { case (.move, .move), (.line, .line), (.quad, .quad), (.curve, .curve), (.close, .close): true; default: false }
            }
        }
    }

    /// Whether there is a drawing for this scale; the other scales' aren't taken for it.
    func has(_ look: Symbol.Look) -> Bool { mixes || nearest(look) != nil }
    /// The drawing of just this weight, which goes before any mixture; otherwise the usual one.
    private func drawn(_ look: Symbol.Look) -> Drawing? { zip(Self.weights, Self.values).first { abs($0.1 - look.weight) < 0.001 }.flatMap { drawings[$0.0 + Self.scale(look)] } }
    private static func scale(_ look: Symbol.Look) -> String { switch look.scale { case .small: "-S"; case .medium: "-M"; case .large: "-L" } }
    private func nearest(_ look: Symbol.Look) -> Drawing? {
        let s = Self.scale(look)
        return drawn(look) ?? drawings["Regular" + s] ?? zip(Self.weights, Self.values).filter { drawings[$0.0 + s] != nil }.min { abs($0.1 - look.weight) < abs($1.1 - look.weight) }.flatMap { drawings[$0.0 + s] }
    }
    private var three: (Drawing, Drawing, Drawing) { (drawings["Ultralight-S"]!, drawings["Regular-S"]!, drawings["Black-S"]!) }
    private func extent(_ look: Symbol.Look) -> (SymbolExtent, margin: CGFloat)? {
        // What is free above and below is as in the system's small ones, and grows only with what is mixed.
        let free = SymbolExtent.margin * 0.7837
        guard let m = mix(look) else { return nearest(look).map { ($0.extent, free) } }
        let (a, b, c) = three
        return (.mixed(m, a.extent, b.extent, c.extent), free * m.scale)
    }
    /// How much of the three small ones is in it, if it is mixed.
    private func mix(_ look: Symbol.Look) -> SymbolMix? {
        guard mixes, drawn(look) == nil else { return nil }
        guard look.scale == .small else { return SymbolMix(look).ofSmall }
        return abs(look.weight + 0.4) < 0.001 ? SymbolMix(thin: 1 / 3, usual: 2 / 3, bold: 0) : SymbolMix(Symbol.Look(weight: look.weight))
    }
    /// A margin within the outline leaves room for that, which sticks out of what it is lined up by.
    func room(_ look: Symbol.Look) -> SymbolRoom { extent(look).map { e, free in var x = e; (x.left, x.right) = (max(0, e.left), max(0, e.right)); return SymbolRoom(x, margin: free, size: look.size, out: (x.left - e.left, x.right - e.right)) } ?? SymbolRoom(SymbolExtent(left: 0, width: 0, right: 0, up: 0, down: 0), margin: 0, size: 0) }

    /// What it is painted of in a room that has its size, or is stretched: each layer of a mode, from the back to the front.
    func pieces(size: CGSize, look: Symbol.Look, mode: Mode, turned: Bool) -> [SymbolPiece] {
        if turned, let mirrored { return mirrored.pieces(size: size, look: look, mode: mode, turned: false) }
        guard let (x, _) = extent(look) else { return [] }
        let r = room(look), sx = size.width / max(0.01, r.size.width), sy = size.height / max(0.01, r.size.height), k = look.size / 100
        // The outline's box is where the room has its ink.
        let t = CGAffineTransform(a: k * sx, b: 0, c: 0, d: k * sy, tx: (r.ink.minX - x.left * look.size) * sx, ty: (r.ink.maxY - x.down * look.size) * sy)
        let parts: [Part]
        if let m = mix(look) {
            let (a, b, c) = three
            parts = b.parts.indices.map { i in Part(path: Self.mixed(m, a.parts[i].path, b.parts[i].path, c.parts[i].path), classes: b.parts[i].classes) }
        } else { parts = nearest(look)!.parts }
        func together(_ some: [Part]) -> CGPath { let p = CGMutablePath(); for s in some { p.addPath(s.path, transform: t) }; return p }
        let mode = layers[mode]!.isEmpty ? .monochrome : mode
        guard !layers[mode]!.isEmpty else { return [SymbolPiece(path: together(parts), line: 0, filled: true)] }
        var out: [SymbolPiece] = []
        for l in layers[mode]! {
            let c = "\(mode.rawValue)-\(l.number)", path = together(parts.filter { $0.classes.contains { $0 == c || $0.hasPrefix(c + ":") } }), share = l.says["opacity"].flatMap { SVGReader.numbers($0).first } ?? 1
            if l.says["-sfsymbols-clear-behind"] == "true" { out.append(SymbolPiece(path: path, line: 0, filled: true, cut: .always)) }
            guard share > 0 else { continue }
            var p = SymbolPiece(path: path, line: 0, filled: true, rank: ["primary": 0, "secondary": 1, "tertiary": 2][l.name] ?? 0)
            p.share = share
            // It is lit from just there on, other than the system's.
            p.from = l.says["-sfsymbols-variable-threshold"].flatMap { SVGReader.numbers($0).first }.map { $0 > 0 ? $0.nextDown : 0 }
            if mode == .multicolor, l.name != "tintColor" { p.dye = l.name == "white" ? .white : l.name == "black" ? .black : UIColor.ofSystem(l.name) ?? l.says["fill"].flatMap { SVGReader.color($0, CGColor(gray: 0, alpha: 1)) }.map { UIColor(cgColor: $0) } }
            out.append(p)
        }
        return out
    }
    private static func mixed(_ m: SymbolMix, _ a: CGPath, _ b: CGPath, _ c: CGPath) -> CGPath {
        func at(_ p: CGPoint, _ q: CGPoint, _ r: CGPoint) -> CGPoint { CGPoint(x: m(p.x, q.x, r.x), y: m(p.y, q.y, r.y)) }
        return CGPath(steps: b.steps.indices.map { i in
            switch (a.steps[i], b.steps[i], c.steps[i]) {
            case (.move(let p), .move(let q), .move(let r)): .move(at(p, q, r))
            case (.line(let p), .line(let q), .line(let r)): .line(at(p, q, r))
            case (.quad(let p, let d), .quad(let q, let e), .quad(let r, let f)): .quad(at(p, q, r), control: at(d, e, f))
            case (.curve(let p, let d, let g), .curve(let q, let e, let h), .curve(let r, let f, let i)): .curve(at(p, q, r), at(d, e, f), at(g, h, i))
            default: .close
            }
        })
    }
}
