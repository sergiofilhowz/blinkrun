import AVFoundation
import SwiftUI
import WebKit

/// What an app and the phone ask, for the tests of the interface.
struct AskingView: View {
    @State private var heard = "nothing"
    @State private var count = 0
    @State private var asks = false
    @State private var name = ""
    @Environment(\.scenePhase) private var phase

    var body: some View {
        VStack(spacing: 20) {
            Text("Heard \(heard)").accessibilityIdentifier("heard")
            Text("Counted \(count)").accessibilityIdentifier("count")
            Text(phase == .active ? "Active" : "Not active").accessibilityIdentifier("phase")
            TextField("Name", text: $name).accessibilityIdentifier("name").padding(.horizontal, 40)
            Button("Count") { count += 1 }
            Button("Ask") { asks = true }
            Button("Camera") { AVCaptureDevice.requestAccess(for: .video) { yes in Task { @MainActor in heard = yes ? "camera" : "no camera" } } }
            Button("Post") { CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName("dev.blinkrun.example.posted" as CFString), nil, nil, true) }
        }
        .alert("Sure?", isPresented: $asks) {
            Button("Yes") { heard = "yes" }
            Button("No", role: .cancel) { heard = "no" }
        }
    }
}

/// What comes over a screen: a menu, a sheet and a cover.
/// Rows of both kinds in what scrolls: a test finds one thing around each.
struct RollingView: View {
    var body: some View {
        VStack {
            ScrollView { VStack(spacing: 0) { ForEach(0..<9) { Text("plain \($0)").frame(maxWidth: .infinity).frame(height: 50) } } }.frame(height: 200).accessibilityIdentifier("plain")
            ScrollView { LazyVStack(spacing: 0) { ForEach(0..<9) { Text("lazy \($0)").frame(height: 50) } } }.frame(height: 200).accessibilityIdentifier("lazy")
            ScrollView(.horizontal) { Color.orange.frame(width: 900, height: 40) }.frame(height: 40).accessibilityIdentifier("silent")
        }
    }
}
/// Lazy stacks and a group that an app says something of
struct SaidView: View {
    var body: some View {
        VStack {
            ScrollView { Text("rolls") }.frame(height: 100).accessibilityIdentifier("plain")
            LazyVGrid(columns: [GridItem(.fixed(60)), GridItem(.fixed(60))], spacing: 0) { ForEach(0..<4) { Text("cell \($0)").frame(height: 20) } }.accessibilityLabel("cells").accessibilityIdentifier("grid")
            LazyVStack(spacing: 0) { ForEach(0..<2) { Text("all \($0)") } }.accessibilityElement(children: .combine).accessibilityIdentifier("combined")
            LazyVStack(spacing: 0) { ForEach(0..<2) { Text("gone \($0)") } }.accessibilityHidden(true).accessibilityIdentifier("gone")
            VStack(spacing: 0) { Text("head"); Text("foot") }.accessibilityElement(children: .contain).accessibilityLabel("both").accessibilityIdentifier("group")
        }
    }
}
struct OverView: View {
    @State private var sheet = false
    @State private var cover = false
    @State private var low = false
    @State private var pressed = 0
    var body: some View {
        VStack(spacing: 20) {
            Text("Behind it")
            Button("Below") { pressed += 1 }.accessibilityValue("\(pressed)")
            Menu("Menu") { Button("One") {}; Button("Two") {} }
            Button("Sheet") { sheet = true }
            Button("Cover") { cover = true }
            Button("Low") { low = true }
        }
        .sheet(isPresented: $low) { Text("On the low one").presentationDetents([.medium, .large]).presentationBackgroundInteraction(.enabled) }
        .sheet(isPresented: $sheet) { VStack(spacing: 60) { Text("On the sheet"); Button("Away") { sheet = false } } }
        .fullScreenCover(isPresented: $cover) { Text("On the cover") }
    }
}

/// A little of much that has views of the system's own around it: rows with a header, bars, tabs, and what comes over them.
struct TreeView: View {
    @State private var sheet = false
    @State private var balloon = false
    @State private var asks = false
    var body: some View {
        TabView {
            Tab("Rows", systemImage: "star") {
                NavigationStack {
                    List {
                        Section("Some") { Text("One"); Text("Two") }
                        Button("Three") {}
                    }
                    .navigationTitle("Tree")
                    .toolbar { Button("Add", systemImage: "plus") {} }
                }
            }
            Tab("Ways", systemImage: "heart") {
                VStack(spacing: 30) {
                    Button("Sheet") { sheet = true }.sheet(isPresented: $sheet) { Text("On the sheet") }
                    Button("Balloon") { balloon = true }.popover(isPresented: $balloon) { Text("In the balloon").padding().presentationCompactAdaptation(.popover) }
                    Button("Ask") { asks = true }.alert("Sure?", isPresented: $asks) { Button("Yes") {} }
                    Menu("Menu") { Button("In it") {} }
                }
            }
        }
    }
}
/// Rows with buttons at their sides, each as wide as the widest of its side
struct SwipedView: View {
    @State private var told = "nothing"
    var body: some View {
        List(0..<3) { n in
            Text("Row \(n)")
                .swipeActions { Button("Own") { told = "own \(n)" }; Button("Go") { told = "go \(n)" } }
                .swipeActions(edge: .leading) { Button("Go") { told = "first \(n)" } }
        }
        Text(told).accessibilityIdentifier("told")
    }
}

/// Rows while a list is edited, which can be taken away, carried elsewhere, both or neither
struct SignsView: View {
    @State private var all = ["A", "B"]
    @State private var text = ""
    var body: some View {
        TabView {
            Tab("List", systemImage: "star") {
                NavigationStack {
                    List {
                        ForEach(all, id: \.self) { Text($0) }.onDelete { all.remove(atOffsets: $0) }.onMove { all.move(fromOffsets: $0, toOffset: $1) }
                        ForEach(["C"], id: \.self) { Text($0) }.onDelete { _ in }
                        ForEach(["D"], id: \.self) { Text($0) }.onMove { _, _ in }
                        Text("E")
                    }.searchable(text: $text).environment(\.editMode, .constant(.active))
                }
            }
            Tab("Other", systemImage: "heart") { Text("Nothing") }
        }
    }
}

/// The same, after something else
struct LaterView: View {
    @State private var on = false
    var body: some View { if on { TreeView() } else { Button("Show") { on = true } } }
}

/// What is made of many things: a month to pick a day from, a wheel, a box, and rows that say what lies under and between them.
struct MadeView: View {
    let rows: Bool
    @State private var day = Calendar.current.date(from: DateComponents(year: 2027, month: 2, day: 16))!
    @State private var one = 1
    var body: some View {
        if rows {
            List {
                Group {
                    Group { Text("A"); Text("B").listRowSeparator(.visible); Text("C") }.listRowSeparator(.hidden)
                    Text("None").listRowBackground(nil as Color?)
                    Text("Red").listRowBackground(Color.red)
                }.listRowBackground(Color.yellow)
                Color.blue
            }.listStyle(.plain)
        } else {
            VStack {
                DatePicker("Day", selection: $day, displayedComponents: .date).datePickerStyle(.graphical)
                GroupBox("Box") { Text("Inside") }
                Picker("Wheel", selection: $one) { ForEach(0..<7) { Text("No \($0)") } }.pickerStyle(.wheel)
            }
        }
    }
}

/// Something to scroll, and somewhere to go from it.
struct RowsView: View {
    var body: some View {
        NavigationStack {
            List(0..<200) { n in NavigationLink("Row \(n)", value: n) }
                .navigationTitle("Rows")
                .navigationDestination(for: Int.self) { Text("This is \($0)").navigationTitle("One row") }
        }
    }
}

/// Some things that are hard to use for who can't see or touch well, each beside one that isn't.
struct AuditedView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController {
        let c = UIViewController()
        c.view.backgroundColor = .white
        func put(_ v: UIView, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { v.frame = CGRect(x: 20, y: y, width: w, height: h); c.view.addSubview(v) }
        func label(_ t: String, _ white: CGFloat = 0, follows: Bool = true) -> UILabel {
            let l = UILabel()
            (l.text, l.font, l.textColor, l.adjustsFontForContentSizeCategory) = (t, .preferredFont(forTextStyle: .body), UIColor(white: white, alpha: 1), follows)
            return l
        }
        func button(_ t: String) -> UIButton { let b = UIButton(type: .custom); b.backgroundColor = .black; b.accessibilityLabel = t; return b }
        put(label("Dark enough", 0.4), 70, 360, 70)
        put(label("Nearly", 0.5), 150, 360, 70)
        put(label("Too light", 0.6), 230, 360, 70)
        put(label("No room for more"), 310, 150, 24)
        put(label("Stays", follows: false), 350, 360, 70)
        put(button("Large"), 430, 44, 44)
        put(button("Small"), 490, 16, 16)
        put(button("photo.png"), 520, 44, 44)
        return c
    }
    func updateUIViewController(_ c: UIViewController, context: Context) {}
}
/// Names and words that an audit finds fault with, and those with which it doesn't
struct NamedView: View {
    var body: some View {
        VStack {
            Button("Save button") {}
            Button("button 48") {}
            Text("IMG_1234")
            Text(verbatim: "www.apple.com")
            Text("a picture.png")
            Text("ic_close")
            Color.red.frame(width: 40, height: 40).accessibilityElement()
            Color.green.frame(width: 16, height: 16).accessibilityElement().accessibilityLabel("Dot")
            Button("Tiny") {}.frame(width: 16, height: 16).clipped()
            Grown()
        }
    }
    /// Rows that are as high as their words
    private struct Grown: UIViewControllerRepresentable {
        final class Rows: UITableViewController {
            override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 2 }
            override func tableView(_ t: UITableView, cellForRowAt p: IndexPath) -> UITableViewCell {
                let c = UITableViewCell(style: .default, reuseIdentifier: nil)
                var words = c.defaultContentConfiguration()
                words.text = "Row \(p.row)"
                c.contentConfiguration = words
                return c
            }
        }
        func makeUIViewController(context: Context) -> UIViewController { Rows(style: .plain) }
        func updateUIViewController(_ c: UIViewController, context: Context) {}
    }
}
/// A page whose words the phone's own bar finds
struct FindingView: View {
    @State private var page = WebPage()
    @State private var finds = false
    var body: some View {
        NavigationStack {
            WebView(page)
                .findNavigator(isPresented: $finds)
                .navigationTitle("Finding")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button(finds ? "Finding" : "Find") { finds.toggle() } }
        }
        .task { page.load(html: "<meta name=viewport content='width=device-width'><body style='font: 20px -apple-system'><p>A fox and another fox</p><p>Nobody else</p><p style='margin-top: 900px'>The last <b>fo</b>x</p>", baseURL: URL(string: "about:blank")!) }
    }
}

/// A page with a form, and another behind a link.
struct PageView: UIViewRepresentable {
    final class Pages: NSObject, WKURLSchemeHandler, WKUIDelegate {
        func webView(_ web: WKWebView, start task: any WKURLSchemeTask) {
            if task.request.url!.pathExtension == "mp4" {
                let film = SmallFilm.bytes(heard: true)
                task.didReceive(HTTPURLResponse(url: task.request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "video/mp4", "Content-Length": "\(film.count)"])!)
                task.didReceive(film)
                return task.didFinish()
            }
            task.didReceive(URLResponse(url: task.request.url!, mimeType: "text/html", expectedContentLength: -1, textEncodingName: "utf-8"))
            let isLast = task.request.url!.path == "/last"
            task.didReceive(Data((isLast ? "<title>Last</title><p>The last page</p>" : "<title>Other</title><p>Another page</p><p><a href=last>On</a></p><p><button onclick=\"navigator.clipboard.writeText('from a script').then(() => said.textContent = 'written')\">Write</button></p><p id=said></p><p><input aria-label=Field></p>").utf8))
            task.didFinish()
        }
        func webView(_ web: WKWebView, stop task: any WKURLSchemeTask) {}
        // The app's own menu of a link
        private func say(_ t: String, _ web: WKWebView) { web.evaluateJavaScript("said.textContent += ' \(t)'") { _, _ in } }
        func webView(_ web: WKWebView, contextMenuConfigurationForElement e: WKContextMenuElementInfo, completionHandler: @escaping @MainActor (UIContextMenuConfiguration?) -> Void) {
            guard e.linkURL?.path == "/last" else { return completionHandler(nil) }
            completionHandler(UIContextMenuConfiguration { usual in UIMenu(children: [UIAction(title: "Ours of \(usual.count > 0)") { [weak self] _ in self?.say("ours", web) }]) })
        }
        /// What was copied, if it is a picture
        func hears(_ web: WKWebView) {
            NotificationCenter.default.addObserver(forName: UIPasteboard.changedNotification, object: nil, queue: .main) { [weak self, weak web] _ in
                MainActor.assumeIsolated { if let web, let i = UIPasteboard.general.image { self?.say("\(Int(i.size.width * i.scale)) by \(Int(i.size.height * i.scale))", web) } }
            }
        }
        func webView(_ web: WKWebView, contextMenuWillPresentForElement e: WKContextMenuElementInfo) { say("comes", web) }
        func webView(_ web: WKWebView, contextMenuDidEndForElement e: WKContextMenuElementInfo) { say("ends", web) }
    }
    func makeCoordinator() -> Pages { Pages() }
    func makeUIView(context: Context) -> WKWebView {
        let c = WKWebViewConfiguration()
        c.setURLSchemeHandler(context.coordinator, forURLScheme: "pages")
        c.allowsInlineMediaPlayback = UserDefaults.standard.bool(forKey: "inline")
        c.preferences.isElementFullscreenEnabled = true
        let web = WKWebView(frame: .zero, configuration: c)
        web.allowsBackForwardNavigationGestures = true
        web.uiDelegate = context.coordinator
        context.coordinator.hears(web)
        web.loadHTMLString(["parts": Self.parts, "choices": Self.choices, "holds": Self.holds, "films": Self.films, "keys": Self.keys, "turned": Self.turned][UserDefaults.standard.string(forKey: "page") ?? ""] ?? Self.form, baseURL: URL(string: "pages://app/"))
        return web
    }
    func updateUIView(_ web: WKWebView, context: Context) {}
    /// What scrolls by itself, and what keeps the fingers
    private static let parts = """
        <title>Parts</title><meta name=viewport content="width=device-width">
        <p><span id=list>0</span> <span id=row>0</span> <span id=page>0</span> <span id=pad>none</span></p>
        <div style="overflow: auto; height: 200px" onscroll="list.textContent = 'list ' + (scrollTop > 0)" id=box></div>
        <div style="overflow: auto; white-space: nowrap" onscroll="row.textContent = 'row ' + (scrollLeft > 0)">Wide <span style="display: inline-block; width: 1000px"></span></div>
        <div style="touch-action: none; height: 100px" onpointermove="pad.textContent = 'moved'">Pad</div>
        <div style="height: 100px" id=kept>Kept</div>
        <div style="height: 1000px">Plain</div>
        <script>
        for (let i = 0; i < 40; i++) box.insertAdjacentHTML('beforeend', `<p onclick="this.textContent = 'Chosen'">Row ${i}</p>`)
        kept.addEventListener('touchmove', e => e.preventDefault(), { passive: false })
        onscroll = () => page.textContent = 'page ' + (scrollY > 0)
        </script>
        """
    /// What the phone shows for a page
    private static let choices = """
        <title>Choices</title><meta name=viewport content="width=device-width">
        <p>Choices</p><p id=said>nothing</p>
        <select aria-label=Fruit id=fruit><option>Apple<option disabled>Pear<optgroup label=Small><option>Cherry<option>Plum</optgroup></select>
        <select aria-label=Many id=many multiple size=1><option>One<option>Two<option>Three</select>
        <p><input type=date aria-label=Day id=day value=2027-03-05></p><p><input type=file aria-label=File id=file accept="text/plain"></p>
        <script>
        for (const e of [fruit, many, day, file]) for (const k of ['input', 'change', 'blur'])
          e.addEventListener(k, () => said.textContent = (said.textContent == 'nothing' ? '' : said.textContent + ' ') + e.id + ' ' + k + (k == 'change' ? ' ' + [...(e.selectedOptions ?? [e])].map(o => o.value) : ''))
        </script>
        """
    /// Fields where the phone's keys come, one of them with small letters, and what the page hears of the keys
    private static let keys = """
        <title>Keys</title><meta name=viewport content="width=device-width"><body style="font: 17px -apple-system">
        <p style="position: fixed; top: 60px" id=said>whole</p>
        <p style="margin-top: 650px"><input aria-label=Low style="font: 17px -apple-system"></p>
        <p><input aria-label=Small style="font: 10px -apple-system"></p>
        <p><iframe height=40 srcdoc="<input aria-label=Inner style='font: 17px -apple-system'>"></iframe></p>
        <div contenteditable role=textbox aria-label=Grows style="font: 20px -apple-system">text</div>
        <script>
        // Its window stays as it is.
        const tell = () => said.textContent = (visualViewport.height * visualViewport.scale < innerHeight - 200 ? 'less' : 'whole') + (visualViewport.scale > 1 ? ' and larger' : '')
        visualViewport.onresize = tell
        tell()
        </script>
        """
    /// What a page knows of the phone: its screen is as high as ever, however it is held.
    private static let turned = """
        <title>Turned</title><meta name=viewport content="width=device-width"><p id=said>begins</p>
        <script>
        const tell = () => said.textContent = [window.orientation, screen.width + ' x ' + screen.height, innerWidth > innerHeight ? 'wide' : 'high', visualViewport.width == innerWidth, heard.join(', ')].join('; '), heard = []
        for (const n of ['orientationchange', 'resize']) addEventListener(n, () => { heard.push(n); setTimeout(tell, 50) })
        visualViewport.onresize = () => { heard.push('visual'); setTimeout(tell, 50) }
        onload = () => setTimeout(tell, 200)
        </script>
        """
    /// What a finger that stays finds
    private static let holds = """
        <title>Holds</title><meta name=viewport content="width=device-width">
        <p id=said>said</p>
        <p><a href="pages://app/other">Theirs</a></p><p><a href="pages://app/last">Ours</a></p>
        <p style="-webkit-touch-callout: none; -webkit-user-select: none"><a href="pages://app/last" onclick="event.preventDefault(); tell('kept')">Kept</a></p>
        <p id=words onclick="tell('words')" style="font-size: 30px">word</p>
        <p><input aria-label=Field id=field></p>
        <p><img alt=Blue width=120 src="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACgAAAAUAQMAAADFiO34AAAAA1BMVEUAAP+KeNJXAAAADElEQVR42mNgGBgAAAB4AAE1M26kAAAAAElFTkSuQmCC"></p>
        <iframe height=100 srcdoc="<img alt=Inner width=80 src='data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACgAAAAUAQMAAADFiO34AAAAA1BMVEUAAP+KeNJXAAAADElEQVR42mNgGBgAAAB4AAE1M26kAAAAAElFTkSuQmCC'>"></iframe>
        <script>
        const tell = t => said.textContent += ' ' + t
        document.addEventListener('copy', () => tell('copy'))
        </script>
        """
    /// What plays, and what fills the screen
    private static let films = """
        <title>Films</title><meta name=viewport content="width=device-width">
        <p id=said>said</p>
        <video id=film aria-label=Film src="pages://app/small.mp4" controls playsinline loop style="width: 100%"></video>
        <div id=piece style="background: teal; color: white"><p>A part</p><button onclick="piece.requestFullscreen()">Fill</button></div>
        <script>
        const tell = t => said.textContent += ' ' + t
        for (const n of ['play', 'pause', 'webkitbeginfullscreen', 'webkitendfullscreen', 'fullscreenchange']) document.addEventListener(n, e => tell(n == 'fullscreenchange' ? 'filled ' + !!document.fullscreenElement : n.replace('webkit', '')), true)
        </script>
        """
    private static let form = """
        <title>Form</title><meta name=viewport content="width=device-width">
        <h1>Who are you?</h1>
        <p><input id=name aria-label=Name placeholder=Anybody></p>
        <p><input type=password aria-label=Secret></p>
        <p><label><input type=checkbox id=agree> I agree</label></p>
        <p><button id=send onclick="said.textContent = `${nobody.value || 'nobody'} ${agree.checked}`">Send</button> <span id=said>not said</span></p>
        <p>More <a href="pages://app/other">about it</a></p>
        <div style="height: 2000px"></div>
        <button onclick="this.textContent = 'Found'">Far below</button>
        <script>const nobody = document.getElementById('name')</script>
        """
}

/// Bars and menus whose parts have names of the app's own
struct ItemsView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UINavigationController {
        let c = UIViewController(), heard = UILabel(frame: CGRect(x: 20, y: 400, width: 300, height: 30))
        c.view.backgroundColor = .systemBackground
        (heard.text, heard.accessibilityIdentifier) = ("nothing", "heard")
        c.view.addSubview(heard)
        func act(_ n: String) -> UIAction { let a = UIAction(title: n) { _ in heard.text = n }; a.accessibilityIdentifier = "menu." + n.lowercased(); return a }
        let more = UIBarButtonItem(image: UIImage(systemName: "ellipsis"), menu: UIMenu(children: [act("Copy"), act("Delete")]))
        more.accessibilityIdentifier = "more"
        let star = UIBarButtonItem(image: UIImage(systemName: "star"), primaryAction: UIAction { _ in
            let q = UIAlertController(title: "Sure?", message: nil, preferredStyle: .alert), yes = UIAlertAction(title: "Yes", style: .default) { _ in heard.text = "yes" }
            yes.accessibilityIdentifier = "sure.yes"
            q.addAction(yes)
            c.present(q, animated: true)
        })
        star.accessibilityLabel = "Keep"
        c.navigationItem.rightBarButtonItems = [more, star]
        return UINavigationController(rootViewController: c)
    }
    func updateUIViewController(_ c: UINavigationController, context: Context) {}
}
/// What a finger beside it still takes hold of, and what of a bar it doesn't
struct ReachView: View {
    @State private var told = "-"
    @State private var n = 0
    @State private var text = ""
    private func say(_ s: String) { n += 1; told = "\(s) \(n)" }
    var body: some View {
        NavigationStack {
            VStack(spacing: 72) {
                Text(told).accessibilityIdentifier("told")
                Button("Small") { say("Small") }
                VStack(spacing: 16) { Button("Upper") { say("Upper") }; Button("Lower") { say("Lower") } }
                Text("Words").onTapGesture { say("Words") }
                HStack { Spacer(); Button("Inner") { say("Inner") }; Spacer() }.frame(height: 120).contentShape(Rectangle()).onTapGesture { say("Row") }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .navigationTitle("Reach")
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Left") { say("Left") } } }
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always))
        }
    }
}
