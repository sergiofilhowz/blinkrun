import SwiftUI
import UIKit
import XCTest
@testable import App

/// The letters at the side of a list, bars of the app's own, and what an app says of things that go elsewhere.
@MainActor final class LetterTests: XCTestCase {
    private func shown<V: View>(_ v: V) -> UIHostingController<V> {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), c = UIHostingController(rootView: v)
        w.rootViewController = c
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        RunLoop.main.run(until: Date() + 0.3)
        return c
    }
    private func all<T: UIView>(_ v: UIView, _ t: T.Type) -> [T] { (v as? T).map { [$0] } ?? [] + v.subviews.flatMap { all($0, t) } }

    func testABarTakesRoomFromWhatScrolls() {
        var insets = EdgeInsets()
        func list(_ gap: CGFloat?) -> some View {
            ScrollView { Color.red.frame(height: 3000) }
                .safeAreaBar(edge: .top, spacing: gap) { Color.clear.frame(height: 40) }
                .safeAreaBar(edge: .bottom, spacing: 0) { Color.clear.frame(height: 30) }
                .scrollEdgeEffectStyle(.hard, for: .top).scrollEdgeEffectHidden(true, for: .bottom)
                .onScrollGeometryChange(for: EdgeInsets.self) { $0.contentInsets } action: { _, n in insets = n }
        }
        _ = shown(list(0))
        let bare = insets
        _ = shown(list(10))
        XCTAssertEqual(insets.top - bare.top, 10, accuracy: 0.01)
        XCTAssertEqual(insets.bottom, bare.bottom, accuracy: 0.01)
        XCTAssertGreaterThanOrEqual(bare.top, 40)
        XCTAssertGreaterThanOrEqual(bare.bottom, 30)
    }
    func testAListWithLettersIsAList() {
        let names = (0..<26).map { String(UnicodeScalar(UInt8(65 + $0))) }
        let c = shown(List { ForEach(names, id: \.self) { s in Section(s) { Text("\(s) 1"); Text("\(s) 2") }.sectionIndexLabel(s) } })
        XCTAssertGreaterThan(all(c.view, UIScrollView.self).first?.contentSize.height ?? 0, 2000)
        _ = shown(List { Section("A") { Text("1") }.sectionIndexLabel(Text("A")) }.listSectionIndexVisibility(.hidden))
    }
    func testWhatIsSharedHasATitle() {
        let url = URL(string: "https://example.com")!
        _ = shown(VStack {
            ShareLink(item: url)
            ShareLink("Send it", item: url, message: Text("Look"), preview: SharePreview("A page", image: Image(systemName: "star")))
            ShareLink(Text("All"), items: [url, url])
            ShareLink(items: ["a", "b"]) { SharePreview($0) }
            ShareLink(item: url, preview: SharePreview("A page")) { Image(systemName: "star") }
        })
    }
    func testThingsThatCanBeCarriedStandWhereTheyAre() {
        struct One: Identifiable { let id: Int }
        enum Area { case left, right }
        var moved: [Int] = []
        let v = HStack {
            VStack { ForEach([One(id: 1), One(id: 2)]) { Text("\($0.id)").frame(height: 20) }.reorderable(collectionID: Area.left) }
            VStack { ForEach([One(id: 3)]) { Text("\($0.id)").frame(height: 20) }.reorderable(collectionID: Area.right) }
        }.reorderContainer(for: One.self, in: Area.self, isEnabled: true) { d in
            moved = d.sources
            if case .before(let id) = d.destination.position, d.destination.collectionID == .left { moved.append(id) }
        }
        XCTAssertEqual(UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: 300, height: 300)).height, 48, accuracy: 0.01)
        XCTAssertEqual(moved, [])
    }
    func testPagesHaveTheirDots() {
        _ = shown(TabView { Text("A"); Text("B") }.tabViewStyle(.page).indexViewStyle(.page(backgroundDisplayMode: .never)))
    }

    /// Lines of an editor are 22 points high, each of them: letters stand 66 px under those before.
    func testParagraphsOfAnEditorStandEvenly() throws {
        let w = UIWindow.ofThePhone()
        defer { w.isHidden = true }
        w.rootViewController = UIHostingController(rootView: TextEditor(text: .constant("H\nH\nH"))); w.isHidden = false; w.layoutIfNeeded()
        let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 3))).image { _ in _ = w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        let dark = (190..<420).filter { y in (15..<45).contains { p.at((CGFloat($0) + 0.5) / 3, (CGFloat(y) + 0.5) / 3)[0] < 100 } }, tops = dark.filter { !dark.contains($0 - 1) }
        XCTAssertEqual(zip(tops, tops.dropFirst()).map { $1 - $0 }, [66, 66])
    }
    /// A page's ground ends where the pages do, and doesn't go on under the clock as that of what scrolls.
    func testPagesEndAtTheSafeArea() throws {
        let w = UIWindow.ofThePhone()
        defer { w.isHidden = true }
        w.rootViewController = UIHostingController(rootView: TabView { Color.red; Color.blue }.tabViewStyle(.page)); w.isHidden = false; w.layoutIfNeeded()
        let i = UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in _ = w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }
        let p = Pixels(i)
        XCTAssertEqual(p.at(200, 30), [255, 255, 255, 255])
        XCTAssertEqual(p.at(200, 860), [255, 255, 255, 255])
        XCTAssertNotEqual(p.at(200, 200), [255, 255, 255, 255])
    }

    private func wide(_ s: String, _ f: UIFont = .systemFont(ofSize: 17)) -> CGFloat {
        CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f])), nil, nil, nil))
    }
    /// As a simulator says, letter by letter.
    func testLettersOfOtherScriptsAreAsWideAsTheirFontsSay() {
        let large = UIFont.systemFont(ofSize: 34), bold = UIFont.boldSystemFont(ofSize: 17)
        for (letter, usual, two, heavy) in [("Ա", 12.103, 24.056, 12.344), ("ก", 10.299, 20.599, 10.326), ("क", 13.974, 26.928, 14.345), ("ა", 8.317, 16.353, 8.767), ("ខ", 10.202, 20.403, 10.202), ("ứ", 9.953, 18.976, 10.428), ("。", 16.851, 32.211, 16.851)] {
            XCTAssertEqual(wide(letter), usual, accuracy: 0.02, letter)
            XCTAssertEqual(wide(letter, large), two, accuracy: 0.02, letter)
            XCTAssertEqual(wide(letter, bold), heavy, accuracy: 0.02, letter)
        }
        XCTAssertEqual(wide("ế"), wide("e"), accuracy: 0.001)
        // Two Hebrew letters stand nearer than they are wide.
        XCTAssertEqual(wide("דב") - wide("ד") - wide("ב"), -1.328, accuracy: 0.01)
    }
    /// Fonts for code, those of an app and those with feet have other scripts' letters from fonts of their own, and letters with accents are as wide as without.
    func testLettersOfOtherScriptsAreAsWideInOtherFonts() {
        let code = UIFont.monospacedSystemFont(ofSize: 17, weight: .regular), helvetica = UIFont(name: "Helvetica", size: 17)!, georgia = UIFont(name: "Georgia", size: 17)!
        for (letter, font, width) in [("Ա", code, 12.103), ("ב", code, 10.202), ("ا", code, 10.202), ("ก", code, 10.299), ("Ꭰ", code, 12.335), ("Ա", helvetica, 14.127), ("א", helvetica, 9.571), ("ệ", helvetica, 9.455), ("Ạ", helvetica, 11.339), ("ऄ", helvetica, 12.325), ("Ա", georgia, 14.127), ("ế", georgia, 8.218), ("🄰", UIFont.systemFont(ofSize: 17), 14.983), ("ǅ", UIFont.systemFont(ofSize: 17), 20.652)] as [(String, UIFont, CGFloat)] {
            XCTAssertEqual(wide(letter, font), width, accuracy: 0.02, letter + " " + font.fontName)
        }
    }
    /// Arabic digits stand as near to each other as their font says, and not where all are to be as wide.
    func testArabicDigitsStandInPairs() {
        let small = UIFont.systemFont(ofSize: 11), heavy = UIFont.systemFont(ofSize: 17, weight: .semibold)
        for (number, usual, little, bold) in [("١٬٢٣٤٬٥٦٧", 68.432, 44.279, 72.038), ("٢٠٠", 18.195, 11.773, 19.653), ("٢٥٪\u{61C}", 27.816, 17.999, 29.138), ("۱۲۳۴۵۶۷۸۹۰", 82.161, 53.163, 86.062)] {
            XCTAssertEqual(wide(number), usual, accuracy: 0.03, number)
            XCTAssertEqual(wide(number, small), little, accuracy: 0.03, number)
            XCTAssertEqual(wide(number, heavy), bold, accuracy: 0.05, number)
        }
        XCTAssertEqual(wide("٢٠٠", .monospacedDigitSystemFont(ofSize: 17, weight: .regular)), 30.156, accuracy: 0.01)
    }
    /// Of the two parts of a vowel of Thai and Lao one stands over the consonant.
    func testAVowelOfTwoPartsIsAsWideAsTheOneBeside() {
        XCTAssertEqual(wide("น้ำ"), 19.13, accuracy: 0.05)
        XCTAssertEqual(wide("กำ"), wide("กา"), accuracy: 0.01)
        XCTAssertEqual(wide("ກຳ"), wide("ກາ"), accuracy: 0.01)
    }
    /// In a word two Arabic letters come nearer to each other, or don't, by the forms they have there.
    func testWordsOfArabicAreAsWideInEverySize() {
        for (word, all) in [("الكلمات", [(12, 37.055, 39.177), (17, 52.494, 55.501), (28, 83.686, 89.068)]), ("مرحبا", [(12, 25.975, 27.622), (17, 36.797, 39.131), (28, 58.748, 62.895)]), ("كل الكلمات العربية", [(12, 87.709, 92.541), (17, 123.391, 130.237), (28, 195.275, 208.449)])] as [(String, [(CGFloat, CGFloat, CGFloat)])] {
            for (size, usual, bold) in all {
                XCTAssertEqual(wide(word, .systemFont(ofSize: size)), usual, accuracy: size * 0.0012, "\(word) \(size)")
                XCTAssertEqual(wide(word, .systemFont(ofSize: size, weight: .semibold)), bold, accuracy: size * 0.01, "\(word) \(size) semibold")
            }
        }
        XCTAssertEqual(wide("\u{200D}ب"), wide("ب"), accuracy: 0.01, "a joiner with nothing to join")
    }
    /// Small letters of India stand farther apart, others don't; some fonts have three weights and some all of them.
    func testLettersOfOtherScriptsGoBySizeAndWeight() {
        for (letter, small, usual, large) in [("क", 10.08, 13.974, 17.864), ("అ", 10.788, 14.977, 19.162), ("க", 7.92, 11.22, 14.52), ("ก", 7.27, 10.3, 13.329)] as [(String, CGFloat, CGFloat, CGFloat)] {
            for (size, w) in [(12, small), (17, usual), (22, large)] as [(CGFloat, CGFloat)] { XCTAssertEqual(wide(letter, .systemFont(ofSize: size)), w, accuracy: 0.02, "\(letter) \(size)") }
        }
        let weights: [UIFont.Weight] = [.medium, .bold, .black]
        for (letter, all) in [("க", [11.466, 11.892, 12.563]), ("ก", [10.326, 10.326, 10.326]), ("あ", [16.126, 16.126, 16.688]), ("ｱ", [8.137, 8.137, 8.418])] as [(String, [CGFloat])] {
            for (weight, w) in zip(weights, all) { XCTAssertEqual(wide(letter, .systemFont(ofSize: 17, weight: weight)), w, accuracy: 0.02, "\(letter) \(weight.rawValue)") }
        }
        XCTAssertEqual(wide("ก", .systemFont(ofSize: 17, weight: .light)), 10.2, accuracy: 0.02)
    }
    /// Whatever fonts the machine has, and small ones are higher in small sizes.
    func testLettersWithSerifsHaveThem() {
        func ink(_ s: String, _ f: UIFont) -> [Int] {
            let size = CGSize(width: f.pointSize * 2, height: f.pointSize * 2), format = UIGraphicsImageRendererFormat()
            (format.scale, format.opaque) = (4, true)
            let p = Pixels(UIGraphicsImageRenderer(size: size, format: format).image { c in
                UIColor.white.setFill()
                c.fill(CGRect(origin: .zero, size: size))
                (s as NSString).draw(at: CGPoint(x: f.pointSize / 2, y: 0), withAttributes: [.font: f])
            })
            let rows = (0..<p.height).map { y in (0..<p.width).reduce(0) { n, x in n + (p.bytes[(y * p.width + x) * 4] < 128 ? 1 : 0) } }
            return Array(rows.drop { $0 == 0 }.prefix { $0 > 0 })
        }
        func design(_ size: CGFloat, _ traits: UIFontDescriptor.SymbolicTraits = []) -> UIFont { UIFont(descriptor: UIFont.systemFont(ofSize: size).fontDescriptor.withDesign(.serif)!.withSymbolicTraits(traits)!, size: size) }
        for f in [design(48), design(48, .traitBold), UIFont(name: "Georgia", size: 48)!, UIFont(name: "TimesNewRomanPSMT", size: 48)!, UIFont(name: "TimesNewRomanPS-BoldMT", size: 48)!, UIFont(name: "Palatino-Roman", size: 48)!] {
            let i = ink("I", f)
            XCTAssertGreaterThan(i[2], i[i.count / 2] * 3 / 2, f.fontName)
            XCTAssertEqual(CGFloat(i.count) / 4, f.capHeight, accuracy: 0.6, f.fontName)
        }
        let plain = ink("I", .systemFont(ofSize: 48))
        XCTAssertEqual(plain[2], plain[plain.count / 2])
        // What is drawn: a large font says that its small letters are lower than they are.
        for (f, x) in [(design(11), 5.38), (design(17), 8.29), (design(48), 23.06), (UIFont(name: "TimesNewRomanPSMT", size: 48)!, 21.47)] {
            XCTAssertEqual(CGFloat(ink("x", f).count) / 4, x, accuracy: 0.4, "\(f.fontName) \(f.pointSize)")
        }
    }
    /// The rounded font and the one with serifs have signs and Cyrillic letters of their own.
    func testSignsAndLettersOfTheOtherDesigns() {
        func font(_ design: UIFontDescriptor.SystemDesign, _ size: CGFloat, _ weight: UIFont.Weight = .regular) -> UIFont { UIFont(descriptor: UIFont.systemFont(ofSize: size, weight: weight).fontDescriptor.withDesign(design)!, size: size) }
        for (design, letter, usual, bold, large) in [(.rounded, "—", 17.374, 17.374, 34.382), (.rounded, "“", 8.06, 9.189, 15.755), (.rounded, "…", 12.941, 14.194, 25.517), (.rounded, "€", 13.215, 13.36, 26.064), (.serif, "П", 13.564, 14.232, 26.327), (.serif, "ж", 13.99, 15.546, 27.096)] as [(UIFontDescriptor.SystemDesign, String, CGFloat, CGFloat, CGFloat)] {
            XCTAssertEqual(wide(letter, font(design, 17)), usual, accuracy: 0.02, letter)
            XCTAssertEqual(wide(letter, font(design, 17, .bold)), bold, accuracy: 0.02, letter + " bold")
            XCTAssertEqual(wide(letter, font(design, 34)), large, accuracy: 0.03, letter + " large")
        }
    }
    /// A digit and a sign are pictures where they are told to be, a letter never is.
    func testOnlySomeLettersCanBePictures() {
        for s in ["1", "#", "©"] { XCTAssertEqual(wide(s + "\u{FE0F}", .systemFont(ofSize: 20)), 25, accuracy: 0.01, s) }
        for s in ["x", "א", "ab"] { XCTAssertEqual(wide(s + "\u{FE0F}"), wide(s), accuracy: 0.01, s) }
        // And what is a picture by itself a letter, if there is one.
        let fonts = [UIFont.systemFont(ofSize: 17), .systemFont(ofSize: 17).serifs, .monospacedSystemFont(ofSize: 17, weight: .regular), UIFont(name: "Helvetica", size: 17)!]
        for (s, all) in [("\u{2708}", [(16.302, 16.302), (22, 10.235), (10.235, 10.235), (22, 10.235)]), ("\u{231A}", [(23, 9.828), (23, 9.828), (23, 9.828), (22, 9.828)]), ("\u{203C}", [(23, 9.452), (9.737, 9.737), (10.235, 10.235), (9.446, 9.446)]), ("\u{2194}", [(15.863, 15.863), (17, 17), (10.509, 10.509), (22, 15.572)]), ("\u{1F321}", [(23, 23), (22, 23), (22, 23), (22, 22)])] as [(String, [(CGFloat, CGFloat)])] {
            for (f, (bare, letter)) in zip(fonts, all) {
                XCTAssertEqual(wide(s, f), bare, accuracy: 0.01, "\(s) \(f.fontName)")
                XCTAssertEqual(wide(s + "\u{FE0E}", f), letter, accuracy: 0.01, "\(s) as a letter \(f.fontName)")
            }
        }
        for c in ["\u{115F}", "\u{1160}", "\u{3164}", "\u{FFF9}"] { XCTAssertEqual(wide("a\(c)b"), wide("ab"), accuracy: 0.01) }
    }
    /// A colon between digits stands as high as they do, and as far from them as an iPhone has it; one that isn't between them stands on the line.
    func testAColonBetweenDigitsIsRaised() {
        func wide(_ s: String, _ f: UIFont) -> CGFloat { CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f])), nil, nil, nil)) * 2048 / f.pointSize }
        func nearer(_ s: String, _ f: UIFont) -> CGFloat { wide(s, f) - s.reduce(0) { $0 + wide(String($1), f) } }
        let small = UIFont.systemFont(ofSize: 17), large = UIFont.systemFont(ofSize: 34), bold = UIFont.systemFont(ofSize: 17, weight: .bold), even = UIFont.monospacedDigitSystemFont(ofSize: 17, weight: .regular)
        for (s, f, by) in [("1:1", small, 0), ("7:7", small, -40), ("2:5", small, 33), ("7:", small, -60), ("7:7", large, -70), ("0:0", bold, -30), ("7:7", even, 0)] as [(String, UIFont, CGFloat)] { XCTAssertEqual(nearer(s, f), by, accuracy: 0.5, s) }
        /// Where the ink of the middle letter is, in parts of the size.
        func ink(_ s: String, _ f: UIFont) -> CGRect {
            let r = CTLineGetGlyphRuns(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f]))) as! [CTRun]
            var g = [CGGlyph](repeating: 0, count: 3); CTRunGetGlyphs(r[0], CFRange(location: 0, length: 3), &g)
            return CTFontGetBoundingRectsForGlyphs(f, .horizontal, [g[1]], nil, 1)
        }
        for f in [small, large, bold] {
            XCTAssertEqual(ink("1:1", f).midY, f.capHeight / 2, accuracy: 0.02 * f.pointSize)
            XCTAssertEqual(ink("A:A", f).minY, ink("1:1", f).minY)
            for s in ["1:a", "1: ", "a:1"] { XCTAssertEqual(ink(s, f).minY, 0, accuracy: 0.02 * f.pointSize, s) }
        }
    }
    /// Two letters come nearer to each other whatever else is said of one of them, but not where its font is another, where it says that it is moved by nothing, or where only one may be
    /// written as one with others. Letters that are made wider are, and what brings them together isn't.
    /// The lightest letters, the heaviest and those that lean are as near to each other as an iPhone has them, in 2048ths of their size.
    func testPairsOfEveryWeight() throws {
        func near(_ s: String, _ size: CGFloat, _ w: UIFont.Weight, leans: Bool = false) throws -> CGFloat {
            let d = UIFont.systemFont(ofSize: size, weight: w).fontDescriptor, f = UIFont(descriptor: leans ? try XCTUnwrap(d.withSymbolicTraits(d.symbolicTraits.union(.traitItalic))) : d, size: size)
            func wide(_ s: String) -> CGFloat { CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f])), nil, nil, nil)) }
            return (wide(s) - s.reduce(0) { $0 + wide(String($1)) }) * 2048 / size
        }
        for (s, size, w, leans, by) in [("AV", 17, .ultraLight, false, -139.25), ("AV", 34, .black, false, -200), ("To", 17, .light, false, -209.45), ("AV", 17, .regular, true, -130), ("AV", 34, .regular, true, -230), ("To", 17, .black, true, -140), ("AV", 34, .ultraLight, true, -276.5), (". ", 34, .ultraLight, false, -192.5), (". ", 34, .regular, true, 0)] as [(String, CGFloat, UIFont.Weight, Bool, CGFloat)] {
            XCTAssertEqual(try near(s, size, w, leans: leans), by, accuracy: 1, "\(s) \(size) \(w.rawValue) \(leans)")
        }
    }
    func testPairsGoOnWhereLooksChange() {
        let f = UIFont.systemFont(ofSize: 17)
        func wide(_ a: [NSAttributedString.Key: Any]) -> CGFloat {
            let s = NSMutableAttributedString(string: "AVAVA", attributes: [.font: f]); s.addAttributes(a, range: NSRange(location: 1, length: 1))
            return s.size().width
        }
        for a in [[:], [.foregroundColor: UIColor.red], [.link: "x"], [.underlineStyle: 1], [.baselineOffset: 0], [.tracking: 0]] as [[NSAttributedString.Key: Any]] { XCTAssertEqual(wide(a), 50.8008, accuracy: 0.001) }
        for (a, w) in [([.kern: 0], 52.959), ([.kern: 1], 51.8008), ([.tracking: 1], 53.959), ([.ligature: 0], 52.959), ([.font: UIFont.systemFont(ofSize: 17.5)], 53.2747), ([.expansion: 0.1], 51.9601)] as [([NSAttributedString.Key: Any], CGFloat)] { XCTAssertEqual(wide(a), w, accuracy: 0.001, "\(a)") }
    }
    /// Digits of one width have their own, bold ones less than a plain 0, and stand by no pairs.
    func testDigitsOfOneWidthAreInNoPairs() {
        for (size, w, zero, pair) in [(17, UIFont.Weight.regular, 1238.0, 1794.0), (17, .bold, 1323, 1983), (34, .regular, 1261, 1724), (34, .bold, 1348, 1864), (17, .black, 1408, 2172)] as [(CGFloat, UIFont.Weight, CGFloat, CGFloat)] {
            let f = UIFont.monospacedDigitSystemFont(ofSize: size, weight: w)
            for d in ["0", "1", "7"] {
                XCTAssertEqual(wide(d, f), zero * size / 2048, accuracy: 0.01, d)
                XCTAssertEqual(wide(d + ".", f), pair * size / 2048, accuracy: 0.01, d)
                XCTAssertEqual(wide("." + d, f), pair * size / 2048, accuracy: 0.01, d)
            }
            XCTAssertEqual(wide("1071", f), 4 * zero * size / 2048, accuracy: 0.01)
        }
    }
    /// A 1 that has the room of any other digit is drawn as narrow as ever.
    func testAnEvenOneIsNoWiderThanAnother() {
        func ink(_ s: String, _ f: UIFont) -> (from: Int, to: Int) {
            let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
            let p = Pixels(UIGraphicsImageRenderer(size: CGSize(width: 150, height: 150), format: format).image { c in UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 150, height: 150)); (s as NSString).draw(at: CGPoint(x: 10, y: 10), withAttributes: [.font: f]) })
            let all = (0..<150).filter { x in (0..<150).contains { p.at(Double(x) + 0.5, Double($0) + 0.5)[0] < 128 } }
            return (all.first ?? 0, all.last ?? 0)
        }
        for w in [UIFont.Weight.regular, .bold] {
            let even = UIFont.monospacedDigitSystemFont(ofSize: 100, weight: w), own = UIFont.systemFont(ofSize: 100, weight: w), one = ink("1", even), other = ink("1", own)
            XCTAssertEqual(wide("1", even), wide("0", even), accuracy: 0.01)
            XCTAssertEqual(Double(one.to - one.from), Double(other.to - other.from), accuracy: 3)
            // With room on both sides of it
            XCTAssertGreaterThan(one.from, other.from + 2)
            XCTAssertLessThan(Double(one.to), 10 + wide("1", even) - 8)
        }
    }
    /// Consonants that a sign makes one, vowels that stand around their letter and words of Arabic are as wide as a simulator says, not as their letters are together.
    func testLettersThatAreJoinedAreAsWideAsWhatTheyBecome() {
        let large = UIFont.systemFont(ofSize: 34), bold = UIFont.boldSystemFont(ofSize: 17)
        for (word, usual, heavy, two) in [("स्त्र", 16.048, 16.382, 31.076), ("र्क", 13.974, 14.345, 26.928), ("ક્", 10.574, 10.558, 20.128), ("ന്ന", 18.020, 17.977, 36.040), ("ൻ്റ", 14.977, 15.063, 29.954), ("ශ්\u{200D}රී", 11.704, 11.854, 23.408),
                                          ("ស្ត្រ", 23.292, 23.292, 46.584), ("င်္ဂ", 11.356, 11.713, 22.712), ("ကျွန်", 33.167, 34.017, 66.334), ("لله", 16.353, 17.226, 31.887), ("في", 17.208, 18.403, 34.571), ("لا", 9.131, 9.598, 18.395)] {
            XCTAssertEqual(wide(word), usual, accuracy: 0.1, word)
            XCTAssertEqual(wide(word, bold), heavy, accuracy: 0.35, word)
            XCTAssertEqual(wide(word, large), two, accuracy: 0.2, word)
        }
    }
    /// What a text is typeset in says how high its lines are, and where its letters stand in them.
    func testLinesMakeRoomForTheLettersOfALanguage() {
        func high(_ s: String, _ l: String) -> CGFloat { UIHostingController(rootView: Text(s).font(.body).typesettingLanguage(.init(identifier: l)).fixedSize()).sizeThatFits(in: CGSize(width: 1000, height: 1000)).height }
        for (l, one, two) in [("en", 20.333, 42.333), ("ar", 22.333, 46.333), ("hi", 24.333, 50.333), ("ur", 27.333, 56.333), ("si", 22.667, 47)] {
            XCTAssertEqual(high("Agx", l), one, accuracy: 0.01, l)
            XCTAssertEqual(high("Agx\nAgx", l), two, accuracy: 0.01, l)
        }
    }
    /// Lines of large letters are as far from each other as the style says for that size, and a last line stands on a whole pixel.
    func testLinesOfLargeLettersAreAsFarApartAsTheirStyleSays() {
        final class Held { var last: CGFloat = 0 }
        let held = Held()
        func high(_ s: String, _ f: Font, _ size: DynamicTypeSize) -> CGFloat {
            let v = Text(s).font(f).alignmentGuide(VerticalAlignment.top) { held.last = $0[.lastTextBaseline]; return 0 }
            return UIHostingController(rootView: HStack(alignment: .top) { v }.dynamicTypeSize(size).fixedSize()).sizeThatFits(in: CGSize(width: 1000, height: 1000)).height
        }
        XCTAssertEqual(high("Agx\nAgx", .body, .accessibility2) - high("Agx", .body, .accessibility2), 40, accuracy: 0.34)
        _ = high("Agx\nAgx", .system(size: 11), .large)
        XCTAssertEqual(held.last, 23.667, accuracy: 0.01)
        _ = high("Agx\nAgx", .system(size: 17), .large)
        XCTAssertEqual(held.last, 36.667, accuracy: 0.01)
        XCTAssertEqual(UIFont.preferredFont(forTextStyle: .extraLargeTitle).leading, -0.961, accuracy: 0.001)
    }
    /// Letters are as wide as Apple's between whole sizes too, where what comes to each of them for the size is a whole number of 2048ths.
    func testSizesBetweenWholePoints() {
        func wide(_ f: UIFont) -> CGFloat { NSAttributedString(string: "Small enough to fit", attributes: [.font: f]).size().width }
        func design(_ d: UIFontDescriptor.SystemDesign, _ s: CGFloat) -> UIFont { UIFont(descriptor: UIFont.systemFont(ofSize: s).fontDescriptor.withDesign(d)!, size: s) }
        for (size, wide17) in [(6.75, 64.214), (13.25, 115.601), (17.5, 146.229), (20.75, 168.582), (21.75, 175.384), (28.25, 225.586), (36.25, 287.115)] as [(CGFloat, CGFloat)] { XCTAssertEqual(wide(.systemFont(ofSize: size)), wide17, accuracy: 0.002, "\(size)") }
        for (size, wide17) in [(10, 91.978), (12, 108.258), (15.5, 137.060), (21.5, 184.799), (34, 285.084)] as [(CGFloat, CGFloat)] { XCTAssertEqual(wide(design(.serif, size)), wide17, accuracy: 0.02, "\(size)") }
    }
    /// A blank comes nearer to a point or a comma in large letters, and not in small ones or behind another sign.
    func testABlankAfterAPoint() {
        func near(_ s: String, _ f: UIFont) -> CGFloat {
            func wide(_ s: String) -> CGFloat { CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f])), nil, nil, nil) }
            return ((wide(s) - s.reduce(0) { $0 + wide(String($1)) }) * 2048 / f.pointSize).rounded()
        }
        for s in [". ", ", "] { XCTAssertEqual([UIFont.systemFont(ofSize: 17), .systemFont(ofSize: 24), .systemFont(ofSize: 34), .systemFont(ofSize: 34, weight: .bold), UIFont.systemFont(ofSize: 34).serifs].map { near(s, $0) }, [0, -82, -100, -120, 0]) }
        XCTAssertEqual(near("; ", .systemFont(ofSize: 34)), 0)
    }
    /// A feature of a font by the numbers that Apple's tables have for it
    func testFeaturesByTheirNumbers() {
        func wide(_ s: String, _ kind: Int?, _ which: Int = 0) -> CGFloat {
            let d = UIFont.systemFont(ofSize: 17).fontDescriptor, f = UIFont(descriptor: kind.map { k in d.addingAttributes([.featureSettings: [[UIFontDescriptor.FeatureKey.type: k, .selector: which]]]) } ?? d, size: 17)
            return NSAttributedString(string: s, attributes: [.font: f]).size().width
        }
        XCTAssertLessThan(wide("1111", nil), wide("0000", nil) - 4)
        XCTAssertEqual(wide("1111", kNumberSpacingType, kMonospacedNumbersSelector), wide("0000", kNumberSpacingType, kMonospacedNumbersSelector), accuracy: 0.001)
        XCTAssertEqual(wide("1111", kNumberSpacingType, kProportionalNumbersSelector), wide("1111", nil), accuracy: 0.001)
        XCTAssertEqual([kStylisticAltSixOnSelector, kStylisticAltTwentyOffSelector, kUpperCaseSmallCapsSelector, kContextualAlternatesOffSelector], [12, 41, 1, 1])
    }
    /// The foot of a letter is where the line is, and pens go to whole pixels for large letters and to halves for small ones, unless the context says otherwise.
    func testPensStandOnPixels() {
        /// How dark the row is that the stem of an `l` goes through, pixel by pixel, and the column in its middle from there on down.
        func stem(_ size: CGFloat, _ at: CGPoint, _ change: (CGContext) -> Void = { _ in }) -> (left: CGFloat, foot: CGFloat) {
            let g = CGContext(data: nil, width: 60, height: 60, bitsPerComponent: 8, bytesPerRow: 240, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            change(g)
            g.textPosition = at
            CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: "l", attributes: [.font: UIFont.systemFont(ofSize: size)])), g)
            let p = Pixels(UIImage(cgImage: g.makeImage()!)), y: CGFloat = 60 - at.y.rounded(.down) - 6
            let first = (0..<60).first { p.at(CGFloat($0), y)[3] > 0 }!, below = (Int(y)..<60).last { p.at(CGFloat(first + 2), CGFloat($0))[3] > 0 }!
            return (CGFloat(first + 1) - CGFloat(p.at(CGFloat(first), y)[3]) / 255, 60 - CGFloat(below) - CGFloat(p.at(CGFloat(first + 2), CGFloat(below))[3]) / 255)
        }
        let still = stem(40, CGPoint(x: 10, y: 20))
        XCTAssertEqual(still.foot, 20, accuracy: 0.01)
        XCTAssertEqual(stem(40, CGPoint(x: 10.9, y: 20.9)).left, still.left, accuracy: 0.01)
        XCTAssertEqual(stem(40, CGPoint(x: 10.9, y: 20.9)).foot, 20, accuracy: 0.01)
        let small = stem(28, CGPoint(x: 10, y: 20))
        XCTAssertEqual(stem(28, CGPoint(x: 10.6, y: 20)).left, small.left + 0.5, accuracy: 0.01)
        XCTAssertEqual(stem(28, CGPoint(x: 10.6, y: 20)) { $0.setShouldSubpixelPositionFonts(false) }.left, small.left, accuracy: 0.01)
        let exact = stem(40, CGPoint(x: 10.3, y: 20.4)) { $0.setShouldSubpixelQuantizeFonts(false) }
        XCTAssertEqual(exact.left, still.left + 0.3, accuracy: 0.02)
        XCTAssertEqual(exact.foot, 20.4, accuracy: 0.02)
    }
    /// Letters that are drawn to clip let what comes after them through, and nothing beside them.
    func testLettersClip() {
        let p = Pixels(UIGraphicsImageRenderer(size: CGSize(width: 60, height: 60)).image { c in
            let g = c.cgContext
            (g.textMatrix, g.textPosition) = (CGAffineTransform(scaleX: 1, y: -1), CGPoint(x: 10, y: 50))
            g.setTextDrawingMode(.clip)
            CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: "l", attributes: [.font: UIFont.systemFont(ofSize: 40, weight: .black)])), g)
            g.setFillColor(UIColor.red.cgColor)
            g.fill(CGRect(x: 0, y: 0, width: 60, height: 60))
        })
        XCTAssertEqual(p.at(16, 40), [255, 0, 0, 255])
        XCTAssertEqual(p.at(40, 40)[3], 0)
        XCTAssertEqual(p.at(16, 55)[3], 0)
    }
}
private extension UIFont { var serifs: UIFont { UIFont(descriptor: fontDescriptor.withDesign(.serif)!, size: 0) } }

// Packages add to these by the names that their type parameters have.
private extension AnimatablePair where First == CGFloat, Second == CGFloat { var sum: CGFloat { first + second } }
private extension List where SelectionValue == Never { var chooses: Bool { false } }
private extension Picker where SelectionValue == Int, Label == Text { var what: String { "numbers" } }
private extension TabView where SelectionValue == Int { var what: String { "tabs" } }
private extension ProgressView where CurrentValueLabel == EmptyView { var what: String { "bar" } }
private extension Slider where ValueLabel == EmptyView { var what: String { "slider" } }
private extension ContentUnavailableView where Description == EmptyView, Actions == EmptyView { var what: String { "nothing" } }
private extension SequenceGesture where First == LongPressGesture, Second == DragGesture { var what: String { "after" } }
private extension UIViewRepresentableContext { typealias It = Representable }
final class TypeNameTests: XCTestCase {
    @MainActor func testTypeParametersHaveTheirNames() {
        XCTAssertEqual(AnimatablePair<CGFloat, CGFloat>(1, 2).sum, 3)
        XCTAssertFalse(List { Text("a") }.chooses)
        XCTAssertEqual(Picker("a", selection: .constant(1)) { Text("b").tag(1) }.what, "numbers")
        XCTAssertEqual(TabView(selection: .constant(1)) { Text("b").tag(1) }.what, "tabs")
        XCTAssertEqual(ProgressView(value: 0.5).what, "bar")
        XCTAssertEqual(Slider(value: .constant(0.5)) { Text("a") }.what, "slider")
        XCTAssertEqual(ContentUnavailableView { Text("a") }.what, "nothing")
        XCTAssertEqual(LongPressGesture().sequenced(before: DragGesture()).what, "after")
    }
}
