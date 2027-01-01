import AVFoundation
import SwiftUI
import WebKit

/// What an app and the phone ask, for the tests of the interface.
struct AskingView: View {
    @State private var heard = "nothing"
    @State private var count = 0
    @State private var asks = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        VStack(spacing: 20) {
            Text("Heard \(heard)").accessibilityIdentifier("heard")
            Text("Counted \(count)").accessibilityIdentifier("count")
            Text(phase == .active ? "Active" : "Not active").accessibilityIdentifier("phase")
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

/// A page with a form, and another behind a link.
struct PageView: UIViewRepresentable {
    final class Pages: NSObject, WKURLSchemeHandler {
        func webView(_ web: WKWebView, start task: any WKURLSchemeTask) {
            task.didReceive(URLResponse(url: task.request.url!, mimeType: "text/html", expectedContentLength: -1, textEncodingName: "utf-8"))
            task.didReceive(Data("<title>Other</title><p>Another page</p>".utf8))
            task.didFinish()
        }
        func webView(_ web: WKWebView, stop task: any WKURLSchemeTask) {}
    }
    func makeCoordinator() -> Pages { Pages() }
    func makeUIView(context: Context) -> WKWebView {
        let c = WKWebViewConfiguration()
        c.setURLSchemeHandler(context.coordinator, forURLScheme: "pages")
        let web = WKWebView(frame: .zero, configuration: c)
        web.loadHTMLString("""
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
        """, baseURL: nil)
        return web
    }
    func updateUIView(_ web: WKWebView, context: Context) {}
}
