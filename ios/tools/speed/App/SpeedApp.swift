import SwiftUI
import UIKit

/// Screens that `ios/tools/speed.sh` measures, one at a time.
@main
struct SpeedApp: App {
    var body: some Scene { WindowGroup { screen } }

    @ViewBuilder private var screen: some View {
        switch ProcessInfo.processInfo.environment["SCREEN"] ?? "rows" {
        case "moves": MovesScreen()
        case "turns": TurnsScreen().ignoresSafeArea()
        case "buttons": ButtonsScreen()
        case "words": WordsScreen()
        case "type": TypeScreen()
        case "table": TableScreen().ignoresSafeArea()
        case "pinned": PinnedScreen()
        case "grid": GridScreen()
        default: RowsScreen()
        }
    }
}

/// A long list, to be scrolled; nobody touching it, it rests.
struct RowsScreen: View {
    private struct Row: Identifiable { let id: Int }
    private let rows = (0..<10_000).map(Row.init)

    var body: some View {
        NavigationStack {
            List(rows) { row in
                HStack {
                    Image(systemName: row.id % 3 == 0 ? "star.fill" : "folder").foregroundStyle(row.id % 3 == 0 ? .yellow : .blue)
                    VStack(alignment: .leading) {
                        Text("Row \(row.id)").font(.headline)
                        Text("What there is to say about number \(row.id)").font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(row.id * 7 % 100) %").monospacedDigit()
                }
            }
            .navigationTitle("Rows")
        }
    }
}

/// A stack of sections whose headers stay at the top
struct PinnedScreen: View {
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                ForEach(0..<1_000) { section in
                    Section {
                        ForEach(0..<10) { row in
                            Label("Row \(row) of \(section)", systemImage: row % 3 == 0 ? "star.fill" : "folder").padding(.vertical, 12)
                        }
                    } header: {
                        Text("Section \(section)").font(.headline).padding(6).frame(maxWidth: .infinity, alignment: .leading).background(.bar)
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

/// A grid of sections
struct GridScreen: View {
    private let columns = [GridItem(.adaptive(minimum: 90))]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(0..<500) { section in
                    Section {
                        ForEach(0..<20) { one in
                            VStack {
                                RoundedRectangle(cornerRadius: 12).fill(one % 3 == 0 ? .orange : .teal).frame(height: 60)
                                Text("\(section).\(one)").font(.caption)
                            }
                        }
                    } header: {
                        Text("Section \(section)").font(.title3).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

/// The list of `RowsScreen` in UIKit
struct TableScreen: UIViewControllerRepresentable {
    final class Table: UITableViewController {
        override func viewDidLoad() {
            super.viewDidLoad()
            tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        }
        override func tableView(_ t: UITableView, numberOfRowsInSection section: Int) -> Int { 10_000 }
        override func tableView(_ t: UITableView, cellForRowAt at: IndexPath) -> UITableViewCell {
            let cell = t.dequeueReusableCell(withIdentifier: "row", for: at)
            var content = cell.defaultContentConfiguration()
            (content.text, content.secondaryText, content.image) = ("Row \(at.row)", "What there is to say about number \(at.row)", UIImage(systemName: "folder"))
            cell.contentConfiguration = content
            return cell
        }
    }
    func makeUIViewController(context: Context) -> Table { Table() }
    func updateUIViewController(_ c: Table, context: Context) {}
}

/// A full screen of UIKit's and of the app's own views that turns dark, and light again, for ever.
struct TurnsScreen: UIViewControllerRepresentable {
    final class Chart: UIView {
        private let line = CALayer()
        override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; layer.addSublayer(line) }
        required init?(coder: NSCoder) { nil }
        override func layoutSubviews() {
            super.layoutSubviews()
            // At once: what is counted are turns, and not the pictures of a colour on its way.
            CATransaction.setDisableActions(true)
            line.frame = CGRect(x: 0, y: bounds.maxY - 1, width: bounds.width, height: 1)
            line.backgroundColor = UIColor.separator.cgColor
        }
        override func draw(_ r: CGRect) { UIColor.systemTeal.setFill(); UIBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 4), cornerRadius: 3).fill() }
    }
    final class Board: UIViewController {
        private var timer: Timer?
        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .systemBackground
            let all = UIStackView(arrangedSubviews: (0..<30).map { n in
                let words = UILabel(), more = UILabel(), chart = Chart(), sign = UIImageView(image: UIImage(systemName: n % 3 == 0 ? "star.fill" : "folder"))
                sign.contentMode = .scaleAspectFit
                words.text = "Row \(n)"
                (more.text, more.textColor, more.font) = ("number \(n * 7 % 100)", .secondaryLabel, .preferredFont(forTextStyle: .footnote))
                chart.widthAnchor.constraint(equalToConstant: 60).isActive = true
                let row = UIStackView(arrangedSubviews: [sign, words, more, chart])
                row.spacing = 8
                return row
            })
            (all.axis, all.distribution, all.frame, all.autoresizingMask) = (.vertical, .fillEqually, view.bounds, [.flexibleWidth, .flexibleHeight])
            view.addSubview(all)
            timer = .scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in MainActor.assumeIsolated { if let w = self?.view.window { w.overrideUserInterfaceStyle = w.overrideUserInterfaceStyle == .dark ? .light : .dark } } }
        }
    }
    func makeUIViewController(context: Context) -> Board { Board() }
    func updateUIViewController(_ c: Board, context: Context) {}
}

/// Something turns, something moves and something changes its colour, for ever.
struct MovesScreen: View {
    @State private var on = false

    var body: some View {
        VStack(spacing: 40) {
            Image(systemName: "gearshape.fill").font(.system(size: 80)).rotationEffect(.degrees(on ? 360 : 0))
            Circle().fill(on ? .red : .blue).frame(width: 60, height: 60).offset(x: on ? 120 : -120)
            RoundedRectangle(cornerRadius: 20).fill(Color.green.gradient).frame(width: on ? 300 : 100, height: 100).opacity(on ? 1 : 0.4)
            ProgressView()
            ForEach(0..<8) { Text("Line \($0) rests") }
        }
        .onAppear { withAnimation(.linear(duration: 2).repeatForever()) { on = true } }
    }
}

enum Words {
    static let said = ["the", "phone", "shows", "what", "nobody", "has", "written", "before", "and", "somebody", "reads", "it", "slowly", "under", "an", "old", "tree", "while", "rain", "falls"]
    /// The same each time, of so many words
    static func text(_ count: Int) -> String {
        var (out, n) = ("", 7)
        for i in 0..<count {
            n = (n &* 1_103_515_245 &+ 12345) & 0x7FFF_FFFF
            out += said[(n >> 8) % said.count]
            out += i % 90 == 89 ? ".\n\n" : " "
        }
        return out
    }
}

/// A text of 20,000 words, in pieces as an app would show a book
struct WordsScreen: View {
    private let text = Words.text(20_000)

    var body: some View { ScrollView { Text(text).padding() } }
}

/// A page of text that somebody writes at the end of
struct TypeScreen: View {
    @State private var text = Words.text(300)
    @FocusState private var writes: Bool

    var body: some View { TextEditor(text: $text).focused($writes).padding().onAppear { writes = true } }
}

/// What the tests of the interface press
struct ButtonsScreen: View {
    @State private var count = 0
    @State private var name = ""
    @State private var late = false

    var body: some View {
        NavigationStack {
            Form {
                Text("\(count)").accessibilityIdentifier("count")
                Button("More") { count += 1 }
                Button("Less") { count -= 1 }
                TextField("Name", text: $name)
                NavigationLink("Next page") { Text("Another page") }
                Button("Later") { Task { try? await Task.sleep(for: .milliseconds(700)); late = true } }
                if late { Text("Here it is") }
            }
            .navigationTitle("Buttons")
        }
    }
}
