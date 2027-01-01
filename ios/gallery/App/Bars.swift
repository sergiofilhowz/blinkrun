import SwiftUI
import UIKit

// Whole screens of an app: lists, bars, and what comes over them.

struct ListScreen: View {
    @State private var on = true
    @State private var one = 1
    var body: some View {
        List {
            Section("Words") { Text("First"); Text("Second"); Label("With a symbol", systemImage: "star") }
            Section { NavigationLink("Goes on") { Text("There") }; Toggle("A switch", isOn: $on); LabeledContent("Named", value: "Worth"); Picker("Fruit", selection: $one) { Text("Apple").tag(0); Text("Pear").tag(1) } } header: { Text("Controls") } footer: { Text("What is said below a section, in small letters.") }
            Section { Button("A button") {}; Button("Delete", role: .destructive) {}; HStack { Text("Left"); Spacer(); Text("right").foregroundStyle(.secondary) }; VStack(alignment: .leading) { Text("Two lines").font(.headline); Text("the second smaller").font(.subheadline).foregroundStyle(.secondary) } }
        }
    }
}
struct PlainListScreen: View {
    var body: some View {
        List { Section("First") { ForEach(0..<4) { Text("Row \($0)") } }; Section("Second") { ForEach(4..<8) { Text("Row \($0)") } }; Text("Red ground").listRowBackground(Color.red.opacity(0.2)); Text("No line").listRowSeparator(.hidden); Text("Far in").listRowInsets(EdgeInsets(top: 20, leading: 60, bottom: 20, trailing: 0)) }.listStyle(.plain)
    }
}
struct FormScreen: View {
    @State private var name = ""
    @State private var on = false
    @State private var value = 0.5
    var body: some View {
        NavigationStack {
            Form {
                Section { TextField("Name", text: $name); Toggle("Remember", isOn: $on); Slider(value: $value) }
                Section("More") { DisclosureGroup("Closed") { Text("Hidden") }; Stepper("Steps", value: .constant(2)); ProgressView(value: 0.5) }
            }
            .navigationTitle("A form")
        }
    }
}
struct BarScreen: View {
    let inline: Bool
    var body: some View {
        NavigationStack {
            List(0..<20) { Text("Row \($0)") }
                .navigationTitle("Title")
                .navigationBarTitleDisplayMode(inline ? .inline : .large)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("Edit") {} }
                    ToolbarItem(placement: .topBarTrailing) { Button { } label: { Image(systemName: "plus") } }
                    ToolbarItemGroup(placement: .bottomBar) { Button { } label: { Image(systemName: "trash") }; Spacer(); Button("Done") {} }
                }
        }
    }
}
struct BareBarScreen: View { var body: some View { NavigationStack { List(0..<20) { Text("Row \($0)") } } } }
struct BarItemsScreen: View {
    var body: some View {
        NavigationStack {
            List(0..<20) { Text("Row \($0)") }
                .navigationTitle("A title that is long")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarLeading) { Button { } label: { Image(systemName: "star") }; Button { } label: { Image(systemName: "heart") } }
                    ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") {} }
                    ToolbarItemGroup(placement: .bottomBar) { Button { } label: { Image(systemName: "square.and.arrow.up") }; Button { } label: { Image(systemName: "folder") }; Spacer(); Text("Said"); Spacer(); Button { } label: { Image(systemName: "trash") } }
                }
        }
    }
}
struct PushedScreen: View {
    @State private var path = [1]
    var body: some View {
        NavigationStack(path: $path) {
            List(0..<20) { NavigationLink("Row \($0)", value: $0) }
                .navigationTitle("The first")
                .navigationDestination(for: Int.self) { n in
                    ScrollView { VStack(alignment: .leading, spacing: 12) { ForEach(0..<30) { Text("Line \($0) of the screen \(n)") } }.padding() }.navigationTitle("Number \(n)").navigationBarTitleDisplayMode(.inline)
                }
        }
    }
}
struct ScrolledScreen: View {
    var body: some View {
        NavigationStack {
            ScrollViewReader { p in
                List(0..<40) { Text("Row \($0)").id($0) }.onAppear { p.scrollTo(12, anchor: .top) }
            }
            .navigationTitle("Title")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { } label: { Image(systemName: "plus") } } }
        }
    }
}
struct TabsMoreScreen: View {
    @State private var at = 1
    var body: some View {
        TabView(selection: $at) {
            Text("The first").tabItem { Label("Home", systemImage: "house") }.tag(0)
            NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Letters") }.tabItem { Label("Letters", systemImage: "envelope") }.tag(1).badge(3)
            Text("The third").tabItem { Label("People", systemImage: "person") }.tag(2)
            Text("The fourth").tabItem { Label("Settings", systemImage: "gear") }.tag(3)
        }
        .tint(.orange)
    }
}
struct PagesScreen: View {
    var body: some View {
        VStack(spacing: 0) {
            TabView { ForEach(0..<4) { Text("Page \($0)").font(.largeTitle).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.teal) } }.tabViewStyle(.page)
            TabView { Text("One of two").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.yellow); Text("Two") }.tabViewStyle(.page(indexDisplayMode: .never)).frame(height: 200)
        }
    }
}
struct KeyBarScreen: View {
    @State private var words = ""
    @FocusState private var here: Bool
    var body: some View {
        VStack { TextField("Name", text: $words).textFieldStyle(.roundedBorder).focused($here); Text("Above the keys") }
            .padding().frame(maxHeight: .infinity, alignment: .top)
            .toolbar { ToolbarItemGroup(placement: .keyboard) { Button { } label: { Image(systemName: "chevron.up") }; Button { } label: { Image(systemName: "chevron.down") }; Spacer(); Button("Done") {} } }
            .onAppear { here = true }
    }
}
/// The keys for each kind of field, and what the key that ends a line says.
struct KeysScreen: View {
    var kind = UIKeyboardType.default, ends = SubmitLabel.return, plain = false, secret = false, dark = false
    @State private var words = ""
    @FocusState private var here: Bool
    @ViewBuilder private var field: some View { if secret { SecureField("Name", text: $words) } else { TextField("Name", text: $words) } }
    var body: some View {
        VStack { field.textFieldStyle(.roundedBorder).focused($here).keyboardType(kind).submitLabel(ends).autocorrectionDisabled(plain).textInputAutocapitalization(plain ? .never : nil).preferredColorScheme(dark ? .dark : nil); Text("Above the keys") }.padding().frame(maxHeight: .infinity, alignment: .top).onAppear { here = true }
    }
}
struct MenuScreen: View {
    @State private var fruit = 1
    var body: some View {
        VStack(spacing: 24) {
            Menu("Open") {
                Button("Copy", systemImage: "doc.on.doc") {}
                Button("Rename") {}
                Divider()
                Toggle("Pinned", isOn: .constant(true))
                Menu("More") { Button("Inside") {} }
                Button("Delete", systemImage: "trash", role: .destructive) {}
            }
            Picker("Fruit", selection: $fruit) { Text("Apple").tag(0); Text("Pear").tag(1); Text("Plum").tag(2) }
            Text("Held").padding().background(Color.yellow).contextMenu { Button("Copy") {}; Button("Delete", role: .destructive) {} }
            HStack { Button("Bordered") {}.buttonStyle(.bordered); Button("Prominent") {}.buttonStyle(.borderedProminent); Button("Plain") {} }
            Color.teal.frame(height: 200)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
struct PopoverScreen: View {
    @State private var shown = false
    var body: some View {
        VStack(spacing: 24) { Text("Over it"); Button("From here") { shown = true }.popover(isPresented: $shown) { Text("In a popover").padding().presentationCompactAdaptation(.popover) }; Color.teal.frame(height: 200) }
            .frame(maxHeight: .infinity, alignment: .top)
            .onAppear { shown = true }
    }
}
struct MixedBarScreen: View {
    var body: some View {
        NavigationStack {
            Text("All of it").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.yellow)
                .navigationTitle("Mixed").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("Close", systemImage: "xmark") {} }
                    ToolbarItemGroup(placement: .topBarTrailing) { Button("Edit") {}; Button { } label: { Image(systemName: "plus") }; Button { } label: { Image(systemName: "ellipsis") } }
                    ToolbarItemGroup(placement: .bottomBar) { Button("One") {}; Button("Two") {}.disabled(true) }
                }
        }
    }
}
struct PrincipalScreen: View {
    var body: some View {
        NavigationStack {
            VStack { Text("Top"); Spacer(); Text("Bottom") }
                .toolbar {
                    ToolbarItem(placement: .principal) { VStack { Text("Two").font(.headline); Text("lines").font(.caption) } }
                    ToolbarItem(placement: .primaryAction) { Button("Delete", role: .destructive) {} }
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) {} }
                }
        }
    }
}
struct ManyTabsScreen: View {
    let count: Int
    private let all = ["star", "folder", "trash", "bell", "gear", "house"]
    var body: some View { TabView { ForEach(0..<count, id: \.self) { n in List(0..<30) { Text("Row \($0)") }.tabItem { Label("Tab \(n)", systemImage: all[n]) } } } }
}
struct ScrolledBareScreen: View {
    var body: some View { ScrollViewReader { p in List(0..<40) { Text("Row \($0)").id($0) }.onAppear { p.scrollTo(12, anchor: .top) } } }
}
struct TallSheetScreen: View {
    @State private var shown = false
    var body: some View {
        VStack { Text("What is below"); Color.orange.frame(height: 100) }.frame(maxHeight: .infinity, alignment: .top)
            .sheet(isPresented: $shown) { VStack { Text("At the top"); Spacer(); Text("At the bottom") }.frame(maxWidth: .infinity).background(Color.yellow.opacity(0.3)) }
            .onAppear { shown = true }
    }
}
struct AskingScreen: View {
    @State private var shown = false
    @State private var words = ""
    let many: Bool
    var body: some View {
        Color.teal.frame(height: 300).frame(maxHeight: .infinity, alignment: .top)
            .alert(many ? "Which of them?" : "A name", isPresented: $shown) { if many { Button("First") {}; Button("Second") {}; Button("Cancel", role: .cancel) {} } else { TextField("Name", text: $words); Button("Save") {}; Button("Cancel", role: .cancel) {} } }
            .onAppear { shown = true }
    }
}
struct TabsScreen: View {
    var body: some View {
        TabView {
            Text("The first").tabItem { Label("Home", systemImage: "house.fill") }
            Text("The second").tabItem { Label("Likes", systemImage: "heart") }
            Text("The third").tabItem { Label("People", systemImage: "person") }
        }
    }
}
struct SheetScreen: View {
    @State private var shown = false
    var body: some View {
        VStack { Text("What is below"); Color.orange.frame(height: 100) }
            .frame(maxHeight: .infinity, alignment: .top)
            .sheet(isPresented: $shown) { VStack(spacing: 20) { Text("A sheet").font(.title); Button("Close") {}.buttonStyle(.borderedProminent) }.presentationDetents([.medium]).presentationDragIndicator(.visible) }
            .onAppear { shown = true }
    }
}
struct FullSheetScreen: View {
    @State private var shown = false
    var body: some View {
        Color.orange.ignoresSafeArea()
            .sheet(isPresented: $shown) { NavigationStack { List(0..<4) { Text("Row \($0)") }.navigationTitle("A sheet").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }; ToolbarItem(placement: .confirmationAction) { Button("Save") {} } } } }
            .onAppear { shown = true }
    }
}
struct AlertScreen: View {
    @State private var shown = false
    let one: Bool
    var body: some View {
        Color.teal.frame(height: 300).frame(maxHeight: .infinity, alignment: .top)
            .alert("Are you sure?", isPresented: $shown) { if one { Button("OK") {} } else { Button("Cancel", role: .cancel) {}; Button("Delete", role: .destructive) {} } } message: { Text("What is gone can't be brought back, so think twice.") }
            .onAppear { shown = true }
    }
}
struct DialogScreen: View {
    @State private var shown = false
    var body: some View {
        Color.teal.frame(height: 300).frame(maxHeight: .infinity, alignment: .top)
            .confirmationDialog("What now?", isPresented: $shown, titleVisibility: .visible) { Button("Copy") {}; Button("Delete", role: .destructive) {} } message: { Text("Choose one of these.") }
            .onAppear { shown = true }
    }
}
struct KeyboardScreen: View {
    @State private var words = "Typed"
    @FocusState private var here: Bool
    var body: some View {
        VStack { TextField("Name", text: $words).textFieldStyle(.roundedBorder).focused($here); Text("Above the keys") }.padding().frame(maxHeight: .infinity, alignment: .top).onAppear { here = true }
    }
}
struct MaterialsScreen: View {
    private let all: [(String, Material)] = [("ultraThin", .ultraThin), ("thin", .thin), ("regular", .regular), ("thick", .thick), ("ultraThick", .ultraThick), ("bar", .bar)]
    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) { ForEach(0..<8) { i in HStack(spacing: 0) { Color.red; Color.white; Color.blue; Color.black; Color.green; Color.yellow }.frame(height: i % 2 == 0 ? 60 : 30) } }
            VStack(spacing: 8) { ForEach(all, id: \.0) { n, m in Text(n).frame(width: 300, height: 48).background(m, in: RoundedRectangle(cornerRadius: 12)) } }.padding(.top, 8)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
struct GlassScreen: View {
    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) { ForEach(0..<8) { i in HStack(spacing: 0) { Color.red; Color.white; Color.blue; Color.black; Color.green; Color.yellow }.frame(height: i % 2 == 0 ? 60 : 30) } }
            VStack(spacing: 14) {
                Text("Glass").padding().glassEffect()
                Text("Clear").padding().glassEffect(.clear)
                Text("Tinted").padding().glassEffect(.regular.tint(.orange))
                Text("Rounded").padding().glassEffect(in: RoundedRectangle(cornerRadius: 16))
                HStack { Button("Button") {}.buttonStyle(.glass); Button("Prominent") {}.buttonStyle(.glassProminent) }
            }
            .padding(.top, 8)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
/// Sheets of other heights, with other grounds, and with a bar or the keys in them.
struct SheetsScreen: View {
    @State private var shown = false
    @State private var second = false
    @State private var words = ""
    @FocusState private var typing: Bool
    let kind: Int
    private var lines: some View { VStack { Text("At the top"); Spacer(); Button("In the middle") {}.buttonStyle(.bordered); Spacer(); Text("At the bottom") } }
    var body: some View {
        VStack { Text("What is below"); Color.orange.frame(height: 100) }
            .frame(maxHeight: .infinity, alignment: .top)
            .sheet(isPresented: $shown) {
                switch kind {
                case 0: lines.presentationDetents([.height(200)])
                case 1: lines.presentationDetents([.fraction(0.3)])
                case 2: lines.presentationDetents([.fraction(0.8)])
                case 3: lines.presentationDetents([.medium, .large])
                case 4: lines.presentationDetents([.medium]).presentationBackground(.yellow).presentationCornerRadius(20)
                case 5: NavigationStack { List(0..<4) { Text("Row \($0)") }.navigationTitle("A sheet").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} } } }.presentationDetents([.medium])
                case 6: VStack { TextField("Name", text: $words).textFieldStyle(.roundedBorder).focused($typing); Text("Under it") }.padding().presentationDetents([.medium]).onAppear { Task { try? await Task.sleep(for: .seconds(1)); typing = true } }
                case 7: lines.sheet(isPresented: $second) { Text("The second") }.onAppear { Task { try? await Task.sleep(for: .seconds(1)); second = true } }
                default: Form { TextField("Name", text: $words).focused($typing); Text("Under it") }.onAppear { Task { try? await Task.sleep(for: .seconds(1)); typing = true } }
                }
            }
            .onAppear { shown = true }
    }
}
struct SearchScreen: View {
    @State private var words = ""
    var body: some View { NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Search").searchable(text: $words, prompt: "Find a row") } }
}
/// UIKit's own bar, over a controller.
struct StackOfUIKit: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UINavigationController {
        let c = UIViewController()
        c.view.backgroundColor = .systemYellow
        c.navigationItem.title = "Of UIKit"
        c.navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Edit", style: .plain, target: nil, action: nil)
        c.navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: nil, action: nil)
        return UINavigationController(rootViewController: c)
    }
    func updateUIViewController(_ c: UINavigationController, context: Context) {}
}
/// What UIKit itself brings over a screen.
struct OverUIKit: UIViewControllerRepresentable {
    let kind: Int
    final class Own: UIViewController, UIEditMenuInteractionDelegate {
        var kind = 0
        private var done = false
        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .systemBackground
            let b = UIView(frame: CGRect(x: 0, y: 200, width: 402, height: 100))
            b.backgroundColor = .systemTeal
            view.addSubview(b)
        }
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard !done else { return }
            done = true
            switch kind {
            case 0:
                let a = UIAlertController(title: "What now?", message: "Choose one of these.", preferredStyle: .actionSheet)
                for (t, s) in [("Copy", UIAlertAction.Style.default), ("Delete", .destructive), ("Cancel", .cancel)] { a.addAction(UIAlertAction(title: t, style: s)) }
                present(a, animated: false)
            case 1:
                let a = UIAlertController(title: "Sign in", message: "With your name.", preferredStyle: .alert)
                a.addTextField { $0.placeholder = "Name" }
                a.addTextField { $0.placeholder = "Password"; $0.isSecureTextEntry = true }
                for (t, s) in [("Sign in", UIAlertAction.Style.default), ("Cancel", .cancel)] { a.addAction(UIAlertAction(title: t, style: s)) }
                a.preferredAction = a.actions[0]
                present(a, animated: false)
            case 7:
                let words = "The quick brown fox jumps over the lazy dog, and then it sleeps in the shade of an old tree.\nA second paragraph."
                for (i, y) in [80, 230].enumerated() {
                    let t = UITextView(frame: CGRect(x: 16, y: y, width: 370, height: 130 - 40 * i))
                    (t.text, t.font, t.isEditable) = (words, .systemFont(ofSize: 17), i == 0)
                    t.backgroundColor = .secondarySystemBackground
                    t.autocorrectionType = .no
                    view.addSubview(t)
                }
                let f = UITextField(frame: CGRect(x: 16, y: 340, width: 370, height: 34))
                (f.borderStyle, f.text, f.autocorrectionType) = (.roundedRect, "Some words in a field", .no)
                view.addSubview(f)
            case 8:
                let first = UIViewController(), second = UIViewController(), n = UINavigationController(rootViewController: first)
                (first.title, second.title) = ("First", "Second")
                (first.view.backgroundColor, second.view.backgroundColor) = (.systemYellow, .systemTeal)
                first.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Next", primaryAction: UIAction { _ in n.pushViewController(second, animated: true) })
                second.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .plain, target: nil, action: nil)
                addChild(n)
                n.view.frame = view.bounds
                view.addSubview(n.view)
                n.didMove(toParent: self)
            case 2, 5, 9, 10:
                let i = UIEditMenuInteraction(delegate: self)
                view.addInteraction(i)
                i.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: CGPoint(x: 200, y: kind == 10 ? 600 : 400)))
            case 3:
                let f = UITextField(frame: CGRect(x: 20, y: 80, width: 362, height: 34)), bar = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 44))
                f.borderStyle = .roundedRect
                bar.backgroundColor = .systemYellow
                f.inputAccessoryView = bar
                f.autocorrectionType = .no
                view.addSubview(f)
                f.becomeFirstResponder()
            default:
                let t = UIScrollView(frame: view.bounds), r = UIRefreshControl()
                t.contentSize = CGSize(width: 402, height: 1000)
                t.refreshControl = r
                view.addSubview(t)
                r.beginRefreshing()
                t.contentOffset = CGPoint(x: 0, y: -t.adjustedContentInset.top)
            }
        }
        func editMenuInteraction(_ i: UIEditMenuInteraction, targetRectFor: UIEditMenuConfiguration) -> CGRect { kind == 5 ? CGRect(x: 120, y: 500, width: 100, height: 30) : kind == 9 ? CGRect(x: 40, y: 330, width: 100, height: 30) : .null }
        func editMenuInteraction(_ i: UIEditMenuInteraction, menuFor: UIEditMenuConfiguration, suggestedActions: [UIMenuElement]) -> UIMenu? { UIMenu(children: [UIAction(title: "Copy") { _ in }, UIAction(title: "Paste") { _ in }, UIAction(title: "Look at it") { _ in }]) }
    }
    func makeUIViewController(context: Context) -> Own { let c = Own(); c.kind = kind; return c }
    func updateUIViewController(_ c: Own, context: Context) {}
}
/// What is under the status bar: a grey in percent, or two halves.
struct TopScreen: View {
    let kind: String
    var body: some View {
        ZStack {
            switch kind {
            case "split": HStack(spacing: 0) { Color.black; Color.white }
            case "tilps": HStack(spacing: 0) { Color.white; Color.black }
            case "low": VStack(spacing: 0) { Color.black.frame(height: 62); Color.white }
            case "wol": VStack(spacing: 0) { Color.white.frame(height: 62); Color.black }
            case let k where k.hasPrefix("c"): let c = k.dropFirst().compactMap(\.wholeNumberValue).map { Double($0) / 9 }; Color(red: c[0], green: c[1], blue: c[2])
            default: Color(white: (Double(kind) ?? 0) / 100)
            }
        }
        .ignoresSafeArea()
    }
}

/// Who is loud in a bar: by its place, by its role, with words or with a picture.
struct BarsLoudScreen: View {
    /// 0: words. 1: pictures, and the buttons that have only a role. 2: a place and a role at once.
    let kind: Int
    var body: some View {
        NavigationStack {
            List(0..<4) { Text("Row \($0)") }.navigationBarTitleDisplayMode(.inline).toolbar {
                switch kind {
                case 0:
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }
                    ToolbarItem(placement: .confirmationAction) { Button("Add") {} }
                    ToolbarItem(placement: .primaryAction) { Button("Save", role: .confirm) {} }
                    ToolbarItem(placement: .bottomBar) { Button("Done", role: .confirm) {} }
                case 1:
                    ToolbarItem(placement: .cancellationAction) { Button(role: .close) {} }
                    ToolbarItem(placement: .primaryAction) { Button(role: .confirm) {} }
                    ToolbarItem(placement: .bottomBar) { Button("Done", systemImage: "checkmark", role: .confirm) {} }
                default:
                    ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) {} }
                    ToolbarItem(placement: .confirmationAction) { Button("Save", role: .confirm) {} }
                    ToolbarItem(placement: .bottomBar) { Button("Delete", role: .destructive) {} }
                }
            }
        }
    }
}

/// The system's own words or sign for a role, in bars and out of them.
struct RoleButtonsScreen: View {
    var body: some View {
        VStack(spacing: 20) {
            Button(role: .cancel) {}
            Button(role: .close) {}
            Button(role: .confirm) {}
            Button(role: .destructive) {}
            HStack { Button(role: .cancel) {}; Button(role: .close) {}; Button(role: .confirm) {}; Button(role: .destructive) {} }.buttonStyle(.bordered)
            HStack { Button(role: .cancel) {}; Button(role: .close) {}; Button(role: .confirm) {}; Button(role: .destructive) {} }.buttonStyle(.borderedProminent)
            HStack { Button(role: .close) {}; Button(role: .confirm) {} }.buttonStyle(.glass)
        }
    }
}

/// Buttons of bars that can't be pressed, in SwiftUI's bar and, over it in a sheet, in UIKit's.
struct BarsOffScreen: View {
    /// 0: SwiftUI's. 1: in a sheet. 2: UIKit's in a sheet.
    let kind: Int
    @State private var shown = false
    private var own: some View {
        List(0..<4) { Text("Row \($0)") }.navigationTitle("Off").navigationBarTitleDisplayMode(.inline).toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") {}.disabled(true) }
            ToolbarItem(placement: .confirmationAction) { Button("Add", systemImage: "checkmark") {}.disabled(true) }
            ToolbarItem(placement: .primaryAction) { Button("Save") {}.disabled(true) }
            ToolbarItem(placement: .bottomBar) { Button("Done", role: .confirm) {}.disabled(true) }
        }
    }
    var body: some View {
        switch kind {
        case 0: NavigationStack { own }
        case 1: Color.gray.ignoresSafeArea().onAppear { shown = true }.sheet(isPresented: $shown) { NavigationStack { own } }
        default: Color.gray.ignoresSafeArea().onAppear { shown = true }.sheet(isPresented: $shown) { Bar().ignoresSafeArea() }
        }
    }
    private struct Bar: UIViewControllerRepresentable {
        func makeUIViewController(context: Context) -> UINavigationController {
            let c = UIViewController(), off = UIBarButtonItem(image: UIImage(systemName: "checkmark"), style: .prominent, target: nil, action: nil)
            c.view.backgroundColor = .systemBackground
            c.title = "Off"
            off.isEnabled = false
            c.navigationItem.leftBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "xmark"), style: .plain, target: nil, action: nil)
            c.navigationItem.rightBarButtonItem = off
            return UINavigationController(rootViewController: c)
        }
        func updateUIViewController(_ v: UINavigationController, context: Context) {}
    }
}
