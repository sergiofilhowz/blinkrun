import AVFoundation
import SwiftUI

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
