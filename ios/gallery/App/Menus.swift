import SwiftUI
import UIKit

/// Menus out of a bar and from the bottom of a screen, with titles, second lines and rows that are off.
struct MenuBarScreen: View {
    @State private var size = 1
    @State private var bold = true
    var body: some View {
        NavigationStack {
            VStack { Color.yellow.frame(height: 160); Spacer(); Color.teal.frame(height: 200) }
                .navigationTitle("Menus").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu("More", systemImage: "ellipsis") {
                            Section("A title") {
                                Button {} label: { Text("Duplicate"); Text("With all of it") }
                                Button("Off", systemImage: "lock") {}.disabled(true)
                            }
                            ControlGroup { Button("Cut", systemImage: "scissors") {}; Button("Copy", systemImage: "doc.on.doc") {}; Button("Paste", systemImage: "doc.on.clipboard") {} }
                            Picker("Size", selection: $size) { Text("Small").tag(0); Text("Large").tag(1) }
                            Toggle("Bold", systemImage: "bold", isOn: $bold)
                        }
                    }
                    ToolbarItem(placement: .topBarLeading) { Menu("Left") { Button("One") {}; Button("A longer one that doesn't fit into a single line") {} } }
                    ToolbarItemGroup(placement: .bottomBar) { Menu("Low", systemImage: "plus") { Button("First") {}; Button("Second") {}; Divider(); Button("Third") {} }; Spacer(); Button("Other") {} }
                }
        }
    }
}
struct MenuLongScreen: View {
    @State private var row = 3
    var body: some View {
        VStack { Color.yellow.frame(height: 160); Menu("Long") { ForEach(0..<30) { i in Button("Row \(i)") {} } }; Spacer(); Picker("Row", selection: $row) { ForEach(0..<30) { Text("Row \($0)").tag($0) } }; Color.teal.frame(height: 100) }
    }
}
/// A row that shows what a swipe leads to.
struct SwipeScreen: View {
    var body: some View {
        List {
            ForEach(0..<4) { i in
                // As high as a row is, as two lines, and a little higher than one.
                VStack(alignment: .leading) { Text("Row \(i)"); if i == 2 { Text("Two lines high").font(.footnote) } }.frame(height: i == 3 ? 30 : nil)
                    .swipeActions(edge: .trailing) { Button("Delete", systemImage: "trash", role: .destructive) {}; Button("Flag") {}.tint(.orange) }
                    .swipeActions(edge: .leading) { Button { } label: { Label("Pin", systemImage: "pin") }.tint(.blue) }
            }
            Text("High").frame(height: 100).swipeActions { Button("Delete", systemImage: "trash", role: .destructive) {}; Button("Flag for later", systemImage: "flag") {}.tint(.orange) }
            Text("Others").swipeActions(allowsFullSwipe: false) { Button("Later") {}; Button { } label: { Image(systemName: "star") }.tint(.yellow) }
        }
    }
}
/// Buttons at the sides that are a picture, a picture with words, or words alone.
struct SwipesScreen: View {
    private func trash(_ a: Bool, _ b: Bool) -> some View { Button(role: .destructive) { } label: { if a && b { Label("Delete", systemImage: "trash") } else if a { Image(systemName: "trash") } else { Text("Delete") } } }
    private func flag(_ a: Bool, _ b: Bool) -> some View { Button { } label: { if a && b { Label("Flag", systemImage: "flag") } else if a { Image(systemName: "flag") } else { Text("Flag") } }.tint(.orange) }
    var body: some View {
        List {
            Text("Pictures").swipeActions { trash(true, false); flag(true, false) }.swipeActions(edge: .leading) { flag(false, true) }
            Text("Both").swipeActions { trash(true, true); flag(true, true) }.swipeActions(edge: .leading) { flag(true, false) }
            Text("Both and a picture").swipeActions { trash(true, true); flag(true, false) }.swipeActions(edge: .leading) { flag(true, true).labelStyle(.iconOnly) }
            Text("Words").swipeActions { trash(false, true); flag(false, true) }.swipeActions(edge: .leading) { flag(true, true).labelStyle(.titleOnly) }
            Text("High with pictures").frame(height: 100).swipeActions { trash(true, false); flag(true, false) }
            Text("High with words").frame(height: 100).swipeActions { trash(false, true); flag(false, true) }
        }
    }
}
/// The search field while one types, and one that is always there.
struct SearchOnScreen: View {
    @State private var words = "Row 1"
    @State private var on = false
    let drawer: Bool
    var body: some View {
        NavigationStack {
            List(0..<30) { Text("Row \($0)") }.navigationTitle("Search")
                .searchable(text: $words, isPresented: $on, placement: drawer ? .navigationBarDrawer(displayMode: .always) : .automatic, prompt: "Find a row")
        }
        .onAppear { if !drawer { on = true } else { words = "" } }
    }
}
/// UIKit's bars as an app uses them.
struct UIKitBarsScreen: UIViewControllerRepresentable {
    let kind: Int
    final class Page: UIViewController {
        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .systemBackground
            let s = UIScrollView(frame: view.bounds)
            s.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            s.contentSize = CGSize(width: 402, height: 1200)
            for i in 0..<12 { let v = UIView(frame: CGRect(x: 0, y: CGFloat(i) * 100, width: 402, height: 50)); v.backgroundColor = i % 2 == 0 ? .systemTeal : .systemYellow; s.addSubview(v) }
            view.addSubview(s)
        }
    }
    func makeUIViewController(context: Context) -> UINavigationController {
        let a = Page(), b = Page(), n = UINavigationController(rootViewController: a)
        a.title = "First"
        b.title = "Second"
        switch kind {
        case 0:
            n.navigationBar.prefersLargeTitles = true
            a.navigationItem.rightBarButtonItems = [UIBarButtonItem(barButtonSystemItem: .done, target: nil, action: nil), UIBarButtonItem(image: UIImage(systemName: "star"), style: .plain, target: nil, action: nil)]
        case 1:
            n.pushViewController(b, animated: false)
            b.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .plain, target: nil, action: nil)
            b.navigationItem.rightBarButtonItem?.isEnabled = false
        default:
            n.isToolbarHidden = false
            a.toolbarItems = [UIBarButtonItem(barButtonSystemItem: .action, target: nil, action: nil), .flexibleSpace(), UIBarButtonItem(title: "Select", style: .plain, target: nil, action: nil), .flexibleSpace(), UIBarButtonItem(barButtonSystemItem: .trash, target: nil, action: nil)]
        }
        return n
    }
    func updateUIViewController(_ c: UINavigationController, context: Context) {}
}
/// A button of UIKit with a menu.
struct UIMenuScreen: View {
    var body: some View {
        VStack(spacing: 30) {
            Color.yellow.frame(height: 100)
            Hosted<UIButton> {
                let b = UIButton(type: .system)
                b.setTitle("Choose", for: .normal)
                b.showsMenuAsPrimaryAction = true
                b.menu = UIMenu(title: "What to do", children: [
                    UIAction(title: "Copy", image: UIImage(systemName: "doc.on.doc")) { _ in }, UIAction(title: "On", state: .on) { _ in },
                    UIMenu(options: .displayInline, children: [UIAction(title: "Off", attributes: .disabled) { _ in }, UIAction(title: "Delete", subtitle: "For ever", attributes: .destructive) { _ in }]),
                    UIMenu(title: "Inside", children: [UIAction(title: "One") { _ in }]),
                ])
                return b
            }.fixedSize()
            Color.teal.frame(height: 200)
            Spacer()
        }
    }
}
/// The keys over colours, to see what they let through.
struct KeysOverScreen: View {
    @State private var words = ""
    @FocusState private var here: Bool
    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) { Color.white.frame(height: 480); HStack(spacing: 0) { Color.red; Color.white; Color.blue; Color.black; Color.green; Color.yellow } }.ignoresSafeArea(.keyboard).ignoresSafeArea()
            TextField("Name", text: $words).textFieldStyle(.roundedBorder).focused($here).padding()
        }
        .onAppear { here = true }
    }
}
