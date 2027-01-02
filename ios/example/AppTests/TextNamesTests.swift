import SwiftUI
import XCTest

/// A field in a box, as apps write it, and one that says what is in it.
private struct Boxed: TextFieldStyle {
    var room: CGFloat = 10
    func _body(configuration: TextField<Self._Label>) -> some View { HStack { Image(systemName: "star"); configuration }.padding(room).background(Color.gray) }
}
private struct Plates: AttributedTextValueConstraint {
    typealias Scope = AttributeScopes.Plates
    typealias AttributeKey = AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute
    func constrain(_ c: inout Attributes) { c.foregroundColor = c.isPlate == true ? .green : nil }
}
private enum IsPlate: CodableAttributedStringKey { typealias Value = Bool; static let name = "test.isPlate" }
extension AttributeScopes {
    fileprivate struct Plates: AttributeScope { let isPlate: IsPlate, foregroundColor: SwiftUIAttributes.ForegroundColorAttribute, underlineStyle: SwiftUIAttributes.UnderlineStyleAttribute }
}
extension AttributeDynamicLookup { fileprivate subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.Plates, T>) -> T { self[T.self] } }
private struct Menu: AttributedTextFormattingDefinition {
    typealias Scope = AttributeScopes.Plates
    var isPlain = false
    var body: some AttributedTextFormattingDefinition<AttributeScopes.Plates> {
        Plates()
        if isPlain { ValueConstraint(for: \.underlineStyle, values: [nil], default: nil) }
    }
}

/// Names of SwiftUI for what a text looks like.
@MainActor final class TextNamesTests: XCTestCase {
    private func size(_ v: some View, _ w: CGFloat = 300) -> CGSize { UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: w, height: 1000)) }
    private func fields(_ v: some View) -> [UITextField] {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
        w.rootViewController = UIHostingController(rootView: v)
        w.isHidden = false
        w.layoutIfNeeded()
        defer { w.isHidden = true }
        func all(_ v: UIView) -> [UITextField] { (v as? UITextField).map { [$0] } ?? v.subviews.flatMap(all) }
        return all(w)
    }

    func testAFieldIsWhatItsStyleMakesOfIt() {
        let one = TextField("Name", text: .constant("Ann")), high = size(one).height
        XCTAssertEqual(size(one.textFieldStyle(Boxed())).height, high + 20, accuracy: 0.5)
        XCTAssertEqual(size(one.textFieldStyle(Boxed(room: 4)).textFieldStyle(Boxed(room: 10))).height, high + 8 + 20, accuracy: 0.5, "one style in the other")
        let all = fields(VStack { one; SecureField("Word", text: .constant("x")) }.textFieldStyle(Boxed()))
        XCTAssertEqual(all.map(\.text), ["Ann", "x"])
        XCTAssertEqual(all.map(\.placeholder), ["Name", "Word"])
        XCTAssertEqual(all.map(\.isSecureTextEntry), [false, true])
        XCTAssertLessThan(all[0].frame.width, 300 - 20 - 10)
        XCTAssertEqual(fields(one.textFieldStyle(Boxed()).textFieldStyle(.roundedBorder))[0].borderStyle, .roundedRect, "the style around an app's own one is that of the field in it")
    }
    func testFontsSayWhatTheyAre() {
        let c = EnvironmentValues().fontResolutionContext
        let body = Font.body.resolve(in: c), strong = Font.body.bold(true).italic(true).resolve(in: c)
        XCTAssertEqual(body.pointSize, 17)
        XCTAssertEqual(body.weight, .regular)
        XCTAssertFalse(body.isBold || body.isItalic || body.isMonospaced || body.isSmallCaps)
        XCTAssertTrue(strong.isBold && strong.isItalic)
        // A weight that was resolved is a number of single precision, which is none of those with names.
        XCTAssertEqual("\(strong.weight)", "Weight(value: 0.30000001192092896)")
        XCTAssertFalse(Font.body.bold().bold(false).resolve(in: c).isBold)
        XCTAssertTrue(Font.body.monospaced(true).resolve(in: c).isMonospaced)
        let small = Font.body.lowercaseSmallCaps(true).resolve(in: c)
        XCTAssertTrue(small.isLowercaseSmallCaps && !small.isUppercaseSmallCaps && !small.isSmallCaps)
        XCTAssertEqual(Font.title.scaled(by: 2).resolve(in: c).pointSize, 56)
        XCTAssertEqual(Font.system(size: 20).scaled(by: 0.5).scaled(by: 3).resolve(in: c).pointSize, 30)
        var large = EnvironmentValues()
        large.dynamicTypeSize = .accessibility3
        XCTAssertGreaterThan(Font.body.resolve(in: large.fontResolutionContext).pointSize, 30)
        XCTAssertEqual(Font.body.pointSize(17).resolve(in: large.fontResolutionContext).pointSize, 17, "a size that was said stays")
    }
    func testALineOfUIKitsIsOneOfSwiftUIs() {
        XCTAssertEqual(Text.LineStyle(nsUnderlineStyle: .single), .single)
        XCTAssertEqual(Text.LineStyle(nsUnderlineStyle: [.single, .patternDash]), Text.LineStyle(pattern: .dash))
        XCTAssertNil(Text.LineStyle(nsUnderlineStyle: .double))
    }
    func testATextKeepsToWhatItMayLookLike() {
        var c = AttributeContainer()
        c[IsPlate.self] = true
        c.foregroundColor = .red
        c.underlineStyle = .single
        var a = c
        Menu().constrain(&a)
        XCTAssertEqual(a.foregroundColor, .green)
        XCTAssertEqual(a.underlineStyle, .single)
        Menu(isPlain: true).constrain(&a)
        XCTAssertNil(a.underlineStyle)
        c[IsPlate.self] = nil
        Menu().constrain(&c)
        XCTAssertNil(c.foregroundColor)
        // A font isn't of the scope, and so the text is as wide as without.
        var t = AttributedString("Plates and bowls")
        let plain = size(Text(t))
        t.font = .largeTitle
        XCTAssertGreaterThan(size(Text(t)).width, plain.width)
        XCTAssertEqual(size(Text(t).attributedTextFormattingDefinition(Menu())), plain)
        // A scope says by itself what may be there, and a definition mends a whole text.
        XCTAssertEqual(size(Text(t).attributedTextFormattingDefinition(AttributeScopes.Plates.self)), plain)
        XCTAssertEqual(size(Text(t).attributedTextFormattingDefinition(\.swiftUI)), size(Text(t)))
        t[t.range(of: "Plates")!].isPlate = true
        Menu().constrain(&t)
        XCTAssertEqual(t.runs.map(\.foregroundColor), [.green, nil])
        // An attribute is found by its name in the scope, by its type and by a scope of its own.
        struct Ways: AttributedTextValueConstraint {
            typealias Scope = AttributeScopes.Plates
            typealias AttributeKey = AttributeScopes.SwiftUIAttributes.UnderlineStyleAttribute
            func constrain(_ c: inout Attributes) { if c[AttributeScopes.Plates.self].isPlate == true, c.swiftUI.foregroundColor == .green, c[IsPlate.self] == true { c[AttributeScopes.Plates.self].underlineStyle = .single } }
        }
        Ways().constrain(&t)
        XCTAssertEqual(t.runs.map(\.underlineStyle), [.single, nil])
        XCTAssertEqual(Array(AttributedTextSelection(range: t.startIndex..<t.endIndex).attributes(in: t)[\.foregroundColor]), [.green, nil])
    }
    func testWordsStandAtTheSideTheyAreReadFrom() {
        let words = Text("שלום\nשלום לכולם ולכל העולם הרחב")
        func first(_ v: some View) -> Int {
            let r = ImageRenderer(content: v.background(.white))
            r.scale = 1
            let p = Pixels(r.uiImage!)
            return (0..<p.width).first { x in (0..<p.height / 2 - 2).contains { y in p.bytes[(y * p.width + x) * 4] < 128 } } ?? -1
        }
        XCTAssertLessThan(first(words.fixedSize()), 4, "a text goes by the views around it")
        XCTAssertGreaterThan(first(words.fixedSize().multilineTextAlignment(strategy: .writingDirectionBased)), 60)
        XCTAssertLessThan(first(words.fixedSize().multilineTextAlignment(.trailing).multilineTextAlignment(strategy: .writingDirectionBased)), 4)
        // The sign at the end of Latin words stands at their left where all is read from the right.
        let latin = Text("iiiiiiii —"), turned = latin.environment(\.layoutDirection, .rightToLeft)
        func low(_ v: some View) -> Int {
            let r = ImageRenderer(content: v.background(.white))
            r.scale = 1
            let p = Pixels(r.uiImage!)
            return (0..<12).filter { x in (0..<p.height).contains { y in p.bytes[(y * p.width + x) * 4] < 128 } }.count
        }
        XCTAssertLessThan(low(turned), 9)
        XCTAssertGreaterThan(low(turned.writingDirection(strategy: .layoutBased)), 9)
    }
    func testADateIsSpokenOfByHowFarItIs() {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        let now = Date(timeIntervalSinceReferenceDate: 700_000_000), day = 86400.0
        func said(_ s: Double, _ most: Int = 2, _ far: Date.RelativeFormatStyle.Field = .day) -> String { String(SystemFormatStyle.DateReference(to: now + s, maxFieldCount: most, thresholdField: far).calendar(c).locale(Locale(identifier: "en_US")).format(now).characters) }
        XCTAssertEqual([300, 3 * 3600, day, -3 * day, -27 * day].map { said($0) }, ["in 5 minutes", "in 3 hours", "tomorrow", "3 days ago", "Thursday, February 9"])
        XCTAssertEqual(said(40 * day), "Monday, April 17")
        XCTAssertEqual(said(400 * day), "April 2024")
        XCTAssertEqual(said(400 * day, 3), "April 11, 2024")
        let clock = SystemFormatStyle.DateOffset(to: now, allowedFields: [.hour, .minute, .second], maxFieldCount: 3).locale(Locale(identifier: "en_US"))
        XCTAssertEqual(String(clock.format(now + 3932).characters), "1:05:32")
        XCTAssertEqual(String(clock.format(now + 332).characters), "5:32")
        // With more fields than there are it is said in words, and thousands of minutes have no mark between them.
        func offset(_ most: Int) -> String { String(SystemFormatStyle.DateOffset(to: now, allowedFields: [.minute, .second], maxFieldCount: most).locale(Locale(identifier: "en_US")).format(now + 90_000).characters) }
        XCTAssertEqual([1, 2, 3].map(offset), ["1,500 minutes", "1500:00", "1,500 minutes, 0 seconds"])
        // When it will be said in another way, and since when it is said so
        func edges(_ s: Double) -> [Double?] {
            let f = SystemFormatStyle.DateReference(to: now + s).calendar(c)
            return [f.discreteInput(after: now), f.discreteInput(before: now)].map { $0?.timeIntervalSince(now) }
        }
        XCTAssertEqual(edges(0), [29.5, -29.5])
        XCTAssertEqual(edges(20), [50.5, -9.5])
        XCTAssertEqual(edges(-20), [9.5, -50.5])
        XCTAssertEqual(edges(-10 * day)[1], -678_400)
    }
}
