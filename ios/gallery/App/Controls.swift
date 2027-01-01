import SwiftUI
import UIKit

// What fingers use: buttons, switches, pickers, fields.

private struct Page<C: View>: View {
    var spacing: CGFloat = 12
    @ViewBuilder let content: C
    var body: some View { VStack(alignment: .leading, spacing: spacing) { content }.padding().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) }
}

struct ButtonsScreen: View {
    var body: some View {
        Page {
            HStack { Button("Plain one") {}; Button("Delete", role: .destructive) {}; Button("Cancel", role: .cancel) {}; Button("Off") {}.disabled(true) }
            HStack { Button("Bordered") {}; Button("Delete", role: .destructive) {}; Button("Off") {}.disabled(true) }.buttonStyle(.bordered)
            HStack { Button("Prominent") {}; Button("Delete", role: .destructive) {}; Button("Off") {}.disabled(true) }.buttonStyle(.borderedProminent)
            HStack { Button("Mini") {}.controlSize(.mini); Button("Small") {}.controlSize(.small); Button("Regular") {}.controlSize(.regular); Button("Large") {}.controlSize(.large) }.buttonStyle(.bordered)
            HStack { Button("Mini") {}.controlSize(.mini); Button("Small") {}.controlSize(.small); Button("Regular") {}.controlSize(.regular); Button("Large") {}.controlSize(.large) }.buttonStyle(.borderedProminent)
            HStack { Button("Capsule") {}.buttonBorderShape(.capsule); Button("Rounded") {}.buttonBorderShape(.roundedRectangle); Button("At 4") {}.buttonBorderShape(.roundedRectangle(radius: 4)) }.buttonStyle(.bordered)
            HStack { Button { } label: { Label("Add", systemImage: "plus") }; Button { } label: { Image(systemName: "trash") }; Button { } label: { Image(systemName: "heart.fill") }.buttonBorderShape(.circle) }.buttonStyle(.bordered)
            HStack { Button("Tinted") {}.tint(.green); Button("Orange") {}.tint(.orange); Button("Pink") {}.tint(.pink).buttonStyle(.borderedProminent) }.buttonStyle(.bordered)
            Button { } label: { Text("As wide as it goes").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).controlSize(.large)
            HStack { Label("A label", systemImage: "star"); Label("Icon", systemImage: "star").labelStyle(.iconOnly); Label("Title", systemImage: "star").labelStyle(.titleOnly) }
            Link("A link", destination: URL(string: "https://example.com")!)
            Menu("A menu") { Button("One") {}; Button("Two") {} }
        }
    }
}

struct SwitchesScreen: View {
    @State private var on = true
    @State private var off = false
    @State private var value = 0.4
    @State private var count = 3
    var body: some View {
        Page {
            Toggle("On", isOn: $on)
            Toggle("Off", isOn: $off)
            Toggle("Green no more", isOn: $on).tint(.orange)
            Toggle("Disabled", isOn: $on).disabled(true)
            HStack { Toggle("Button on", isOn: $on).toggleStyle(.button); Toggle("Button off", isOn: $off).toggleStyle(.button) }
            Slider(value: $value)
            Slider(value: $value, in: 0...1) { Text("Named") } minimumValueLabel: { Text("0") } maximumValueLabel: { Text("1") }
            Slider(value: $value).tint(.red)
            Stepper("Count \(count)", value: $count)
            ProgressView(value: 0.3)
            ProgressView("Loading", value: 0.6)
            HStack(spacing: 30) { ProgressView(); ProgressView().controlSize(.large); ProgressView("Wait") }
        }
    }
}

struct PickersScreen: View {
    @State private var one = 1
    @State private var day = Date(timeIntervalSince1970: 1_800_000_000)
    @State private var colour = Color.red
    private func picker() -> some View { Picker("Fruit", selection: $one) { Text("Apple").tag(0); Text("Pear").tag(1); Text("Plum").tag(2) } }
    var body: some View {
        Page {
            picker().pickerStyle(.segmented)
            picker().pickerStyle(.menu)
            picker().pickerStyle(.wheel)
            DatePicker("Day", selection: $day, displayedComponents: .date)
            DatePicker("Both", selection: $day)
            ColorPicker("Colour", selection: $colour)
        }
        .environment(\.timeZone, TimeZone(identifier: "UTC")!)
    }
}

struct FieldsScreen: View {
    @State private var none = ""
    @State private var some = "Written"
    @State private var long = "Several lines\nof words, one of them so long that it has to go on in the line below it"
    var body: some View {
        Page {
            TextField("Nothing in it", text: $none)
            TextField("Named", text: $some)
            TextField("Rounded", text: $none).textFieldStyle(.roundedBorder)
            TextField("Rounded", text: $some).textFieldStyle(.roundedBorder)
            SecureField("Secret", text: $some)
            SecureField("Secret", text: $none).textFieldStyle(.roundedBorder)
            TextField("Grows", text: $long, axis: .vertical).lineLimit(1...4)
            TextEditor(text: $long).frame(height: 120).border(.gray)
            LabeledContent("Named", value: "Worth")
            GroupBox("A group") { Text("What is in it") }
        }
    }
}

struct SymbolsScreen: View {
    static let names = [
        "checkmark", "circle", "circle.fill", "xmark", "plus", "minus", "star", "star.fill", "heart", "heart.fill", "trash", "pencil", "gear", "magnifyingglass", "house", "house.fill", "person", "person.fill", "bell", "bell.fill",
        "chevron.right", "chevron.left", "chevron.up", "chevron.down", "chevron.up.chevron.down", "arrow.right", "arrow.left", "arrow.up", "arrow.down", "arrow.clockwise", "ellipsis", "ellipsis.circle", "square.and.arrow.up", "folder", "folder.fill", "doc", "doc.text", "cart", "calendar", "clock",
        "checkmark.circle", "checkmark.circle.fill", "xmark.circle", "xmark.circle.fill", "plus.circle", "plus.circle.fill", "minus.circle.fill", "exclamationmark.triangle", "exclamationmark.triangle.fill", "info.circle", "questionmark.circle", "photo", "camera", "play.fill", "pause.fill", "stop.fill", "bolt.fill", "flag", "lock.fill", "square",
    ]
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) { ForEach(Self.names, id: \.self) { Image(systemName: $0).font(.system(size: 28)).frame(width: 48, height: 40) } }
            .padding()
            .frame(maxHeight: .infinity, alignment: .top)
    }
}

/// Lines under words at each size, and what else words may have.
struct MarksScreen: View {
    var body: some View {
        Page(spacing: 6) {
            ForEach([11, 13, 20, 28, 40, 56] as [CGFloat], id: \.self) { s in HStack { Text("Under").underline().font(.system(size: s)); Text("struck").strikethrough().font(.system(size: s)) } }
            HStack { Text("Bold").bold().underline(); Text("dots").underline(pattern: .dot); Text("dashes").underline(pattern: .dash); Text("both").underline(pattern: .dashDot, color: .red) }
            Text("Two lines with one point\nbetween them").lineSpacing(1).font(.footnote)
            HStack(alignment: .top) { Text("Tight\nlines").font(.body.leading(.tight)); Text("Usual\nlines").font(.body); Text("Loose\nlines").font(.body.leading(.loose)); Text("System\nlines").font(.system(size: 17)) }
            Text("Small Caps").font(.body.smallCaps())
            Text("Some **bold**, *italic*, `code`, ~~gone~~ and a [link](https://example.com)")
            HStack { Text("Taken out").redacted(reason: .placeholder); Text("Taken out of a title").font(.title2).redacted(reason: .placeholder); Image(systemName: "star").redacted(reason: .placeholder) }
            LinearGradient(colors: [.red, .clear], startPoint: .leading, endPoint: .trailing).frame(height: 20)
            LinearGradient(colors: [.red, .blue.opacity(0.2)], startPoint: .leading, endPoint: .trailing).frame(height: 20)
            HStack { Text("Level").foregroundStyle(.red); Text("two").foregroundStyle(.secondary); Text("three").foregroundStyle(.tertiary); Text("four").foregroundStyle(.quaternary) }.foregroundStyle(.red)
            HStack { Rectangle().fill(.secondary); Rectangle().fill(.tertiary); Rectangle().fill(.quaternary); Rectangle().fill(.quinary) }.foregroundStyle(.blue).frame(height: 20)
        }
    }
}

// MARK: UIKit

final class LabelsView: UIView {
    private static let long = "The quick brown fox jumps over the lazy dog, and then it goes home to sleep."
    private func label(_ r: CGRect, _ look: (UILabel) -> Void) { let l = UILabel(frame: r); l.text = Self.long; l.backgroundColor = .systemGray6; look(l); addSubview(l) }
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        label(CGRect(x: 16, y: 10, width: 370, height: 30)) { _ in }
        label(CGRect(x: 16, y: 50, width: 180, height: 90)) { $0.numberOfLines = 0 }
        label(CGRect(x: 206, y: 50, width: 180, height: 90)) { $0.numberOfLines = 0; $0.font = .preferredFont(forTextStyle: .footnote); $0.textAlignment = .center; $0.textColor = .secondaryLabel }
        label(CGRect(x: 16, y: 150, width: 180, height: 60)) { $0.numberOfLines = 2; $0.font = .boldSystemFont(ofSize: 15); $0.textAlignment = .right }
        label(CGRect(x: 206, y: 150, width: 180, height: 60)) { $0.numberOfLines = 2; $0.lineBreakMode = .byTruncatingMiddle; $0.font = .italicSystemFont(ofSize: 15) }
        label(CGRect(x: 16, y: 220, width: 370, height: 30)) { $0.adjustsFontSizeToFitWidth = true; $0.minimumScaleFactor = 0.3 }
        label(CGRect(x: 16, y: 260, width: 180, height: 40)) { $0.text = "With a shadow"; $0.shadowColor = .systemRed; $0.shadowOffset = CGSize(width: 2, height: 2); $0.font = .systemFont(ofSize: 22, weight: .heavy) }
        label(CGRect(x: 206, y: 260, width: 180, height: 40)) { $0.text = "Monospaced 012"; $0.font = .monospacedSystemFont(ofSize: 17, weight: .regular) }
        label(CGRect(x: 16, y: 310, width: 370, height: 110)) { l in
            l.numberOfLines = 0
            let s = NSMutableAttributedString(string: "Large ", attributes: [.font: UIFont.systemFont(ofSize: 34)]), p = NSMutableParagraphStyle()
            s.append(NSAttributedString(string: "and small ", attributes: [.font: UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor.systemRed]))
            s.append(NSAttributedString(string: "marked ", attributes: [.font: UIFont.systemFont(ofSize: 17), .backgroundColor: UIColor.systemYellow]))
            s.append(NSAttributedString(string: "under ", attributes: [.font: UIFont.systemFont(ofSize: 17), .underlineStyle: NSUnderlineStyle.single.rawValue, .underlineColor: UIColor.systemBlue]))
            s.append(NSAttributedString(string: "struck ", attributes: [.font: UIFont.systemFont(ofSize: 17), .strikethroughStyle: NSUnderlineStyle.single.rawValue]))
            s.append(NSAttributedString(string: "wide ", attributes: [.font: UIFont.systemFont(ofSize: 17), .kern: 3]))
            s.append(NSAttributedString(string: "outline", attributes: [.font: UIFont.boldSystemFont(ofSize: 24), .strokeWidth: 4]))
            p.lineSpacing = 6; p.firstLineHeadIndent = 20
            s.addAttribute(.paragraphStyle, value: p, range: NSRange(location: 0, length: s.length))
            l.attributedText = s
        }
        let t = UITextView(frame: CGRect(x: 16, y: 430, width: 180, height: 120)), f = UITextField(frame: CGRect(x: 206, y: 430, width: 180, height: 34)), g = UITextField(frame: CGRect(x: 206, y: 474, width: 180, height: 34)), b = UITextField(frame: CGRect(x: 206, y: 518, width: 180, height: 34))
        t.text = Self.long; t.font = .preferredFont(forTextStyle: .body); t.backgroundColor = .systemGray6
        f.borderStyle = .roundedRect; f.text = "Rounded"
        g.borderStyle = .line; g.placeholder = "A line around it"
        b.borderStyle = .bezel; b.text = "A bezel"; b.clearButtonMode = .always
        for v in [t, f, g, b] { addSubview(v) }
    }
    required init?(coder: NSCoder) { fatalError() }
}

final class ControlsView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        func put(_ v: UIView, _ x: CGFloat, _ y: CGFloat, _ s: CGSize? = nil) { v.frame = CGRect(origin: CGPoint(x: x, y: y), size: s ?? v.intrinsicContentSize); addSubview(v) }
        let on = UISwitch(), off = UISwitch(), tint = UISwitch()
        on.isOn = true; tint.isOn = true; tint.onTintColor = .systemOrange
        put(on, 16, 10); put(off, 96, 10); put(tint, 176, 10)
        let button = UIButton(type: .system), custom = UIButton(type: .custom), picture = UIButton(type: .system)
        button.setTitle("System", for: .normal)
        custom.setTitle("Custom", for: .normal); custom.setTitleColor(.systemPink, for: .normal); custom.backgroundColor = .systemGray5; custom.layer.cornerRadius = 8
        picture.setImage(UIImage(systemName: "star.fill"), for: .normal)
        put(button, 16, 60, CGSize(width: 90, height: 40)); put(custom, 116, 60, CGSize(width: 90, height: 40)); put(picture, 216, 60, CGSize(width: 50, height: 40))
        let small = UIActivityIndicatorView(style: .medium), large = UIActivityIndicatorView(style: .large)
        small.hidesWhenStopped = false; large.hidesWhenStopped = false
        put(small, 290, 65); put(large, 330, 55)
        let stripes = UIImageView(image: Sample.picture(CGSize(width: 370, height: 120)))
        put(stripes, 16, 110, CGSize(width: 370, height: 120))
        for (i, style) in [UIBlurEffect.Style.systemUltraThinMaterial, .systemThinMaterial, .systemMaterial, .systemThickMaterial, .systemChromeMaterial].enumerated() { put(UIVisualEffectView(effect: UIBlurEffect(style: style)), 26 + CGFloat(i) * 70, 130, CGSize(width: 60, height: 80)) }
        let wheel = UIDatePicker(), short = UIDatePicker()
        for p in [wheel, short] { p.date = Date(timeIntervalSince1970: 1_800_000_000); p.timeZone = TimeZone(identifier: "UTC"); p.locale = Locale(identifier: "en_US") }
        wheel.preferredDatePickerStyle = .wheels; short.preferredDatePickerStyle = .compact
        put(wheel, 0, 240, CGSize(width: 402, height: 216)); put(short, 16, 470, CGSize(width: 260, height: 36))
    }
    required init?(coder: NSCoder) { fatalError() }
}
