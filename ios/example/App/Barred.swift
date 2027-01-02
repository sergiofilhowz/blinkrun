import SwiftUI
import UIKit

/// What scrolls in several places, for the tests of its scroll bars: `-screen barred -barred nav`
struct BarredView: View {
    private let name = UserDefaults.standard.string(forKey: "barred")
    @State private var sheet = true
    @State private var words = ""
    @FocusState private var writes: Bool
    private var rows: some View { VStack(spacing: 0) { ForEach(0..<60) { Text("Row \($0)").frame(maxWidth: .infinity, minHeight: 44) } } }
    private var cells: some View { HStack(spacing: 10) { ForEach(0..<14) { Text("Cell \($0)").frame(width: 90, height: 60) } } }
    var body: some View {
        switch name {
        case "nav": NavigationStack { ScrollView { rows }.navigationTitle("Title") }
        case "across": VStack(spacing: 0) { ScrollView(.horizontal) { cells }; Color.green }
        case "solid": NavigationStack { List(0..<60) { Text("Row \($0)") }.navigationTitle("Title").toolbarBackground(.visible, for: .navigationBar) }
        case "list": List(0..<60) { Text("Row \($0)") }
        case "numbers", "letters": TextField("Words", text: $words).keyboardType(name == "numbers" ? .numberPad : .default).focused($writes).onAppear { writes = true }
        case "linked": LinkedTabs()
        case "month": DatePicker("Day", selection: .constant(Date(timeIntervalSince1970: 1_800_000_000)), displayedComponents: .date).datePickerStyle(.graphical).frame(maxHeight: .infinity, alignment: .top)
        case "menu": OverAPlace().ignoresSafeArea()
        case "editor": TextEditor(text: .constant("Words"))
        case "tabbed":
            TabView {
                NavigationStack { List(0..<60) { Text("Row \($0)") }.navigationTitle("Title").searchable(text: $words, placement: .navigationBarDrawer(displayMode: .always)) }.tabItem { Label("One", systemImage: "star") }
                Text("Two").tabItem { Label("Two", systemImage: "heart") }
            }
        case "asks": Color.clear.alert("Who?", isPresented: $sheet) { TextField("Name", text: $words); Button("Done") {} }
        case "kit": KitRows().ignoresSafeArea()
        case "floats": Floating().ignoresSafeArea()
        case "prompted": Prompted().ignoresSafeArea()
        case "suggested": Suggested().ignoresSafeArea()
        case "answered": Answered()
        case "reached":
            VStack(spacing: 8) {
                Text("Told \(words)").accessibilityIdentifier("told")
                ForEach(["up", "down", "off"], id: \.self) { n in
                    VStack(spacing: 0) { Color.red.frame(height: 40).onTapGesture { words = "\(n) upper" }; Color.blue.frame(height: 40).onTapGesture { words = "\(n) lower" } }
                        .frame(width: 200)
                        .accessibilityElement().accessibilityIdentifier(n)
                        .accessibilityActivationPoint(UnitPoint(x: 0.5, y: n == "up" ? 0.1 : 0.9), isEnabled: n != "off")
                }
            }
        case "labelled": VStack { PasteButton(payloadType: String.self) { _ in }; RenameButton(); Button("Ready", systemImage: "star") {}; ShareLink(item: "x") }
        case "pages":
            VStack(spacing: 0) {
                TabView { ForEach(0..<4) { Text("Page \($0)") } }.tabViewStyle(.page)
                TabView { Text("One"); Text("Two") }.tabViewStyle(.page).frame(height: 200)
            }
        case "chosen": Text("Words to choose").textSelection(.enabled)
        case "around": ScrollView(.horizontal) { cells.frame(maxHeight: .infinity) }.ignoresSafeArea()
        case "middle": ScrollView { rows }.frame(width: 52)
        case "sheet": Color.green.sheet(isPresented: $sheet) { ScrollView { rows }.presentationDetents([.medium]) }
        default: ScrollView { rows }
        }
    }
}
/// The tab to search in begins the search by itself, and its end leads back.
private struct LinkedTabs: View {
    @State private var words = ""
    var body: some View {
        TabView {
            Tab("One", systemImage: "house") { Text("First") }
            Tab("Two", systemImage: "star") { Text("Second") }
            Tab(role: .search) { NavigationStack { List(0..<5) { Text("Found \($0)") }.navigationTitle("Find").searchable(text: $words) } }
        }
        .tabViewSearchActivation(.searchTabSelection)
    }
}
/// A menu over a place that is lower than a phone on its side is high.
private struct OverAPlace: UIViewControllerRepresentable {
    final class Shown: UIViewController, UIEditMenuInteractionDelegate {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            let menu = UIEditMenuInteraction(delegate: self)
            view.addInteraction(menu)
            menu.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: CGPoint(x: 200, y: 400)))
        }
        func editMenuInteraction(_ i: UIEditMenuInteraction, menuFor: UIEditMenuConfiguration, suggestedActions: [UIMenuElement]) -> UIMenu? {
            UIMenu(children: ["Copy", "Paste", "Look at it"].map { UIAction(title: $0) { _ in } })
        }
    }
    func makeUIViewController(context: Context) -> Shown { Shown() }
    func updateUIViewController(_ c: Shown, context: Context) {}
}
/// What the system suggests by itself for a view that can do some things, with no delegate; and a stepper as wide as the screen.
private struct Answered: View {
    @State private var told = "nothing"
    private func ask(_ title: String, _ all: [(String, UIAlertAction.Style)]) {
        let a = UIAlertController(title: title, message: nil, preferredStyle: .alert)
        for (t, s) in all { a.addAction(UIAlertAction(title: t, style: s) { _ in told = t }) }
        a.preferredAction = a.actions.first
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        scene?.keyWindow?.rootViewController?.present(a, animated: true)
    }
    var body: some View {
        VStack(spacing: 8) {
            Text("Told \(told)").accessibilityIdentifier("told")
            Button("Two") { ask("Two", [("First", .default), ("Last", .default)]) }
            Button("Destroys") { ask("Destroys", [("Delete", .destructive), ("Keep", .default)]) }
            Button("None") { ask("None", []) }
            Button("Nowhere") { told = "nowhere" }.frame(width: 0, height: 0).clipped()
            Button("Outside") { told = "outside" }.offset(x: 600)
        }
    }
}
private struct Suggested: UIViewControllerRepresentable {
    final class Able: UIView {
        let said = UILabel()
        override var canBecomeFirstResponder: Bool { true }
        override func canPerformAction(_ a: Selector, withSender sender: Any?) -> Bool { [#selector(copy(_:)), #selector(paste(_:)), #selector(delete(_:)), #selector(toggleUnderline(_:))].contains(a) }
        override func copy(_ sender: Any?) { said.text = "Copied" }
        override func paste(_ sender: Any?) { said.text = "Pasted" }
        override func delete(_ sender: Any?) { said.text = "Deleted" }
        override func toggleUnderline(_ sender: Any?) { said.text = "Underlined" }
    }
    final class Shown: UIViewController {
        private let able = Able(), menu = UIEditMenuInteraction(delegate: nil), steps = UIStepper(), count = UILabel()
        override func loadView() { view = able }
        override func viewDidLoad() {
            super.viewDidLoad()
            view.addInteraction(menu)
            steps.addAction(UIAction { [weak self] _ in guard let self else { return }; count.text = "Steps \(Int(steps.value))" }, for: .valueChanged)
            let open = UIButton(configuration: .plain(), primaryAction: UIAction(title: "Open") { [weak self] _ in self?.menu.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: CGPoint(x: 200, y: 400))) })
            let all = UIStackView(arrangedSubviews: [able.said, count, steps, open])
            all.axis = .vertical
            all.frame = CGRect(x: 0, y: 500, width: 402, height: 200)
            all.distribution = .fillEqually
            view.addSubview(all)
        }
        override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); able.becomeFirstResponder() }
    }
    func makeUIViewController(context: Context) -> Shown { Shown() }
    func updateUIViewController(_ c: Shown, context: Context) {}
}
/// Rows that are moved, in a tab of UIKit's with something over the tabs, and cells that have a configuration.
private struct KitRows: UIViewControllerRepresentable {
    final class Rows: UITableViewController {
        override func viewDidLoad() {
            super.viewDidLoad()
            tableView.register(UITableViewCell.self, forCellReuseIdentifier: "c")
            tableView.isEditing = true
        }
        override func tableView(_ t: UITableView, numberOfRowsInSection section: Int) -> Int { 4 }
        override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
            let c = t.dequeueReusableCell(withIdentifier: "c", for: i)
            if i.row > 1 { var l = c.defaultContentConfiguration(); l.text = "Set \(i.row)"; c.contentConfiguration = l } else { c.textLabel?.text = "Row \(i.row)" }
            return c
        }
        override func tableView(_ t: UITableView, canMoveRowAt i: IndexPath) -> Bool { true }
        override func tableView(_ t: UITableView, moveRowAt a: IndexPath, to b: IndexPath) {}
    }
    func makeUIViewController(context: Context) -> UITabBarController {
        let c = UITabBarController(), rows = Rows(), other = UIViewController(), l = UILabel()
        rows.tabBarItem = UITabBarItem(title: "Rows", image: UIImage(systemName: "star"), tag: 0)
        other.tabBarItem = UITabBarItem(title: "Other", image: UIImage(systemName: "heart"), tag: 1)
        c.viewControllers = [rows, other]
        l.text = "Accessory"
        c.setBottomAccessory(UITabAccessory(contentView: l), animated: false)
        return c
    }
    func updateUIViewController(_ c: UITabBarController, context: Context) {}
}
/// What floats over a page at both of its ends counts as a bar there.
private struct Floating: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let all = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 874)), page = UIScrollView(frame: all.bounds)
        all.addSubview(page)
        for i in 0..<80 { let l = UILabel(frame: CGRect(x: 16, y: 44 * i, width: 370, height: 44)); l.text = "Row \(i)"; page.addSubview(l) }
        page.contentSize = CGSize(width: 402, height: 80 * 44)
        for (edge, y) in [(UIRectEdge.top, 62.0), (.bottom, 760.0)] {
            let b = UIButton(configuration: .glass()), i = UIScrollEdgeElementContainerInteraction()
            b.setTitle("Floats", for: .normal)
            b.frame = CGRect(x: 130, y: y, width: 140, height: 50)
            all.addSubview(b)
            (i.scrollView, i.edge) = (page, edge)
            b.addInteraction(i)
        }
        page.contentOffset.y = 300
        return all
    }
    func updateUIView(_ v: UIView, context: Context) {}
}
/// A bar with a prompt over its title
private struct Prompted: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UINavigationController {
        let first = UIViewController(), second = UIViewController(), n = UINavigationController()
        first.title = "First"
        (second.title, second.navigationItem.prompt) = ("Second", "What is asked")
        second.view.backgroundColor = .systemBackground
        second.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", primaryAction: nil)
        n.viewControllers = [first, second]
        return n
    }
    func updateUIViewController(_ c: UINavigationController, context: Context) {}
}
