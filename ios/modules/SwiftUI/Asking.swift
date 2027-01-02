@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// What a test of the interface finds in a tree of SwiftUI: the elements that VoiceOver has (Speaking.swift), and besides them the
// bars, the lists and their cells, and the parts that a control is made of.

extension Box {
    func piece(_ k: Kind, _ label: String? = nil, value: String? = nil, name: String? = nil, at r: CGRect? = nil, in inside: [NSObject] = [], byPlace: Bool = false) -> Voiced {
        let v = Voiced(self)
        v.isAccessibilityElement = inside.isEmpty
        (v.accessibilityLabel, v.accessibilityValue, v.accessibilityIdentifier) = (label, value, name)
        if !env.isEnabled { v.accessibilityTraits = .notEnabled }
        v.more = AskedPart(k, inside, byPlace: byPlace, frame: r)
        return v
    }
    /// A rectangle of the canvas, on the screen.
    func seen(_ r: CGRect) -> CGRect { (canvas.flatMap { c in c.view.window.map { c.view.convert(r, to: $0) } } ?? r).tidy(env.displayScale) }
    /// The pixels of it: a button, a switch and a row have whole ones, where words are told to the last digit.
    func whole(_ r: CGRect) -> CGRect {
        let k = max(1, env.displayScale)
        func at(_ v: CGFloat) -> CGFloat { (v * k + 0.501).rounded(.down) / k }
        let x = at(r.minX), y = at(r.minY)
        return CGRect(x: x, y: y, width: at(r.maxX) - x, height: at(r.maxY) - y)
    }
    /// What a box has that is more than those in it.
    var told: [NSObject]? {
        switch self {
        case let b as ScreenBox: return b.screen()
        case let b as TabsBox:
            guard let row = b.row else { return nil }
            let tabs = row.spoken()
            for (i, one) in tabs.enumerated() {
                guard let t = one as? Voiced else { continue }
                // A picture of the app's own isn't told, and where a tab has one none goes by its picture.
                // All there is of a small row is the picture, which a button usually goes by.
                func only(_ b: Box) -> PictureBox? { b as? PictureBox ?? b.inside.lazy.compactMap(only).first }
                // So is one that stands apart.
                func last(_ b: Box) -> PictureBox? { b as? PictureBox ?? b.inside.reversed().lazy.compactMap(last).first }
                let pictures = ((b.isApart && !b.isSeeking && i == tabs.count - 1 ? last(row)?.spoken() : b.isSmall ? only(row)?.spoken() : t.more?.inside) ?? []).filter { ($0 as? Voiced)?.more?.symbol != nil }
                var given: String?
                for case let p as Voiced in pictures {
                    // Here it is as large as its room.
                    p.more?.frame = nil
                    guard let n = p.more?.symbol else { continue }
                    given = n
                    p.accessibilityLabel = SymbolWords.low(n)
                    if Symbol.isKnown(n + ".fill") { p.more!.symbol = n + ".fill"; p.accessibilityLabel = SymbolWords.low(n + ".fill") }
                }
                t.more = AskedPart(.button, pictures, symbol: b.isSmall || b.env.verticalSizeClass == .compact || (b.node as? any Tabbed)?.isNamed(i) == false ? nil : given)
            }
            var whole = frame
            whole.origin.y = row.frame.minY - b.down
            whole.size.height = b.env.verticalSizeClass == .compact ? 64 : 83
            if b.env.verticalSizeClass == .compact, let all = b.canvas?.view.bounds { (whole.origin.x, whole.size.width) = (all.minX, all.width) }
            // What an app has over the row comes before it, and after it where it is beside it.
            if Asked.isDeep { return [b.shelled(tabs, seen(whole))] }
            let bar = [piece(.tabBar, String(system: "Tab Bar"), at: seen(whole), in: tabs)], more = b.accessory.map { [piece(.other, at: seen($0.frame), in: $0.spoken())] } ?? []
            return [piece(.other, in: b.own.spoken() + (b.isSmall ? bar + more : more + bar))]
        case let b as PageBox where Asked.isDeep:
            let all = b.own.spoken()
            return all.isEmpty ? [] : [shell(all.count > 1 ? all.room : seen(b.own.frame), all)]
        case let b as PagesBox:
            // Only the page that shows is there.
            // It lies on whole px, as a view of UIKit does.
            let k = max(1, b.env.displayScale), (top, low) = ((frame.minY * k).rounded() / k, (frame.maxY * k).rounded() / k)
            let r = seen(CGRect(x: frame.minX, y: top, width: frame.width, height: low - top)), here = b.own.spoken().flatMap { ($0 as? HostingScrollView)?.said ?? [$0] }.filter { $0.asked.intersection(r).width > 1 }
            // They scroll up and down too, at Apple's, with nothing that is out of sight.
            var bars: [Voiced] = []
            if let v = b.node?.firstScroll?.scroll, b.count() > 0 {
                let (room, _) = v.barRoom(r), x = r.maxX - room.right - 3, y = r.minY + room.top, h = r.height - room.top - room.bottom
                bars = (0..<2).map { _ in piece(.other, String(system: "Vertical scroll bar") + ", " + String(system: "{0} pages", one: "{0} page", b.count()), value: String(systemPercent: 0), at: CGRect(x: x - 30, y: y, width: 30, height: h), in: [piece(.other, at: v.hasShownBars ? CGRect(x: x - 3, y: y + 3, width: 3, height: h - 6) : CGRect(x: x - 3, y: y + h - 10, width: 3, height: 7))]) }
            }
            return [piece(.collectionView, at: r, in: [piece(.cell, at: r, in: Asked.isDeep ? [shells(here.isEmpty ? 4 : 3, r, here)] : here)] + bars)] + (b.dots?.spoken() ?? [])
        case let b as RowBox:
            guard let side = b.side, side.aside.to > 0 else {
                let all = b.own.spoken()
                for case let v as Voiced in all where v.more?.fillsRow == true { v.more!.frame = seen(whole(b.frame)) }
                let out = cell(all, b.frame, chosen: b.isChosen)
                if let v = out.first as? Voiced {
                    let beside = marks(b, named: all)
                    // What is read of one that can be taken away says so first.
                    if b.sign != nil, let one = v.more!.inside?.lazy.compactMap({ $0 as? Voiced }).first(where: { !$0.isMore }), one.more?.kind != .button, let l = one.accessibilityLabel, !l.isEmpty { one.accessibilityLabel = String(system: "Remove") + String(system: ", ") + l }
                    v.more!.inside? += beside
                }
                return out
            }
            // It is where it was moved to, and the buttons are beside it, in the order of the screen.
            let by = side.right ? -side.aside.to : side.aside.to, inside = b.own.spoken()
            func move(_ o: NSObject) { if let v = o as? Voiced { v.more = v.more ?? AskedPart(); v.more!.frame = (v.more!.frame ?? v.accessibilityFrame).offsetBy(dx: by, dy: 0); v.more!.inside?.forEach(move) } }
            inside.forEach(move)
            let words = side.titles(b.frame)
            func px(_ r: CGRect) -> CGRect { let k = max(1, env.displayScale); return CGRect(x: (r.minX * k).rounded() / k, y: (r.minY * k).rounded() / k, width: (r.width * k - 0.01).rounded(.up) / k, height: (r.height * k - 0.01).rounded(.up) / k) }
            let buttons = zip(side.buttons, side.places(b.frame)).enumerated().map { i, one -> Voiced in
                let (one, r) = one, p = piece(.button, one.title, name: (one.name ?? one.symbol).flatMap { $0.isEmpty ? nil : $0 }, at: seen(r), in: one.title.isEmpty ? [] : [piece(.staticText, one.title, at: seen(px(words[i])))])
                p.act = one.press
                return p
            }
            let own = cell(inside, b.frame.offsetBy(dx: by, dy: 0)), all = (side.right ? buttons.reversed() : buttons) as [NSObject]
            let beside = Asked.isDeep ? [b.shelled(all, side)] : all
            return side.right ? own + beside : beside + own
        case let b as HeadBox: return cell(b.own.spoken(), CGRect(x: b.frame.minX + b.side, y: b.frame.minY + b.gap, width: b.frame.width - 2 * b.side, height: b.frame.height - b.gap))
        default: return nil
        }
    }
    /// What stands beside a row while the list is edited: the handle that it is carried by, a button, and the sign that takes it away or the circle that
    /// says whether it is chosen, pictures.
    private func marks(_ b: RowBox, named all: [NSObject]) -> [NSObject] {
        var out: [NSObject] = []
        let mid = b.frame.midY, name = all.lazy.compactMap(\.accessibilityLabel).first { !$0.isEmpty } ?? ""
        func ring(_ label: String, _ name: String, _ x: CGFloat) -> NSObject { piece(.image, label, name: name, at: seen(CGRect(x: x - 12.833, y: mid - 13, width: 25.667, height: 25.667))) }
        if let h = b.handle {
            let r = CGRect(x: h.midX - 13.417, y: mid - 22, width: 27, height: 44)
            out.append(piece(.button, String(system: "Reorder {0}", name), at: seen(r), in: [piece(.image, String(system: "drag"), name: "line.horizontal.3", at: seen(CGRect(x: r.minX, y: mid - 7.5, width: 27, height: 15)))]))
        }
        if let s = b.sign { out.append(ring(String(system: "remove"), "minus.circle.fill", s.midX)) }
        if let c = b.circle { out.append(ring(b.isChosen ? String(system: "selected") : String(system: "Circle"), b.isChosen ? "checkmark.circle.fill" : "circle", c.x)) }
        return out
    }
    /// What is lazy is one thing for a test, around all that is told of its rows; a stack and a grid of the plain kind are nothing.
    func around(_ all: [NSObject]) -> [NSObject] {
        guard Asked.isOn, !all.isEmpty, self is LazyStack || self is Cells, !(node is ListNode) else { return all }
        let one = piece(.other, at: all.room, in: all, byPlace: true)
        one.more!.isLone = true
        return [one]
    }
    /// A row of a list, unless it is out of sight. What is alone in it is as large as it is.
    private func cell(_ inside: [NSObject], _ r: CGRect, chosen: Bool = false) -> [NSObject] {
        let r = seen(whole(r))
        if let v = canvas?.view, v.window != nil, !v.convert(v.bounds, to: nil).intersects(r) { return [] }
        let units = inside.filter { ($0 as? Voiced)?.isMore != true }
        if units.count == 1, let v = units[0] as? Voiced, v.more?.kind != .slider, v.isAccessibilityElement { v.more = v.more ?? AskedPart(); v.more!.frame = r }
        let all = piece(.cell, at: r, in: inside, byPlace: true)
        if chosen { for one in [all] + inside { one.accessibilityTraits.insert(.selected) } }
        return [all]
    }
}
extension NSObject {
    /// Where a test finds it
    var asked: CGRect { (self as? UIResponder)?.part?.frame ?? (self as? UIView).map { $0.convert($0.bounds, to: nil) } ?? accessibilityFrame }
}
extension ScreenBox {
    fileprivate func screen() -> [NSObject] {
        let (content, bar, low) = asked, all_ = canvas.map { $0.view.convert($0.view.bounds, to: nil) } ?? frame, whole = apart ? CGRect(x: all_.minX, y: seen(onPixels).minY, width: all_.width, height: all_.maxY - seen(onPixels).minY) : all_
        var all: [NSObject] = []
        if let bar { all.append(piece(.navigationBar, name: bar.name, at: seen(bar.frame), in: bar.inside, byPlace: true)) }
        let row = { (low: [NSObject]) in self.piece(.toolbar, String(system: "Toolbar"), name: "Toolbar", at: whole, in: Asked.isDeep ? [self.shelled(low: low, whole)] : low) }
        // An old one, but as a stack, with columns, or one that something is beside: two controllers of UIKit's are around it.
        let isOld = env.told("oldStack") == false, isApart = env.told["inspected"] != nil
        if Asked.isDeep {
            // What a row of tabs has no room for: the list is a view of UIKit's, and a page is as it is in a tab.
            if env.told["stackName"] != nil { return [shell(whole, [all.first, hasBack ? own.first?.page(whole) : shells(2, whole, content), row([])].compactMap { $0 })] }
            let page = shell(whole, content, byPlace: true)
            // What a search finds would lie over the page, in a place of its own. Who was pushed on an old one is in a stack once more.
            if isSought || holdsSearch { all.append(shells(2, whole, [shell(whole, [page]), shells(3, whole, [])])) } else if isOld, hasBack { all.append(shells(3, whole, [shells(3, whole, [page]), row([])])) } else { all.append(shells(3, whole, [page])) }
            all.append(row(low))
            return isColumn || isOld || isApart ? [shell(whole, [shells(2, whole, [shells(isApart ? 4 : 2, whole, all), row([])]), shells(2, whole, [])])] : [shell(whole, all)]
        }
        all += [piece(.other, in: content, byPlace: true), row(low)]
        // An old `NavigationView` and a view with columns are another controller around this one, with a row of its own, and who is pushed is in a third.
        let more = (isColumn ? 1 : isOld ? hasBack ? 2 : 1 : 0) + (isApart ? 1 : 0)
        return (0..<more).reduce([piece(.other, in: all)]) { inner, _ in [piece(.other, in: inner + [row([])])] }
    }
}
extension PressBox {
    /// One with a round border is as large as the circle in its room.
    private var circle: CGRect? {
        guard let n = node, (n.env.told("buttonBorderShape") as ButtonBorderShape?)?.own == 3, n.env.told["buttonStyle"] != nil else { return nil }
        let r = whole(frame), d = min(r.width, r.height)
        return seen(CGRect(x: r.midX - d / 2, y: r.midY - d / 2, width: d, height: d))
    }
    /// All that it is, is a picture in a row, and nothing is done for its looks: then it is where that is drawn, which may be smaller than its room.
    private var isPicture: Bool { guard let n = node, n.inList, n.env.told["buttonStyle"]?.first is PlainButtonStyle, let p = first(own), p.image.symbol != nil else { return false }; return abs(p.frame.width - frame.width) < 0.01 && abs(p.frame.height - frame.height) < 0.01 }
    private func first(_ b: Box) -> PictureBox? { b as? PictureBox ?? b.inside.lazy.compactMap(first).first }
    /// What is in a button: nothing, where that is one thing with a name that the button has as well.
    func pressing(_ inside: [NSObject]) -> AskedPart {
        guard Asked.isOn else { return AskedPart() }
        // Its name has all the room that its value leaves over.
        let value = inside.first { ($0 as? Voiced)?.isValue == true }, inside = inside.filter { $0 !== value }
        if let value, case let words = inside.compactMap({ $0 as? Voiced }).filter({ $0.accessibilityTraits.contains(.staticText) }), words.count == 1 {
            let r = words[0].more?.frame ?? words[0].accessibilityFrame
            words[0].more = words[0].more ?? AskedPart()
            words[0].more!.frame = CGRect(x: r.minX, y: r.minY, width: value.accessibilityFrame.maxX - r.minX, height: r.height)
        }
        if inside.count == 1 {
            let one = inside[0] as? Voiced, kind = one?.more
            return AskedPart(.button, kind?.kind == .button ? inside : [], frame: circle ?? (isPicture ? kind?.frame : nil), symbol: one?.isOfLabel == true && env.told["inBar"] != nil ? nil : kind?.symbol)
        }
        // A label's words are as large as the button, but in a row of a list.
        let words = inside.compactMap { $0 as? Voiced }.filter { $0.isOfLabel && !$0.accessibilityTraits.contains(.image) }
        if node?.inList != true, words.count == 1, (words[0].more?.frame ?? frame).width < frame.width - 0.01, inside.allSatisfy({ ($0 as? Voiced)?.isOfLabel == true }) { words[0].more = AskedPart(frame: seen(whole(frame))) }
        // Where they begin at one place the picture is first here.
        return AskedPart(.button, words.count == 1 ? inside.filter { $0.accessibilityTraits.contains(.image) } + inside.filter { !$0.accessibilityTraits.contains(.image) } : inside, byPlace: true)
    }
}
extension Marked {
    /// In a row it takes less room than it has: where it really is.
    func high(_ h: CGFloat) -> CGRect { seen(whole(CGRect(x: frame.minX, y: frame.midY - max(h, frame.height) / 2, width: frame.width, height: max(h, frame.height)))) }
    /// Around what was turned, or made larger, there is a box that stands straight.
    func turnedToo(_ all: [NSObject]) -> [NSObject] {
        guard let t = asTurned else { return all }
        let by = seen(CGRect.zero).origin
        func turn(_ o: NSObject) {
            guard let v = o as? Voiced else { return }
            v.more = v.more ?? AskedPart()
            let r = v.more!.frame ?? v.accessibilityFrame
            let at = r.offsetBy(dx: -by.x, dy: -by.y), corners = [CGPoint(x: at.minX, y: at.minY), CGPoint(x: at.maxX, y: at.minY), CGPoint(x: at.minX, y: at.maxY), CGPoint(x: at.maxX, y: at.maxY)].map { $0.after(t) }
            let left = corners.map(\.x).min()!, top = corners.map(\.y).min()!
            v.more!.frame = seen(CGRect(x: left, y: top, width: corners.map(\.x).max()! - left, height: corners.map(\.y).max()! - top))
            (v.more!.inside ?? v.accessibilityElements as? [NSObject] ?? []).forEach(turn)
        }
        all.forEach(turn)
        return all
    }
    func words(_ v: Any) -> String? {
        switch v {
        case let t as Text: t.words
        case let s as String: s
        case let l as Label<Text, Image>: l.title.words
        case let o as any OptionalProtocol_: o.some.flatMap { words($0) }
        default: nil
        }
    }
    /// The picture of a label, and its words with the room of both.
    func labelled(_ name: String?) -> [NSObject] {
        let all = own.spoken(), pictures = all.filter { $0.accessibilityTraits.contains(.image) }, others = all.filter { !$0.accessibilityTraits.contains(.image) }
        if others.isEmpty {
            if let one = pictures.first as? Voiced { one.isOfLabel = true; if let name { one.accessibilityLabel = name }; return pictures }
            return [voice { $0.accessibilityLabel = name; $0.accessibilityTraits.insert(.image) }]
        }
        guard !pictures.isEmpty else { return others }
        for case let v as Voiced in all { v.isOfLabel = true; v.isMore = v.accessibilityTraits.contains(.image) }
        // Who begins farther to the left comes first, or else higher up. What the words have went through a number of 32 bits, whose last digits decide where both begin at the same place.
        if others.count == 1, let v = others[0] as? Voiced {
            var r = pictures.reduce(v.accessibilityFrame) { r, p in r.union((p as? Voiced)?.more?.frame ?? p.accessibilityFrame) }
            r.origin = CGPoint(x: CGFloat(Float(r.minX)), y: CGFloat(Float(r.minY)))
            v.more = AskedPart(frame: r)
        }
        if others.count == 1, pictures.count == 1, env.layoutDirection == .leftToRight, let words = (others[0] as? Voiced)?.more?.frame, let p = pictures[0] as? Voiced {
            let r = p.more?.frame ?? p.accessibilityFrame
            if (words.minX, words.minY) < (r.minX, r.minY) { return others + pictures }
        }
        return pictures + others
    }
    /// Of a name with a picture only the words are its words where it is the name of something.
    private func onlyWords(_ v: Voiced) {
        func words(_ b: Box) -> Box? { b is TextBox ? b : b.inside.lazy.compactMap(words).first }
        if v.isOfLabel, v.accessibilityTraits.contains(.staticText), let t = v.box.flatMap(words) { v.more = v.more ?? AskedPart(); v.more!.frame = seen(t.frame) }
    }
    /// What the controls here are made of.
    func kinds() -> [NSObject] {
        let all = own.spoken(), frame = seen(frame)
        switch name {
        case "kind":
            let k = values[0] as! Kind, label = values.count > 1 ? words(values[1]) : nil
            for one in all {
                if let v = one as? Voiced { v.more = v.more ?? AskedPart(); v.more!.kind = k; if values.count > 2 { v.more!.frame = frame } else if k == .slider { v.more!.frame = seen(onPixels) } }
                if k == .staticText, let v = one as? Voiced { v.more!.inside = nil; v.accessibilityValue = nil; v.accessibilityTraits = .staticText }
                if let label, one.accessibilityLabel == nil { one.accessibilityLabel = label }
                // The parts are drawn from whole points to whole points, and said to be as wide as each other; the whole ends a point before they do.
                if k == .segmentedControl, let v = one as? Voiced, let parts = v.accessibilityElements as? [Voiced], !parts.isEmpty {
                    let w = frame.width / CGFloat(parts.count)
                    v.more!.frame = CGRect(x: frame.minX, y: seen(onPixels).minY, width: frame.width, height: frame.height)
                    for p in parts { let r = p.more?.frame ?? p.accessibilityFrame; p.more = p.more ?? AskedPart(); p.more!.frame = CGRect(x: frame.minX + ((r.midX - frame.minX) / w).rounded(.down) * w, y: r.minY, width: w, height: r.height) }
                }
            }
            return all
        case "one":
            // One element, with a smaller one for what moves in it.
            let k = values[0] as! Kind, value = values[2] as? String
            func told() -> String { all.compactMap(\.accessibilityLabel).filter { !$0.isEmpty }.joined(separator: String(system: ", ")) }
            // In a style of the app's nothing moves that is known of: all its words are in it.
            if values.count > 3, values[3] as? String == "styled" {
                let said = told()
                for case let v as Voiced in all { v.more = AskedPart(frame: .zero) }
                return [voice { $0.accessibilityLabel = said; $0.accessibilityValue = value; $0.more = AskedPart(k, all.count > 1 ? all : []) }]
            }
            let high: CGFloat = k == .progressIndicator ? 24 : 0
            let bar = all.first { ($0 as? Voiced)?.more?.symbol == "bar" }, r = bar?.accessibilityFrame ?? frame
            let inner = piece(k, value: value, at: k == .progressIndicator ? CGRect(x: r.minX, y: r.midY - high / 2, width: r.width, height: high) : r)
            let others = all.filter { $0 !== bar }
            for case let v as Voiced in others { v.more = AskedPart(frame: .zero) }
            return [voice { let all = others.compactMap(\.accessibilityLabel).filter { !$0.isEmpty }; $0.accessibilityLabel = all.isEmpty ? words(values[1]) : all.joined(separator: String(system: ", ")); $0.accessibilityValue = value; $0.more = AskedPart(values.count > 3 && values[3] as? Bool == true ? .progressIndicator : values.count > 3 && values[3] as? String == "timed" ? .other : k, [inner] + others) }]
        case "stepper":
            let buttons = Array(all.suffix(2)), rest = all.dropLast(2), label = words(values[0]) ?? rest.first?.accessibilityLabel, value = values[1] as? String
            for (i, b) in buttons.enumerated() { let n = b.accessibilityLabel ?? ""; b.accessibilityValue = value; (b as? Voiced)?.accessibilityIdentifier = i == 0 ? "Decrement" : "Increment"; b.accessibilityLabel = [label, n].compactMap { $0 }.joined(separator: ", ") }
            for case let v as Voiced in rest { v.more = v.more ?? AskedPart(); v.more!.isBeside = true; if !env.isEnabled { v.accessibilityTraits.insert(.notEnabled) } }
            return [voice { $0.accessibilityLabel = label; $0.accessibilityValue = value; let r = high(32); $0.more = AskedPart(.stepper, buttons, frame: rest.isEmpty ? r : r.inFloat) }] + rest
        case "segment":
            // Words are on whether the whole is or not; a picture is off with it, and what it shows is not.
            for case let v as Voiced in all {
                v.more = v.more ?? AskedPart()
                if v.more!.symbol == nil, let id = (own.pressed?.own.spoken().first as? Voiced)?.accessibilityIdentifier, !id.isEmpty { v.accessibilityIdentifier = id }
                if let n = v.more!.symbol { v.more!.inside = [piece(.image, SymbolWords.low(n), name: n, at: own.pressed.flatMap { $0.picture }.map { $0.seen($0.frame) })]; (v.more!.inside![0] as? Voiced)?.more?.isOn = true } else { v.more!.isOn = true }
            }
            return all
        case "along":
            for case let v as Voiced in all { v.more?.along = values[0] as? CGFloat }
            return all
        case "pick":
            // In a list the button is the whole line, and its name lies over it.
            guard let b = all.last as? Voiced, all.count > 1 else { return all }
            let r = b.more?.frame ?? b.accessibilityFrame
            b.more?.frame = CGRect(x: frame.minX, y: r.minY, width: frame.width, height: r.height)
            for case let v as Voiced in all.dropLast() {
                v.more = v.more ?? AskedPart(); v.more!.isBeside = true
                onlyWords(v)
            }
            return [b] + all.dropLast()
        case "choice":
            for case let v as Voiced in all {
                // A picture isn't told of, but by the name of its symbol.
                let inside = v.more?.inside?.isEmpty == false ? v.more!.inside! : own.pressed?.own.spoken() ?? [], isPicture = !inside.isEmpty && inside.allSatisfy { $0.accessibilityTraits.contains(.image) }
                v.accessibilityLabel = [words(values[0]), isPicture ? nil : v.accessibilityLabel].compactMap { $0 }.joined(separator: String(system: ", "))
                if isPicture, v.accessibilityIdentifier == nil { v.accessibilityIdentifier = inside[0].accessibilityIdentifier }
                v.more = AskedPart(.button, (v.more?.inside ?? []).isEmpty ? (own.pressed?.own.spoken() ?? []).filter { !$0.accessibilityTraits.contains(.image) } : v.more!.inside!.filter { !$0.accessibilityTraits.contains(.image) })
                // The button is one of UIKit's, which stands on whole px with what is in it.
                let to = v.accessibilityFrame, from = own.pressed.map { seen($0.frame) } ?? to, by = (x: to.minX - from.minX, y: to.minY - from.minY)
                for case let w as Voiced in v.more!.inside ?? [] { w.more = w.more ?? AskedPart(); w.more!.isOn = true; w.more!.frame = (w.more!.frame ?? w.accessibilityFrame).offsetBy(dx: by.x, dy: by.y) }
            }
            return all
        case "menu":
            for case let v as Voiced in all { 
                let inside = own.pressed?.own.spoken() ?? [], all = seen(frame)
                // Where it has a shape its words are as large as that.
                if node?.inList != true, inside.count == 1, let w = inside[0] as? Voiced, w.accessibilityTraits.contains(.staticText), w.accessibilityFrame.width < all.width - 4 { w.more = AskedPart(frame: all) }
                // A picture is the button itself.
                v.more = AskedPart(.button, inside.allSatisfy { $0.accessibilityTraits.contains(.image) } ? [] : [piece(.button, at: v.accessibilityFrame, in: inside)])
            }
            return all
        case "well":
            // The words come after what they are of.
            return [voice { $0.accessibilityLabel = words(values[0]); $0.accessibilityValue = UIColor(values[1] as! Color).accessibilityName; $0.more = AskedPart(.button) }] + all
        case "sign":
            let n = values[0] as! String, inRow = node?.inList == true && env.told["inHead"] == nil
            let k = ["chevron.forward", "collapsed", "expanded"].contains(n) ? frame.height / 14 : 1
            func part(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: frame.minX + x * k, y: frame.minY + y * k, width: w * k, height: h * k) }
            let at = switch n {
            case "chevron.forward": part(0.333, 1, 7, 12)
            case "collapsed" where inRow, "expanded" where inRow: CGRect(x: frame.minX - (env.isTurned ? 0 : 0.667), y: frame.minY, width: frame.width + 0.667, height: frame.height)
            case "collapsed": part(2, 1, 7, 12)
            case "expanded": part(-1.5, 4.667, 12, 7)
            default: frame
            }
            let picture = piece(.image, name: n, at: at)
            picture.isMore = true
            return [n == "chevron.forward" ? picture : n == "bar" ? { picture.more!.symbol = "bar"; return picture }() : inRow ? piece(.button, at: frame, in: [picture]) : picture]
        case "named":
            // The button is as large as its words.
            guard let b = all.first as? Voiced, let name = values[0] as? String else { return all }
            let font = UINavigationBar.words(large: false)[.font] as? UIFont ?? .systemFont(ofSize: 17, weight: .semibold), size = NSAttributedString(string: name, attributes: [.font: font]).size(), k = max(1, env.displayScale), y = ((self.frame.midY - size.height / 2) * k).rounded(.down) / k
            b.accessibilityLabel = name
            b.more = AskedPart(.button, [], frame: seen(CGRect(x: self.frame.minX, y: y, width: (size.width * k).rounded(.up) / k, height: 20.667)))
            return [b]
        case "token":
            let one = piece(.other, all.compactMap(\.accessibilityLabel).last ?? "", at: CGRect(x: frame.minX - 1.667, y: frame.midY - 10.167, width: frame.width + 3, height: 20.333))
            if values[0] as? Bool == true { one.accessibilityTraits.insert(.selected) }
            return [one]
        case "sought":
            // The field with its glass and what empties it.
            let field = all.first { $0 is UITextField } as? UITextField, glass = piece(.image, String(system: "Search", as: "image"), name: "magnifyingglass", at: CGRect(x: frame.minX + 12, y: frame.midY - 10, width: 20.667, height: 19.333))
            // The field has the finger.
            glass.more?.isCovered = true
            let isUp = frame.midY < (env.verticalSizeClass == .compact ? 110 : canvas?.view.window?.bounds.midY ?? 0)
            return [voice {
                $0.accessibilityLabel = words(values[0]) ?? String(system: "Search", as: "tab")
                // A token counts as its words and the sign that stands for it.
                let tokens = all.compactMap { ($0 as? Voiced)?.more?.kind == .other ? $0.accessibilityLabel : nil }.map { $0 + String(system: ", ") + "\u{FFFC}" }.joined()
                $0.accessibilityValue = tokens + (field?.text ?? "")
                // At the top it is the glass, at the bottom what is within it.
                var p = AskedPart(.searchField, [glass] + all.filter { $0 !== field }, frame: { let high: CGFloat = isUp ? 44 : 28; return CGRect(x: frame.minX, y: frame.midY - high / 2, width: frame.width, height: high) }())
                (p.placeholder, p.hasFocus) = ($0.accessibilityLabel, field?.isFirstResponder == true)
                for case let wipe as Voiced in all where wipe.accessibilityLabel == String(system: "Clear text") { wipe.more?.frame = seen(CGRect(x: frame.maxX - (isUp ? 34.333 : 33.333), y: frame.midY - 10.333, width: 20, height: 20)) }
                $0.more = p
            }]
        case "worth":
            for case let v as Voiced in all { onlyWords(v) }
            guard all.count == 2, all.allSatisfy({ $0.accessibilityTraits.contains(.staticText) }) else { return all }
            (all[0] as? Voiced)?.isMore = true
            return [voice { $0.accessibilityLabel = all.compactMap(\.accessibilityLabel).joined(separator: String(system: ", ")); $0.accessibilityTraits = .staticText }, all[0]]
        default: return all
        }
    }
}
extension Box {
    fileprivate var pressed: PressBox? { self as? PressBox ?? (self as? Around)?.own.pressed }
    fileprivate var picture: PictureBox? { self as? PictureBox ?? inside.lazy.compactMap(\.picture).first }
}
/// What is over or under the rows of a section.
final class HeadBox: Around {
    /// How far from the edges what is its own begins, and how far under what it follows
    let side: CGFloat, gap: CGFloat
    init(_ own: Box, side: CGFloat, gap: CGFloat = 0, _ n: Node) { (self.side, self.gap) = (side, gap); super.init(own, n) }
}
protocol OptionalProtocol_ { var some: Any? { get } }
extension Optional: OptionalProtocol_ { var some: Any? { self } }
