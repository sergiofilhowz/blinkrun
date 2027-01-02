import SwiftUI
import UIKit
import XCTest

/// System symbols and an app's own: the room they take is that of an iPhone 17, to the pixel.
@MainActor final class SymbolTests: XCTestCase {
    private func symbol(_ n: String, _ size: CGFloat = 17, _ w: UIImage.SymbolWeight = .regular, _ s: UIImage.SymbolScale = .medium) throws -> UIImage {
        try XCTUnwrap(UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: w, scale: s)), n)
    }
    /// Width, height, the line that letters stand on, what sticks out above and below a line of letters: in pixels, three to a point.
    private func px(_ i: UIImage) -> [Int] { [i.size.width, i.size.height, i.baselineOffsetFromBottom ?? -99, i.alignmentRectInsets.top, i.alignmentRectInsets.bottom].map { Int(($0 * 3).rounded()) } }
    private func picture(_ v: some View) throws -> Pixels { let r = ImageRenderer(content: v.font(.system(size: 60))); r.scale = 1; return try Pixels(XCTUnwrap(r.uiImage)) }

    func testASymbolTakesTheRoomThatItHasOnAPhone() throws {
        XCTAssertEqual(px(try symbol("star")), [66, 62, 10, 3, -2])
        XCTAssertEqual(px(try symbol("star", 17, .black, .large)), [89, 86, 22, 15, 10])
        XCTAssertEqual(px(try symbol("chevron.right", 17, .ultraLight)), [35, 46, 5, -8, -7])
        XCTAssertEqual(px(try symbol("checkmark.circle.fill", 34, .black, .large)), [161, 161, 44, 20, 19])
        XCTAssertEqual(px(try symbol("person.crop.circle.badge.plus")), [68, 63, 15, -1, 3])
        XCTAssertEqual(px(try symbol("circle", 11)), [39, 39, 8, 0, 0])
        XCTAssertEqual(try ["title", "headline", "caption2"].map { n in
            let s: UIFont.TextStyle = n == "title" ? .title1 : n == "headline" ? .headline : .caption2
            return px(try XCTUnwrap(UIImage(systemName: "star", withConfiguration: UIImage.SymbolConfiguration(textStyle: s))))[..<2].map { $0 }
        }, [[109, 102], [68, 63], [43, 41]])
    }

    func testANameThatIsntThereIsNoPicture() {
        for n in ["no.such.symbol", "", "Circle", "circle ", "gearshape.2.circle"] { XCTAssertNil(UIImage(systemName: n), n) }
        XCTAssertNil(UIImage(named: "star"))
        XCTAssertTrue(UIImage(systemName: "star") === UIImage(systemName: "star"))
        XCTAssertEqual(UIHostingController(rootView: Image(systemName: "no.such.symbol")).sizeThatFits(in: CGSize(width: 100, height: 100)), .zero)
        XCTAssertEqual(UIImage(systemName: "doc")?.size, UIImage(systemName: "document")?.size)
    }

    func testAVariantIsTheNearestNameThereIs() throws {
        func same(_ n: String, _ v: SymbolVariants, _ to: String) throws { XCTAssertEqual(try picture(Image(systemName: n).symbolVariant(v)).bytes, try picture(Image(systemName: to)).bytes, "\(n) is \(to)") }
        try same("bell", .slash.fill, "bell.slash.fill")
        try same("heart", .circle.fill, "heart.circle.fill")
        try same("heart", .square, "heart.square")
        try same("xmark", .fill, "xmark")
        try same("house.fill", .circle, "house.fill")
        try same("person.crop.circle", .slash, "person.crop.circle")
        XCTAssertNotEqual(try picture(Image(systemName: "bell").environment(\.symbolVariants, .fill)).bytes, try picture(Image(systemName: "bell")).bytes)
    }

    /// A tick in a full disc: the tick has the first colour and the disc, furthest back, the third one, or a quarter of the only one.
    func testEachLayerHasItsColour() throws {
        let red = Color(red: 1, green: 0, blue: 0), blue = Color(red: 0, green: 0, blue: 1), green = Color(red: 0, green: 1, blue: 0)
        func disc(_ v: some View) throws -> [UInt8] { let p = try picture(v); return p.at(CGFloat(p.width / 2), 14) }
        func sign(_ v: some View) throws -> [UInt8] { let p = try picture(v); return p.at(CGFloat(p.width / 2), CGFloat(p.height / 2)) }
        let plus = Image(systemName: "plus.circle.fill")
        XCTAssertEqual(try sign(plus.foregroundStyle(red)), [0, 0, 0, 0])
        XCTAssertEqual(try disc(plus.foregroundStyle(red)), [255, 0, 0, 255])
        XCTAssertEqual(try sign(plus.foregroundStyle(red, green, blue)), [255, 0, 0, 255])
        XCTAssertEqual(try disc(plus.foregroundStyle(red, green, blue)), [0, 0, 255, 255])
        let tiers = plus.symbolRenderingMode(.hierarchical).foregroundStyle(red)
        XCTAssertEqual(try sign(tiers), [255, 0, 0, 255])
        XCTAssertEqual(Double(try disc(tiers)[3]), 64, accuracy: 1)
        // A line around it is the second.
        let p = try picture(Image(systemName: "plus.circle").foregroundStyle(red, green, blue)), ink = Set((0..<p.height).map { p.at(CGFloat(p.width / 2), CGFloat($0)) }.filter { $0[3] == 255 })
        XCTAssertEqual(ink, [[255, 0, 0, 255], [0, 255, 0, 255]])
    }

    /// Which of three colours a symbol has follows what its parts are: a sign in something full is of the first and that of the third, whatever else it is
    /// made of; what stands behind is of the second.
    func testThePartsHaveTheirRank() throws {
        func ranks(_ n: String) throws -> String {
            let p = try picture(Image(systemName: n).foregroundStyle(Color(red: 1, green: 0, blue: 0), Color(red: 0, green: 1, blue: 0), Color(red: 0, green: 0, blue: 1)))
            let all = Set(stride(from: 0, to: p.bytes.count, by: 4).filter { p.bytes[$0 + 3] == 255 }.map { Array(p.bytes[$0..<$0 + 3]) })
            return zip("123", [[255, 0, 0], [0, 255, 0], [0, 0, 255]] as [[UInt8]]).filter { all.contains($0.1) }.map { String($0.0) }.joined()
        }
        for n in ["bolt.batteryblock.fill", "cross.case.fill", "stopwatch.fill", "building.2.crop.circle.fill"] { XCTAssertEqual(try ranks(n), "13", n) }
        for n in ["sensor", "mountain.2.fill", "square.filled.on.square", "phone.arrow.right", "umbrella.percent", "minus.plus.batteryblock"] { XCTAssertEqual(try ranks(n), "12", n) }
        for n in ["guitars", "lightbulb.led.fill", "beats.studiobuds"] { XCTAssertEqual(try ranks(n), "123", n) }
        XCTAssertEqual(try ranks("batteryblock"), "1")
    }

    /// The colours that they have by themselves: a badge's, white for its sign and for one in something full, and the given one for the rest.
    func testASymbolHasColoursOfItsOwn() throws {
        func colours(_ n: String) throws -> Set<[UInt8]> {
            let p = try picture(Image(systemName: n).symbolRenderingMode(.multicolor).foregroundStyle(Color(red: 1, green: 0, blue: 1)))
            let all = Dictionary(grouping: stride(from: 0, to: p.bytes.count, by: 4).filter { p.bytes[$0 + 3] == 255 }.map { Array(p.bytes[$0..<$0 + 3]) }) { $0 }
            // One off is the same: where a line of a colour ends on that colour it is rounded.
            let many = all.filter { $0.value.count > 20 }
            return Set(many.keys.filter { one in !many.contains { more in more.value.count > many[one]!.count && zip(more.key, one).allSatisfy { max($0, $1) - min($0, $1) <= 1 } } })
        }
        let given: [UInt8] = [255, 0, 255], white: [UInt8] = [255, 255, 255], red: [UInt8] = [255, 56, 60], green: [UInt8] = [52, 199, 89], yellow: [UInt8] = [255, 204, 0]
        XCTAssertEqual(try colours("folder.badge.plus"), [given, white, green])
        XCTAssertEqual(try colours("trash"), [red])
        XCTAssertEqual(try colours("mappin"), [red, white])
        XCTAssertEqual(try colours("exclamationmark.triangle.fill"), [white, yellow])
        XCTAssertEqual(try colours("bell.badge"), [given, red])
        XCTAssertEqual(try colours("gearshape"), [given])
        // What is black as words are is white where it is dark; what is black by itself stays so.
        func black(_ n: String, _ s: ColorScheme) throws -> Bool { let p = try picture(Image(systemName: n).symbolRenderingMode(.multicolor).environment(\.colorScheme, s)); return stride(from: 0, to: p.bytes.count, by: 4).filter { Array(p.bytes[$0..<$0 + 4]) == [0, 0, 0, 255] }.count > 20 }
        XCTAssertEqual(try ["clock", "bold", "ladybug.fill"].map { try black($0, .light) }, [true, true, true])
        XCTAssertEqual(try ["clock", "bold", "ladybug.fill"].map { try black($0, .dark) }, [false, false, true])
    }

    /// What a badge adds at a side is no part of what it is lined up by.
    func testABadgeSticksOutAtItsSide() throws {
        func sides(_ n: String) throws -> [Int] { let e = try symbol(n, 100).alignmentRectInsets; return [e.left, e.right].map { Int(($0 * 3).rounded()) } }
        XCTAssertEqual(try sides("folder.badge.plus"), [0, 44])
        XCTAssertEqual(try sides("person.crop.circle.badge.plus"), [49, 0])
        XCTAssertEqual(try sides("star"), [0, 0])
        // SwiftUI leaves it out of the room.
        func room(_ n: String) -> [Int] { let s = UIHostingController(rootView: Image(systemName: n).font(.system(size: 50))).sizeThatFits(in: CGSize(width: 500, height: 500)); return [s.width, s.height].map { Int(($0 * 3).rounded()) } }
        XCTAssertEqual(room("folder.badge.plus"), [204, 173])
        XCTAssertEqual(room("bell.badge"), [170, 188])
    }

    /// One with `.fill` is full, and what is drawn in it is cut out, in every size.
    func testAFullOneIsFull() throws {
        func ink(_ n: String, _ size: CGFloat) throws -> Double { let p = try Pixels(symbol(n, size).withTintColor(.black, renderingMode: .alwaysOriginal)); return Double(stride(from: 3, to: p.bytes.count, by: 4).reduce(0) { $0 + Int(p.bytes[$1]) }) / size / size }
        for n in ["tray", "flask", "crown", "ruler", "person.badge.key", "paperplane"] { XCTAssertGreaterThan(try ink(n + ".fill", 40), try 1.2 * ink(n, 40), n) }
        let all = try stride(from: 20.0, to: 60, by: 4).map { try ink("internaldrive.fill", $0) }
        XCTAssertLessThan(all.max()!, 1.04 * all.min()!)
        XCTAssertGreaterThan(try ink("externaldrive.fill.trianglebadge.exclamationmark", 40), try 1.2 * ink("externaldrive.trianglebadge.exclamationmark", 40), "a badge fills nothing but itself")
        for n in ["photo", "photo.artframe", "photo.on.rectangle"] { XCTAssertGreaterThan(try ink(n, 40), try 1.4 * ink("rectangle", 40), "the mountains of \(n) are full") }
    }

    /// What is cut out around a badge and a stroke belongs to the room, and nothing is painted there: in 300ths of the letters' size from the left, the top, the right and the bottom, as on a phone.
    func testWhatIsPaintedLeavesRoomForTheCut() throws {
        for (n, all) in [("square.and.pencil", [52, 50, 24, 26]), ("folder.badge.plus", [37, 46, 21, 27]), ("person.crop.circle.badge.plus", [20, 27, 26, 46]), ("pin.slash", [23, 27, 34, 27]), ("square.stack.3d.up.fill", [37, 58, 37, 26]), ("trash", [22, 27, 23, 26])] {
            let p = try Pixels(symbol(n, 100).withTintColor(.black, renderingMode: .alwaysOriginal))
            var x = [Int](), y = [Int]()
            for j in 0..<p.height { for i in 0..<p.width where p.bytes[(j * p.width + i) * 4 + 3] > 100 { x.append(i); y.append(j) } }
            for (a, b) in zip([x.min()!, y.min()!, p.width - 1 - x.max()!, p.height - 1 - y.max()!], all) { XCTAssertEqual(Double(a), Double(b), accuracy: 3, n) }
        }
    }

    func testAValueLightsAsManySteps() throws {
        func strong(_ v: Double) throws -> Int { let p = try picture(Image(systemName: "wifi", variableValue: v)); return stride(from: 3, to: p.bytes.count, by: 4).filter { p.bytes[$0] == 255 }.count }
        let all = try [0, 0.3, 0.6, 1].map(strong)
        XCTAssertEqual(all, all.sorted()); XCTAssertEqual(Set(all).count, 4); XCTAssertEqual(all[0], 0)
        XCTAssertEqual(try strong(0.67), try strong(0.5))
        // A ring has no steps: so much of it is drawn, for who asks for that. A star has neither.
        func ink(_ n: String, _ v: Double, _ mode: UIImage.SymbolVariableValueMode? = nil) throws -> Int {
            var c = UIImage.SymbolConfiguration(pointSize: 60)
            if let mode { c = c.applying(UIImage.SymbolConfiguration(variableValueMode: mode)) }
            let p = try Pixels(XCTUnwrap(UIImage(systemName: n, variableValue: v, configuration: c)).withTintColor(.black, renderingMode: .alwaysOriginal))
            return stride(from: 3, to: p.bytes.count, by: 4).reduce(0) { $0 + Int(p.bytes[$1]) }
        }
        let ring = try [0, 0.25, 0.5, 0.75, 1].map { try ink("star.circle", $0, .draw) }
        XCTAssertEqual(ring, ring.sorted()); XCTAssertEqual(Set(ring).count, 5); XCTAssertEqual(try ink("star", 0, .draw), try ink("star", 1, .draw))
        for n in ["star.circle", "thermometer.medium"] { XCTAssertEqual(try ink(n, 0), try ink(n, 1), n); XCTAssertEqual(try ink(n, 0, .color), try ink(n, 1), n) }
        // One with steps in a ring has both.
        XCTAssertLessThan(try ink("wifi.circle", 0), try ink("wifi.circle", 1))
        XCTAssertLessThan(try ink("wifi.circle", 0.5, .draw), try ink("wifi.circle", 1, .draw))
    }

    /// The picture of it at its size is stretched, lines and all, and its ink then begins at the corner. What is free below is the part of a px that it
    /// lacked, and what is free around a badge is stretched too.
    func testAStretchedSymbolFillsItsRoom() throws {
        func box(_ v: some View) throws -> CGRect {
            let r = ImageRenderer(content: v); r.scale = 3
            let p = try Pixels(XCTUnwrap(r.uiImage)), w = p.width
            return stride(from: 3, to: p.bytes.count, by: 4).filter { p.bytes[$0] > 127 }.reduce(CGRect.null) { $0.union(CGRect(x: CGFloat($1 / 4 % w) / 3, y: CGFloat($1 / 4 / w) / 3, width: 1.0 / 3, height: 1.0 / 3)) }
        }
        for (n, top, right, bottom) in [("circle.fill", 0.0, 0.0, 0.0), ("heart.fill", 0, 0.6, 0.3), ("minus", 0, 0, 5), ("folder.badge.plus", 3.3, 2.7, 0)] {
            let b = try box(Image(systemName: n).resizable().frame(width: 48, height: 48))
            XCTAssertEqual(b.minX, 0, accuracy: 0.7, n); XCTAssertEqual(b.minY, top, accuracy: 0.7, n); XCTAssertEqual(b.maxX, 48 - right, accuracy: 1.1, n); XCTAssertEqual(b.maxY, 48 - bottom, accuracy: 0.7, n)
        }
        let fit = try box(Image(systemName: "minus").resizable().scaledToFit().frame(width: 48, height: 48))
        XCTAssertEqual(fit.width, 48, accuracy: 1); XCTAssertEqual(fit.height, 5.3, accuracy: 0.7)
    }

    /// What is in a circle has the size that it has in there on a phone, in a full one too, and is cut out of that.
    func testASignInACircle() throws {
        func box(_ n: String) throws -> [Int] {
            let p = try Pixels(XCTUnwrap(UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(paletteColors: [.red, .blue]).applying(UIImage.SymbolConfiguration(pointSize: 60))))), w = p.width
            let b = stride(from: 0, to: p.bytes.count, by: 4).filter { p.bytes[$0] > 127 }.reduce(CGRect.null) { $0.union(CGRect(x: $1 / 4 % w, y: $1 / 4 / w, width: 1, height: 1)) }
            return [Int(b.width / p.scale), Int(b.height / p.scale)]
        }
        for (n, w, h) in [("a", 24, 27), ("heart", 31, 28), ("plus", 28, 28), ("checkmark", 24, 28), ("line.3.horizontal", 34, 24)] {
            let b = try box(n + ".circle.fill")
            XCTAssertEqual(Double(b[0]), Double(w), accuracy: 3, n); XCTAssertEqual(Double(b[1]), Double(h), accuracy: 4, n)
        }
    }

    func testWhatHasGoneIsNotSeen() throws {
        XCTAssertTrue(try picture(Image(systemName: "star.fill").symbolEffect(.disappear)).bytes.allSatisfy { $0 == 0 })
        XCTAssertEqual(try picture(Image(systemName: "star.fill").symbolEffect(.disappear, isActive: false)).bytes, try picture(Image(systemName: "star.fill")).bytes)
        XCTAssertEqual(try picture(Image(systemName: "star.fill").symbolEffect(.bounce, value: 1)).bytes, try picture(Image(systemName: "star.fill")).bytes)
        let v = UIImageView(image: try symbol("star.fill", 60)); v.frame.size = v.image!.size
        func ink() -> Int { Pixels(UIGraphicsImageRenderer(size: v.bounds.size).image { v.layer.render(in: $0.cgContext) }).bytes.reduce(0) { $0 + ($1 == 0 ? 0 : 1) } }
        let whole = ink()
        XCTAssertGreaterThan(whole, 0)
        v.addSymbolEffect(.disappear, animated: false); XCTAssertEqual(ink(), 0)
        v.addSymbolEffect(.appear, animated: false); XCTAssertEqual(ink(), whole)
    }

    /// UIKit says it in small letters where it is what a button does, and SwiftUI has the same words with capitals.
    func testWhatASymbolIsCalled() throws {
        let called = ["trash": "trash", "plus.circle.fill": "add", "xmark": "Close", "person.crop.circle.badge.checkmark": "Person cropped in a circle with a checkmark badge", "questionmark.bubble": "Question mark in a speech bubble", "play.tv": "Play button on a TV",
                      "circle.lefthalf.filled": "Circle with the left half filled", "10.arrow.trianglehead.clockwise": "Number ten with a clockwise triangle-headed arrow", "bolt.shield.fill": "Lightning bolt in a filled shield"]
        func inSwiftUI(_ n: String) -> String? {
            let s = UIHostingController(rootView: Image(systemName: n)), w = UIWindow.ofThePhone()
            w.rootViewController = s; w.isHidden = false; w.layoutIfNeeded()
            defer { w.isHidden = true }
            return (s.view.accessibilityElements?.first as? NSObject)?.accessibilityLabel
        }
        for (n, words) in called {
            XCTAssertEqual(UIImage(systemName: n)?.accessibilityLabel, words, n)
            XCTAssertEqual(inSwiftUI(n), words.localizedCapitalized, n)
        }
        XCTAssertEqual(inSwiftUI("square.grid.2x2.fill"), "Grid 2x2", "a letter after a number stays small")
    }

    /// Who asked for it is told when it is over, it looks as before then, and what was asked to go on goes on until it is taken away.
    func testASymbolMovesAndComesToRest() async throws {
        let w = UIWindow.ofThePhone(), v = UIImageView(image: try symbol("star.fill", 60))
        v.sizeToFit(); w.addSubview(v); w.isHidden = false
        defer { w.isHidden = true }
        func look() -> [UInt8] { Pixels(UIGraphicsImageRenderer(size: v.bounds.size).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }).bytes }
        let still = look()
        let told = await withCheckedContinuation { c in
            v.addSymbolEffect(.bounce) { c.resume(returning: $0.isFinished && $0.effect is BounceSymbolEffect && $0.sender as? UIImageView === v) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { XCTAssertNotEqual(look(), still) }
        }
        XCTAssertTrue(told)
        XCTAssertEqual(look(), still)
        v.addSymbolEffect(.scale.up, animated: false)
        XCTAssertNotEqual(look(), still)
        v.removeSymbolEffect(ofType: .scale, animated: false)
        XCTAssertEqual(look(), still)
        let circle = try symbol("circle.fill", 60)
        _ = await withCheckedContinuation { c in v.setSymbolImage(circle, contentTransition: .replace) { c.resume(returning: $0.isFinished) } }
        XCTAssertEqual(v.image, circle)
        XCTAssertNotEqual(look(), still)
    }

    /// A second one waits for the first. What goes on until it is taken away tells that it was cut short, and what had nothing to do says so.
    func testWhoAskedForAMoveIsTold() async throws {
        let w = UIWindow.ofThePhone(), v = UIImageView(image: try symbol("star.fill", 60)), start = CACurrentMediaTime()
        w.addSubview(v); w.isHidden = false
        defer { w.isHidden = true }
        var told: [String] = [], at: [String: Double] = [:]
        func tell(_ n: String) -> UISymbolEffectCompletion { { told.append("\(n) \($0.isFinished)"); at[n] = CACurrentMediaTime() - start } }
        v.addSymbolEffect(.appear, completion: tell("appear"))
        v.addSymbolEffect(.pulse, completion: tell("pulse"))
        v.addSymbolEffect(.bounce, options: .speed(4), completion: tell("first"))
        v.addSymbolEffect(.bounce, options: .speed(4), completion: tell("second"))
        try await Task.sleep(for: .milliseconds(450))
        v.removeSymbolEffect(ofType: .pulse, animated: false, completion: tell("no pulse"))
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(told, ["appear false", "first true", "second true", "pulse false", "no pulse false"])
        XCTAssertEqual(try XCTUnwrap(at["second"]) - XCTUnwrap(at["first"]), 0.175, accuracy: 0.06)
    }

    /// Another symbol, and one that comes, go their own way without an animation, but not where that is forbidden.
    func testASymbolNeedsNoAnimationToMove() async throws {
        final class Now: ObservableObject { @Published var on = false }
        struct Two: View {
            @ObservedObject var now: Now
            let calm: Bool
            var body: some View {
                HStack {
                    Image(systemName: now.on ? "circle.fill" : "square.fill").contentTransition(.symbolEffect(.replace))
                    if now.on { Image(systemName: "star.fill").transition(.symbolEffect(.appear)) }
                }.font(.system(size: 50)).frame(width: 200, height: 100).transaction { if calm { $0.disablesAnimations = true } }
            }
        }
        for calm in [false, true] {
            let now = Now(), c = UIHostingController(rootView: Two(now: now, calm: calm)), w = UIWindow.ofThePhone()
            w.rootViewController = c; w.isHidden = false; w.layoutIfNeeded()
            defer { w.isHidden = true }
            func look() -> [UInt8] { Pixels(UIGraphicsImageRenderer(size: w.bounds.size).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }).bytes }
            _ = look(); now.on = true
            try await Task.sleep(for: .milliseconds(120))
            let mid = look()
            try await Task.sleep(for: .milliseconds(600))
            XCTAssertEqual(mid == look(), calm)
        }
    }

    /// What is written isn't there before, and is all there in the end; halfway some of its lines are.
    func testASymbolIsWritten() async throws {
        let w = UIWindow.ofThePhone(), v = UIImageView(image: try symbol("square.and.arrow.up", 60))
        v.sizeToFit(); w.addSubview(v); w.isHidden = false
        defer { w.isHidden = true }
        func ink() -> Int { Pixels(UIGraphicsImageRenderer(size: v.bounds.size).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }).bytes.reduce(0) { $0 + Int($1) } }
        let whole = ink()
        v.addSymbolEffect(.drawOff, animated: false); XCTAssertEqual(ink(), 0)
        v.addSymbolEffect(.drawOn)
        try await Task.sleep(for: .milliseconds(150))
        let some = ink()
        XCTAssertGreaterThan(some, whole / 20); XCTAssertLessThan(some, whole * 3 / 4)
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(ink(), whole)
    }

    func testAPictureIsLinedUpByItsLineOfLetters() throws {
        let i = try XCTUnwrap(UIImage(systemName: "person.crop.circle.badge.plus", withConfiguration: UIImage.SymbolConfiguration(pointSize: 30))), v = UIImageView(image: i), e = i.alignmentRectInsets
        XCTAssertEqual(v.frame.size, i.size); XCTAssertEqual(v.alignmentRectInsets, e); XCTAssertEqual(e.left, 5, accuracy: 0.4)
        XCTAssertEqual(v.intrinsicContentSize.width, i.size.width - e.left - e.right, accuracy: 0.01)
        let s = UIStackView(arrangedSubviews: [v, UIImageView(image: UIImage(systemName: "star"))]); (s.axis, s.alignment) = (.vertical, .leading)
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 200)); s.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(s)
        NSLayoutConstraint.activate([s.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 20), s.topAnchor.constraint(equalTo: box.topAnchor, constant: 20)])
        box.layoutIfNeeded(); s.layoutIfNeeded()
        XCTAssertEqual(v.convert(v.bounds, to: box).minX, 20 - e.left, accuracy: 0.01)
    }
    func testPicturesOfTheSameSymbolAreEqual() throws {
        typealias C = UIImage.SymbolConfiguration
        func star(_ c: C? = nil) -> UIImage { UIImage(systemName: "star", withConfiguration: c)! }
        XCTAssertEqual(star(), star(.unspecified)); XCTAssertEqual(star(C(pointSize: 20)), star(C(pointSize: 20)))
        XCTAssertNotEqual(star(), star(C(pointSize: 17))); XCTAssertNotEqual(star(), star(C(weight: .regular))); XCTAssertNotEqual(star(), star().withRenderingMode(.alwaysTemplate))
        // A font says how bold it is, also when that is the usual.
        XCTAssertEqual(star(C(pointSize: 17, weight: .bold).applying(C(font: .systemFont(ofSize: 17)))).size, star().size)
        XCTAssertEqual(star().accessibilityLabel, "favorite"); XCTAssertEqual(star().accessibilityIdentifier, "star")
        let c = try XCTUnwrap(UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }.cgImage)
        XCTAssertEqual(UIImage(cgImage: c), UIImage(cgImage: c)); XCTAssertNotEqual(UIImage(cgImage: c), UIImage(cgImage: c, scale: 2, orientation: .up))
    }

    // MARK: An app's own

    /// Who asks for a configuration with another language or other traits gets another one; what was said before stays said.
    func testAConfigurationWithAnotherLanguageIsACopy() {
        let c = UIImage.SymbolConfiguration(pointSize: 30, weight: .bold), ar = c.withLocale(Locale(identifier: "ar")), dark = ar.withTraitCollection(UITraitCollection(userInterfaceStyle: .dark))
        XCTAssertNil(c.locale)
        XCTAssertNil(ar.traitCollection)
        XCTAssertEqual([dark.pointSize, CGFloat(dark.weight.rawValue)], [30, CGFloat(UIImage.SymbolWeight.bold.rawValue)])
        let both = dark.applying(UIImage.SymbolConfiguration(scale: .large))
        XCTAssertEqual([both.locale?.identifier, both.traitCollection.map { "\($0.userInterfaceStyle.rawValue)" }], ["ar", "2"])
        XCTAssertEqual(c.applying(UIImage.Configuration(locale: Locale(identifier: "he"))).locale?.identifier, "he")
    }

    private func own(_ w: UIImage.SymbolWeight = .regular, _ s: UIImage.SymbolScale = .medium, _ size: CGFloat = 17) throws -> UIImage { try XCTUnwrap(UIImage(named: "frame", in: Bundle(for: Self.self), with: UIImage.SymbolConfiguration(pointSize: size, weight: w, scale: s))) }
    /// Three drawings are there, the thinnest, the usual and the boldest small one: all others are between them, or beyond.
    func testAnOwnSymbolHasAllWeightsAndScales() throws {
        XCTAssertTrue(try own().isSymbolImage)
        XCTAssertEqual(px(try own()), [62, 70, 17, 4, 5])
        XCTAssertEqual(px(try own(.ultraLight, .small)), [46, 53, 8, -4, -4])
        XCTAssertEqual(px(try own(.semibold, .large)), [80, 92, 28, 15, 16])
        XCTAssertEqual(px(try own(.medium, .medium, 100)), [361, 416, 103, 27, 31])
    }
    /// A file of the template's second version has the margins of one drawing, which all others take over.
    func testAnOlderFileHasItsMarginsOnce() throws {
        func width(_ w: UIImage.SymbolWeight) throws -> CGFloat { try XCTUnwrap(UIImage(named: "plate", in: Bundle(for: Self.self), with: UIImage.SymbolConfiguration(pointSize: 100, weight: w, scale: .medium))).size.width }
        XCTAssertEqual(try width(.regular), 89, accuracy: 0.5)
        XCTAssertEqual(try width(.ultraLight), 80, accuracy: 0.5)
        XCTAssertEqual(try width(.black), 104, accuracy: 0.5)
    }
    func testAnOwnSymbolHasItsOwnColours() throws {
        let i = Image("frame", bundle: Bundle(for: Self.self)), one = try picture(i.foregroundStyle(.green)), its = try picture(i.symbolRenderingMode(.multicolor))
        func colours(_ p: Pixels) -> Set<[UInt8]> { Set(stride(from: 0, to: p.bytes.count, by: 4).filter { p.bytes[$0 + 3] == 255 }.map { Array(p.bytes[$0..<$0 + 3]) }) }
        XCTAssertEqual(colours(one).count, 1)
        XCTAssertEqual(colours(its), [[255, 56, 60], [0, 136, 255]])
    }
    /// Its px are black and only as many as it covers; who wants its colours has them from a file or a drawing of it.
    func testThePixelsOfASymbol() throws {
        let c = UIImage.SymbolConfiguration(pointSize: 60), i = try XCTUnwrap(UIImage(systemName: "checkmark.circle.fill", withConfiguration: c.applying(UIImage.SymbolConfiguration(hierarchicalColor: .red))))
        let bare = try XCTUnwrap(i.cgImage), file = try XCTUnwrap(i.pngData().flatMap { UIImage(data: $0)?.cgImage })
        XCTAssertEqual([bare.width, bare.height, file.width, file.height], [180, 180, 212, 212])
        func seen(_ c: CGImage) -> [UInt8] {
            var px = [UInt8](repeating: 0, count: 4)
            px.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(c, in: CGRect(x: -c.width / 2, y: -c.height / 5, width: c.width, height: c.height)) }
            return px
        }
        XCTAssertEqual(seen(bare), [0, 0, 0, 255])
        XCTAssertGreaterThan(seen(file)[0], 20)
    }
}
