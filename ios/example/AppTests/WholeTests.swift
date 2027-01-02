import SwiftUI
@_spi(Modules) import UIKit
import XCTest

/// What whole screens of Apple's showed that no test of one thing alone did: how things lie, blur and colour when they are in one another.
@MainActor final class WholeTests: XCTestCase {
    private var window: UIWindow!
    override func tearDown() async throws { window?.isHidden = true }

    private func drawn(_ v: some View, dark: Bool = false) throws -> Pixels {
        let r = ImageRenderer(content: v.environment(\.colorScheme, dark ? .dark : .light))
        r.scale = 2
        return Pixels(try XCTUnwrap(r.uiImage))
    }
    private func rgb(_ p: Pixels, _ x: CGFloat, _ y: CGFloat) -> [Int] { p.at(x, y).prefix(3).map(Int.init) }
    private func same(_ a: [Int], _ b: [Int], _ by: Int = 3, _ what: String = "", line: UInt = #line) { XCTAssertTrue(zip(a, b).allSatisfy { abs($0 - $1) <= by }, "\(what) is \(a) and not \(b)", line: line) }
    private func size(_ v: some View, _ w: CGFloat = 300) -> [CGFloat] { let s = UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: w, height: 600)); return [s.width, s.height].map { ($0 * 100).rounded() / 100 } }

    /// The largest of a pile says how large the others may be, also beyond the room that the pile was given.
    func testAPileOffersAllItsOwnSize() throws {
        var told = CGSize.zero
        let p = try drawn(ZStack {
            Color.red.overlay(GeometryReader { g in let _ = told = g.size; Color.clear })
            Color.blue.frame(width: 90, height: 10)
        }.frame(width: 40, height: 30).frame(width: 100, height: 40).background(.white))
        XCTAssertEqual(told, CGSize(width: 90, height: 30))
        same(rgb(p, 10, 8), [255, 56, 60])
    }
    /// A blur around several things makes each of them soft by itself; only what was made one thing first is softened as one.
    func testABlurTakesEachByItself() throws {
        let two = HStack(spacing: 0) { Color.red.frame(width: 30, height: 30); Color.red.frame(width: 30, height: 30) }
        func seam(_ v: some View) throws -> Int { rgb(try drawn(v.frame(width: 100, height: 60).background(.white)), 50, 30)[2] }
        // Two edges that are half gone let a quarter of the ground through.
        XCTAssertEqual(try seam(two.blur(radius: 4)), 60 + 195 / 4, accuracy: 4)
        XCTAssertEqual(try seam(two.compositingGroup().blur(radius: 4)), 60, accuracy: 2)
        XCTAssertEqual(try seam(two.clipShape(.rect).blur(radius: 4)), 60, accuracy: 2)
    }
    /// An opaque blur leaves no edge: a shape is the rectangle around it, in steps of its colour where next to nothing was left of it.
    func testAnOpaqueBlurFillsTheRoom() throws {
        let p = try drawn(VStack(spacing: 10) { Circle().fill(.blue).frame(width: 40, height: 40); Text("Words") }.blur(radius: 4, opaque: true).frame(width: 100, height: 100).background(.white))
        same(rgb(p, 31, 17), [0, 136, 255], 16, "a corner of the circle's room")
        same(rgb(p, 28, 17), [255, 255, 255], 3, "beside it")
        XCTAssertLessThan(rgb(p, 50, 67)[1], 60)
    }
    /// Colours that change around one another are one change: what was brighter than white in between comes back.
    func testChangesOfColourAreOne() throws {
        let c = Color(red: 0.8, green: 0.4, blue: 0.2)
        func seen(_ v: some View) throws -> [Int] { rgb(try drawn(v.frame(width: 20, height: 20)), 10, 10) }
        same(try seen(c.brightness(0.6).brightness(-0.6)), [204, 102, 51])
        same(try seen(c.colorInvert().brightness(0.5).brightness(-0.5).colorInvert()), [204, 102, 51])
        same(try seen(c.brightness(0.6).compositingGroup().brightness(-0.6)), [102, 102, 51], 3, "what is one thing in between")
    }
    /// What a field asks for has one line, looks of its own, and comes from the first words of the label where nobody said it.
    func testWhatAFieldAsksFor() throws {
        let long = Text("Words that go on for much longer than there is room for them in this field")
        XCTAssertEqual(size(TextField("", text: .constant(""), prompt: long))[1], 22)
        XCTAssertEqual(size(TextField("", text: .constant(""), prompt: long, axis: .vertical))[1], size(TextField("", text: .constant(""), prompt: Text("x"), axis: .vertical))[1])
        XCTAssertEqual(size(SecureField("", text: .constant(""), prompt: Text("x")))[1], 21)
        XCTAssertEqual(size(TextField("", text: .constant(""), prompt: Text("x").font(.system(size: 30))))[1], 36)
        XCTAssertEqual(size(TextField("", text: .constant(""), prompt: long, axis: .vertical).fixedSize())[0], 0)
        let p = try drawn(TextField(text: .constant("")) { Image(systemName: "star"); Text("WWWWWW").foregroundStyle(.red) }.frame(width: 100, height: 30).background(.white))
        var red = 0
        for y in 0..<60 { for x in 0..<200 { let c = p.at(CGFloat(x) / 2, CGFloat(y) / 2); if c[0] > 200, c[1] < 120 { red += 1 } } }
        XCTAssertGreaterThan(red, 50)
    }
    /// A line across a grid that is wider than the columns makes all of these wider alike.
    func testWhatIsAcrossAGridWidensAllColumns() {
        var at: [CGFloat] = [0, 0]
        let w = UIHostingController(rootView: Grid(horizontalSpacing: 10, verticalSpacing: 0) {
            Color.red.frame(height: 1)
            GridRow { Color.red.frame(width: 40, height: 10).onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).midX } action: { at[0] = $0 }; Color.blue.frame(width: 60, height: 10).onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).midX } action: { at[1] = $0 } }
        }.frame(width: 210))
        window = .ofThePhone()
        window.rootViewController = w
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        // 100 points more than both want: 90 and 110 wide.
        XCTAssertEqual(at[1] - at[0], 45 + 10 + 55, accuracy: 0.01)
    }
    /// What fits keeps its distance to words above and below it as if it were there alone.
    func testWhatFitsKeepsItsDistances() {
        XCTAssertEqual(size(VStack { Text("One"); ViewThatFits { Text("Two") }; Text("Three") }), size(VStack { Text("One"); Text("Two"); Text("Three") }))
    }
    /// What is higher than its row goes on over the rows before it, and under the ground of those that follow; a card shows nothing beyond its own edges.
    func testWhatIsHigherThanItsRow() {
        func reds(_ v: some View) -> [CGFloat] {
            window?.isHidden = true
            window = .ofThePhone()
            window.rootViewController = UIHostingController(rootView: v)
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            let p = Pixels(window.screen.picture())
            return stride(from: 62, to: 400, by: 1).filter { p.at(200, $0)[1] < 100 && p.at(200, $0)[0] > 200 }
        }
        func rows(_ high: CGFloat) -> some View { List { Text("One").frame(maxWidth: .infinity, alignment: .leading); Text("Two").frame(maxWidth: .infinity, alignment: .leading).overlay { Color.red.frame(width: 20, height: high) }; Text("Three").frame(maxWidth: .infinity, alignment: .leading) }.listRowSeparator(.hidden) }
        let plain = reds(rows(100).listStyle(.plain)), own = reds(rows(20).listStyle(.plain))
        XCTAssertEqual(CGFloat(own.count), 20, accuracy: 2)
        // 50 up from the middle, and down as far as the row goes
        XCTAssertEqual((own.first ?? 0) - (plain.first ?? 0), 40, accuracy: 2)
        XCTAssertEqual((plain.last ?? 0) - (own.last ?? 0), 12, accuracy: 6)
        XCTAssertEqual(CGFloat(reds(rows(100)).count), 52, accuracy: 8)
    }
    /// As high as a row whatever is written in it, and on a ground of its own where the rows have none.
    func testAnEditorInARow() {
        func high(_ v: some View) -> CGFloat {
            var h: CGFloat = 0
            window?.isHidden = true
            window = .ofThePhone()
            window.rootViewController = UIHostingController(rootView: v.onPreferenceChange(High.self) { h = $0 })
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            return h
        }
        let editor = TextEditor(text: .constant("One\nTwo\nThree\nFour\nFive")).background(GeometryReader { g in Color.clear.preference(key: High.self, value: g.size.height) })
        XCTAssertEqual(high(Form { editor }), 44, accuracy: 0.5)
        XCTAssertEqual(high(List { editor }.listStyle(.plain)), 44, accuracy: 0.5)
    }
    private struct High: PreferenceKey { static var defaultValue: CGFloat { 0 }; static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) } }
    /// Words are a box in their colour as far as their ink goes, and what has a hole is black in there.
    func testAnOpaqueBlurOfWordsAndRings() throws {
        let p = try drawn(Text("WWWW").foregroundStyle(.red).blur(radius: 1, opaque: true).frame(width: 100, height: 40).background(.white))
        for x in [44, 47, 50, 53, 56] as [CGFloat] { same(rgb(p, x, 20), [255, 56, 60], 16, "among the letters at \(x)") }
        let ring = try drawn(Circle().stroke(.red, lineWidth: 6).frame(width: 60, height: 60).blur(radius: 1, opaque: true).frame(width: 100, height: 100).background(.white))
        same(rgb(ring, 50, 50), [0, 0, 0], 2, "in the ring")
        same(rgb(ring, 20, 50), [255, 56, 60], 3, "on it")
    }
    /// They go through what only holds things, and stop where something is cut off or softened.
    func testColoursThatChangeThroughOthers() throws {
        let c = Color(red: 0.8, green: 0.4, blue: 0.2)
        func seen(_ v: some View) throws -> [Int] { rgb(try drawn(v.frame(width: 20, height: 20)), 10, 10) }
        same(try seen(ZStack { HStack { c.brightness(0.6) }.padding(1).offset(x: 1) }.brightness(-0.6)), [204, 102, 51])
        same(try seen(c.brightness(0.6).clipShape(.circle).brightness(-0.6)), [102, 102, 51])
    }
    /// Each colour of hidden words has a bar of its own.
    func testBarsOfHiddenWords() throws {
        let p = try drawn(Text("\(Text("MMMM").foregroundStyle(.red))\(Text("MMMM").foregroundStyle(.blue))").redacted(reason: .placeholder).frame(width: 140, height: 30).background(.white))
        let a = rgb(p, 50, 15), b = rgb(p, 100, 15)
        XCTAssertGreaterThan(a[0], a[2], "\(a)"); XCTAssertGreaterThan(b[2], b[0], "\(b)")
    }
    /// What can't be undone is red also on glass that is loud.
    func testLoudGlassThatDestroys() throws {
        window = .ofThePhone()
        window.rootViewController = UIHostingController(rootView: Button("Delete", role: .destructive) {}.buttonStyle(.glassProminent).controlSize(.extraLarge))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let p = Pixels(window.screen.picture()), c = rgb(p, 201, 62 + 389 + 15)
        XCTAssertTrue(c[0] > 220 && c[1] < 100, "\(c)")
    }
    /// Digits become small with the capitals, and only with these.
    func testDigitsAmongSmallCapitals() {
        let plain = size(Text("2027"))[0]
        XCTAssertLessThan(size(Text("2027").font(.body.uppercaseSmallCaps()))[0], plain)
        XCTAssertLessThan(size(Text("2027").font(.body.smallCaps()))[0], plain)
        XCTAssertEqual(size(Text("2027").font(.body.lowercaseSmallCaps()))[0], plain)
    }
    /// A button's words are in the accent's colour until somebody says `primary`.
    func testAPrimaryButtonIsBlack() throws {
        func blue(_ v: some View) throws -> Int { let p = try drawn(v.frame(width: 60, height: 30).background(.white)); var n = 0; for y in 0..<60 { for x in 0..<120 { let c = p.at(CGFloat(x) / 2, CGFloat(y) / 2); if c[2] > 200, c[0] < 60 { n += 1 } } }; return n }
        XCTAssertGreaterThan(try blue(Button("Words") {}), 20)
        XCTAssertEqual(try blue(Button("Words") {}.foregroundStyle(.primary)), 0)
    }
    /// A picture from the net is a pale plate until it is there.
    func testThePlateOfAPictureToCome() throws {
        same(rgb(try drawn(AsyncImage(url: nil).frame(width: 40, height: 40).background(.white)), 20, 20), [214, 214, 214], 1)
    }

    // What UIKit does with what is its own

    private func drawn(_ size: CGSize = CGSize(width: 40, height: 40), _ f: (UIGraphicsImageRendererContext) -> Void) -> Pixels {
        let t = UIGraphicsImageRendererFormat()
        t.scale = 2
        return Pixels(UIGraphicsImageRenderer(size: size, format: t).image { UIColor.white.setFill(); $0.fill(CGRect(origin: .zero, size: size)); f($0) })
    }
    private func picture(_ c: UIColor, _ size: CGFloat = 10) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { c.setFill(); $0.fill(CGRect(x: 0, y: 0, width: size / 2, height: size)) } }

    /// A template is a shape for the colour that one fills with.
    func testATemplateInAContext() {
        let p = drawn { _ in UIColor.red.setFill(); picture(.blue).withRenderingMode(.alwaysTemplate).draw(at: .zero); picture(.blue).draw(at: CGPoint(x: 20, y: 0)) }
        same(rgb(p, 2, 5), [255, 0, 0])
        same(rgb(p, 7, 5), [255, 255, 255])
        same(rgb(p, 22, 5), [0, 0, 255])
    }
    /// Its tiles begin where the context does and not where the room does.
    func testAPatternBeginsWithTheContext() {
        let p = drawn { _ in picture(.blue).drawAsPattern(in: CGRect(x: 3, y: 3, width: 20, height: 20)) }
        for (x, c) in [(1, [255, 255, 255]), (4, [0, 0, 255]), (7, [255, 255, 255]), (12, [0, 0, 255]), (17, [255, 255, 255]), (22, [0, 0, 255]), (24, [255, 255, 255])] as [(CGFloat, [Int])] { same(rgb(p, x, 10), c, 3, "at \(x)") }
    }
    func testAFrameHasTheColourForLines() {
        let p = drawn { _ in UIColor.red.setStroke(); UIColor.blue.setFill(); UIRectFrame(CGRect(x: 5, y: 5, width: 20, height: 20)) }
        same(rgb(p, 5.5, 15), [255, 0, 0])
        same(rgb(p, 15, 15), [255, 255, 255])
    }
    /// The system's button shows a symbol large, whatever size was asked for, unless its scale was said.
    func testASymbolInTheSystemsButton() {
        func wide(_ t: UIButton.ButtonType, _ c: UIImage.SymbolConfiguration?) -> CGFloat { let b = UIButton(type: t); b.setImage(UIImage(systemName: "star.fill", withConfiguration: c), for: .normal); return b.intrinsicContentSize.width }
        XCTAssertGreaterThan(wide(.system, .init(pointSize: 20)), wide(.custom, .init(pointSize: 20)) * 1.15)
        XCTAssertEqual(wide(.system, .init(pointSize: 20, weight: .regular, scale: .small)), wide(.custom, .init(pointSize: 20, weight: .regular, scale: .small)))
    }
    /// What stands at a field's side is as large as it would like to be.
    func testTheSideOfAFieldIsAsLargeAsItWishes() {
        let f = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 40)), l = UILabel(frame: CGRect(x: 0, y: 0, width: 5, height: 5))
        l.text = "Words"
        (f.leftView, f.leftViewMode) = (l, .always)
        XCTAssertEqual(f.leftViewRect(forBounds: f.bounds).size, l.intrinsicContentSize)
        let v = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 14))
        (f.rightView, f.rightViewMode) = (v, .always)
        XCTAssertEqual(f.rightViewRect(forBounds: f.bounds), CGRect(x: 188, y: 13, width: 12, height: 14))
    }
    /// A stack by the lines of its words has room for all of them.
    func testAStackByLinesHoldsAll() {
        func label(_ s: CGFloat) -> UILabel { let l = UILabel(); l.text = "Words"; l.font = .systemFont(ofSize: s); return l }
        for a in [UIStackView.Alignment.firstBaseline, .lastBaseline] {
            let small = label(12), large = label(40), s = UIStackView(arrangedSubviews: [small, large])
            s.alignment = a
            s.frame.size = s.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            s.layoutIfNeeded()
            XCTAssertEqual(s.frame.height, large.intrinsicContentSize.height, accuracy: 0.34)
            XCTAssertEqual(small.frame.minY + small.font.ascender, large.frame.minY + large.font.ascender, accuracy: 1)
            XCTAssertGreaterThan(small.frame.minY, 20)
        }
    }
    /// Vibrancy of which nobody said what for is that of secondary words.
    func testVibrancyWithoutAWord() {
        func seen(_ e: UIVibrancyEffect) -> [Int] {
            let back = UIView(frame: CGRect(x: 0, y: 0, width: 60, height: 60)), b = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial)), v = UIVisualEffectView(effect: e), plate = UIView(frame: back.bounds)
            back.backgroundColor = .orange
            for x in [b, v] { x.frame = back.bounds }
            plate.backgroundColor = .white
            back.addSubview(b); b.contentView.addSubview(v); v.contentView.addSubview(plate)
            window = .ofThePhone()
            window.rootViewController = UIViewController()
            window.rootViewController!.view.addSubview(back)
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            return rgb(Pixels(window.screen.picture()), 30, 30)
        }
        let b = UIBlurEffect(style: .systemMaterial)
        XCTAssertEqual(seen(UIVibrancyEffect(blurEffect: b)), seen(UIVibrancyEffect(blurEffect: b, style: .secondaryLabel)))
        XCTAssertNotEqual(seen(UIVibrancyEffect(blurEffect: b)), seen(UIVibrancyEffect(blurEffect: b, style: .label)))
    }
    /// The ground of a cell rounds a view of the app's itself, so that its border goes around too, and shows glass without corners.
    func testWhatAGroundMakesRound() {
        func cell(_ make: (inout UIBackgroundConfiguration) -> Void) -> Pixels {
            var c = UIBackgroundConfiguration.clear()
            make(&c)
            let v = UITableViewCell(frame: CGRect(x: 0, y: 0, width: 60, height: 40)), back = UIView(frame: v.frame)
            v.backgroundConfiguration = c
            back.backgroundColor = .black
            back.addSubview(v)
            window = .ofThePhone()
            window.rootViewController = UIViewController()
            window.rootViewController!.view.addSubview(back)
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            return Pixels(window.screen.picture())
        }
        let own = UIView()
        own.backgroundColor = .red
        (own.layer.borderWidth, own.layer.borderColor) = (3, UIColor.blue.cgColor)
        let round = cell { $0.customView = own; $0.cornerRadius = 16 }
        same(rgb(round, 1, 1), [0, 0, 0])
        same(rgb(round, 6, 6), [0, 0, 255])
        same(rgb(round, 30, 20), [255, 0, 0])
        let glass = cell { $0.visualEffect = UIGlassEffect(); $0.cornerRadius = 16 }
        XCTAssertGreaterThan(rgb(glass, 2, 2)[0], 60)
    }
}
