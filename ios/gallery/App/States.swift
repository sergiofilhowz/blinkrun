import SwiftUI
import UIKit

// The same controls in their other states: off, at an end, in a list, one below another.

struct StatesScreen: View {
    @State private var on = true
    @State private var value = 0.5
    @State private var words = "Written"
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { Button("Plain") {}.buttonStyle(.plain); Button("Off") {}.buttonStyle(.plain).disabled(true); Button("Red off", role: .destructive) {}.disabled(true); Button("Own") {}.foregroundStyle(.purple); Button("Own off") {}.foregroundStyle(.purple).disabled(true) }
            HStack { Button("Mini") {}.controlSize(.mini); Button("Small") {}.controlSize(.small); Button("Large") {}.controlSize(.large); Button("Extra") {}.controlSize(.extraLarge) }.buttonStyle(.bordered).buttonBorderShape(.roundedRectangle)
            HStack { Button("Extra") {}.controlSize(.extraLarge); Button("Own") {}.foregroundStyle(.purple); Button("Red", role: .destructive) {}.tint(.green) }.buttonStyle(.bordered)
            HStack { Button("Own") {}.foregroundStyle(.yellow); Button("Red", role: .destructive) {}.tint(.green); Button("Off") {}.tint(.green).disabled(true); Button { } label: { Image(systemName: "star") }.buttonBorderShape(.circle).controlSize(.large) }.buttonStyle(.borderedProminent)
            HStack { Toggle("One", isOn: $on).toggleStyle(.button).tint(.orange); Toggle("Two", isOn: $on).toggleStyle(.button).disabled(true); Toggle("Hidden", isOn: $on).labelsHidden(); Toggle("Hidden", isOn: .constant(false)).labelsHidden().disabled(true) }
            Toggle(isOn: $on) { Text("Two lines of words that are so long"); Text("with smaller ones below them").font(.caption).foregroundStyle(.secondary) }
            Slider(value: $value).disabled(true)
            Slider(value: .constant(0))
            Slider(value: .constant(1))
            Stepper("At its end", value: .constant(0), in: 0...3)
            Stepper("Off", value: .constant(1), in: 0...3).disabled(true)
            HStack { ProgressView(value: 0.4).tint(.orange); ProgressView().tint(.red); ProgressView().controlSize(.small); ProgressView().controlSize(.mini); ProgressView().controlSize(.extraLarge) }
            HStack { Menu("Menu") { Button("One") {} }.buttonStyle(.bordered); Menu { Button("One") {} } label: { Label("More", systemImage: "ellipsis.circle") }; Link("Link", destination: URL(string: "https://example.com")!).buttonStyle(.bordered) }
            Picker("Fruit", selection: .constant(0)) { Text("Apple").tag(0); Image(systemName: "star").tag(1) }.pickerStyle(.segmented).disabled(true)
            HStack { TextField("Off", text: $words).disabled(true); TextField("Off", text: $words).textFieldStyle(.roundedBorder).disabled(true); TextField("Right", text: $words).multilineTextAlignment(.trailing) }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

/// How far apart a stack puts two things when nobody says.
struct StacksScreen: View {
    private struct Pair<A: View, B: View>: View {
        let a: A, b: B
        init(@ViewBuilder _ a: () -> A, @ViewBuilder _ b: () -> B) { (self.a, self.b) = (a(), b()) }
        var body: some View { HStack { VStack { a; b }; HStack { a; b } } }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 24) { Pair { Text("One") } _: { Text("Two") }; Pair { Text("One").font(.largeTitle) } _: { Text("Two") }; Pair { Text("One") } _: { Text("Two").font(.largeTitle) } }
            HStack(spacing: 24) { Pair { Text("One").font(.headline) } _: { Text("Two").font(.caption) }; Pair { Text("One").font(.title) } _: { Text("Two").font(.title2) }; Pair { Text("One").font(.caption2) } _: { Text("Two").font(.caption2) } }
            HStack(spacing: 24) { Pair { Text("One") } _: { Color.red.frame(width: 20, height: 20) }; Pair { Color.red.frame(width: 20, height: 20) } _: { Text("Two") }; Pair { Color.red.frame(width: 20, height: 20) } _: { Color.blue.frame(width: 20, height: 20) } }
            HStack(spacing: 24) { Pair { Text("One") } _: { Image(systemName: "star") }; Pair { Image(systemName: "star") } _: { Text("Two") }; Pair { Image(systemName: "star") } _: { Image(systemName: "star") } }
            HStack(spacing: 24) { Pair { Text("One") } _: { Button("Two") {} }; Pair { Text("One") } _: { Button("Two") {}.buttonStyle(.bordered) }; Pair { Button("One") {}.buttonStyle(.bordered) } _: { Button("Two") {}.buttonStyle(.bordered) } }
            HStack(spacing: 24) { Pair { Text("One").padding(4) } _: { Text("Two") }; Pair { Text("One").font(.system(size: 17)) } _: { Text("Two").font(.system(size: 17)) }; Pair { Text("One").font(.system(size: 40)) } _: { Text("Two").font(.system(size: 40)) } }
            HStack(spacing: 24) { VStack { Text("One"); Divider(); Text("Two") }.frame(width: 60); VStack { Text("One"); Spacer(); Text("Two") }.frame(height: 80); VStack { VStack { Text("One") }; HStack { Text("Two") } }; VStack { Text("One").background(.yellow); Text("Two").frame(width: 50) } }
            Grid { GridRow { Text("One"); Text("Two") }; GridRow { Text("Three"); Color.red.frame(width: 20, height: 20) }; GridRow { Color.red.frame(width: 20, height: 20); Color.red.frame(width: 20, height: 20) } }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

struct RowsScreen: View {
    let kind: Int
    @State private var on = true
    private var list: some View {
        List {
            Section { ForEach(["house", "chevron.right", "person.fill", "calendar", "bolt.fill"], id: \.self) { Label($0, systemImage: $0) }; HStack { Image(systemName: "star"); Text("In a row") } }
            Section { NavigationLink("Goes on") { Text("There") }; NavigationLink { Text("There") } label: { Label("Goes on too", systemImage: "gear") }; Text("With a badge").badge(3); Button("Plain") {}.buttonStyle(.plain); Button { } label: { Label("Tinted", systemImage: "trash") } } footer: { Text("Two lines of words under a section, which are so long that they need them both.") }
            Section { DisclosureGroup("Open", isExpanded: $on) { Text("Inside"); Text("Inside too") }; Toggle("A long name for a switch, longer than one line of it can be", isOn: $on); DatePicker("Day", selection: .constant(Date(timeIntervalSince1970: 1_800_000_000)), displayedComponents: .date) } header: { Text("Upper case?").textCase(.uppercase) }
        }
    }
    var body: some View {
        NavigationStack {
            switch kind {
            case 0: list.navigationTitle("Rows").navigationBarTitleDisplayMode(.inline)
            case 1: list.listStyle(.grouped).navigationBarHidden(true)
            default: list.listStyle(.sidebar).scrollContentBackground(.hidden).background(.yellow.opacity(0.2)).navigationBarHidden(true)
            }
        }
        .environment(\.timeZone, TimeZone(identifier: "UTC")!)
    }
}

/// Wheels with days, with hours, and with words of an app's own.
struct WheelsScreen: View {
    final class Words: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        static let all = [["Red", "Green", "Blue", "Yellow", "Black"], ["Small", "Large"]]
        func numberOfComponents(in v: UIPickerView) -> Int { 2 }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent c: Int) -> Int { Self.all[c].count }
        func pickerView(_ v: UIPickerView, titleForRow r: Int, forComponent c: Int) -> String? { Self.all[c][r] }
    }
    final class WordsView: UIView {
        let words = Words(), picker = UIPickerView()
        override init(frame: CGRect) { super.init(frame: frame); picker.dataSource = words; picker.delegate = words; addSubview(picker); picker.selectRow(2, inComponent: 0, animated: false) }
        required init?(coder: NSCoder) { fatalError() }
        override func layoutSubviews() { super.layoutSubviews(); picker.frame = bounds }
    }
    @State private var day = Date(timeIntervalSince1970: 1_800_000_000)
    var body: some View {
        VStack(spacing: 10) {
            DatePicker("Day", selection: $day, displayedComponents: .date).datePickerStyle(.wheel).labelsHidden()
            DatePicker("Hour", selection: $day, displayedComponents: .hourAndMinute).datePickerStyle(.wheel).labelsHidden()
            Hosted { WordsView() }.frame(height: 216)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .environment(\.timeZone, TimeZone(identifier: "UTC")!)
    }
}

/// What groups and explains, outside of a list.
struct MoreScreen: View {
    @State private var open = true
    var body: some View {
        VStack(spacing: 16) {
            DisclosureGroup("Closed") { Text("Hidden") }
            DisclosureGroup("Open", isExpanded: $open) { Text("Inside"); Text("Inside too") }
            ProgressView(value: 0.4) { Text("Copying") } currentValueLabel: { Text("40%") }
            ProgressView(value: 0.4).progressViewStyle(.circular)
            Picker("Fruit", selection: .constant(1)) { Text("Apple").tag(0); Text("Pear").tag(1); Text("Plum").tag(2); Text("A longer one").tag(3) }.pickerStyle(.segmented)
            HStack { Picker("Fruit", selection: .constant(1)) { Text("Apple").tag(0); Text("Pear").tag(1) }.pickerStyle(.segmented).fixedSize(); Picker("Fruit", selection: .constant(1)) { Text("Apple").tag(0); Text("Pear").tag(1) }.disabled(true) }
            GroupBox { Text("Without a name").frame(maxWidth: .infinity, alignment: .leading) }
            ContentUnavailableView { Label("Nothing here", systemImage: "tray") } description: { Text("What will be here comes later.") } actions: { Button("Look again") {}.buttonStyle(.borderedProminent) }
        }
        .padding()
    }
}
/// What is taken out leaves a bar in its place.
struct RedactedScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The quick brown fox jumps over the lazy dog, and then it goes home to sleep until the next day comes around.")
            Text("Wide WWW iii").font(.headline)
            Text("small ones").font(.caption)
            Text("In the middle of a card, on two lines").multilineTextAlignment(.center).frame(width: 200)
            Text("One line only").font(.largeTitle)
            HStack { Image(systemName: "star"); Image(systemName: "star").font(.title); Image(systemName: "paperplane.fill").imageScale(.large); Label("Label", systemImage: "heart") }
            Button("A button") {}
            Button("Filled") {}.buttonStyle(.borderedProminent)
            Toggle("Switch", isOn: .constant(true))
            Text("Left in").unredacted()
            Color.orange.frame(width: 60, height: 20)
        }
        .padding().redacted(reason: .placeholder)
    }
}
