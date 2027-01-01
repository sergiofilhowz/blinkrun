import AVFoundation
import SwiftUI
import UIKit
import UserNotifications
import os

@main struct ProbeApp: App { var body: some Scene { WindowGroup { Root() } } }

struct Root: View {
    private let screen = UserDefaults.standard.string(forKey: "screen") ?? "home"
    var body: some View {
        switch screen {
        case "audit": Kit(make: AuditController.init).ignoresSafeArea()
        case "words": Words()
        case "list": List(0..<200, id: \.self) { Text("Row \($0)") }
        default: Home()
        }
    }
}
struct Kit: UIViewControllerRepresentable {
    let make: () -> UIViewController
    func makeUIViewController(context: Context) -> UIViewController { make() }
    func updateUIViewController(_ c: UIViewController, context: Context) {}
}
let signs = OSSignposter(subsystem: "dev.blinkrun.probe", category: "work")

struct Home: View {
    @State private var said = 0
    @State private var name = ""
    @State private var grown = false
    @State private var heard = "nothing"
    @State private var gone = false
    private func alert(after: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + after) {
            let a = UIAlertController(title: "Interrupted", message: "By the app itself", preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "No", style: .cancel) { _ in heard = "no" })
            a.addAction(UIAlertAction(title: "Yes", style: .default) { _ in heard = "yes" })
            (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow?.rootViewController?.present(a, animated: true)
        }
    }
    var body: some View {
        VStack(spacing: 12) {
            Text("Said \(said)").accessibilityIdentifier("said")
            Text("Heard \(heard)").accessibilityIdentifier("heard")
            Button("Say") { let s = signs.beginInterval("say"); said += 1; signs.endInterval("say", s) }
            Button("Later") { alert(after: 1) }
            Button("Notify") { Task { heard = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])) == true ? "granted" : "refused" } }
            Button("Camera") { AVCaptureDevice.requestAccess(for: .video) { ok in DispatchQueue.main.async { heard = ok ? "camera" : "no camera" } } }
            Button("Microphone") { AVAudioApplication.requestRecordPermission { ok in DispatchQueue.main.async { heard = ok ? "microphone" : "no microphone" } } }
            Button("Grow") { DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { grown = true } }
            if grown { Button("Grown") { heard = "grown" } }
            if !gone { Button("Go") { DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { gone = true } } }
            Button("Off") {}.disabled(true)
            Button("Crash") { fatalError("on purpose") }
            TextField("Name", text: $name).textFieldStyle(.roundedBorder).accessibilityIdentifier("name")
            Toggle("Light", isOn: .constant(true))
        }
        .padding()
        .onOpenURL { heard = $0.absoluteString }
    }
}

/// What ordinary screens have: for what an audit says of them.
struct Words: View {
    @State private var on = true
    @State private var name = ""
    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    Text("A title")
                    Text("A second line").foregroundStyle(.secondary)
                    Text("A caption").font(.caption).foregroundStyle(.tertiary)
                    Toggle("On", isOn: $on)
                    TextField("Name", text: $name)
                }
                Section("Things") {
                    Button("Do it") {}
                    Image(systemName: "star")
                    Button { } label: { Image(systemName: "trash") }
                    Text("Fixed").font(.system(size: 17))
                    Text("A long line that has no room on a phone of this size at all, I think").lineLimit(1)
                    HStack { Text("Small").font(.system(size: 9)); Button("x") {}.buttonStyle(.plain) }
                }
            }
            .navigationTitle("Words")
            .toolbar { Button("Edit") {} }
        }
    }
}

/// One thing beside the other, each with something that an audit may not like.
final class AuditController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        var y: CGFloat = 70
        // Places where a finger goes, smaller and smaller
        var x: CGFloat = 10
        for size in [10, 16, 20, 24, 28, 30, 32, 36, 40, 43, 44] as [CGFloat] {
            if x + size + 24 > 390 { x = 10; y += 60 }
            let b = UIButton(type: .custom)
            b.frame = CGRect(x: x, y: y, width: size, height: size)
            b.backgroundColor = .black
            b.accessibilityLabel = "Square \(Int(size))"
            view.addSubview(b)
            x += size + 24
        }
        y += 60; x = 10
        for (w, h) in [(100, 20), (100, 30), (100, 40), (20, 60)] as [(CGFloat, CGFloat)] {
            let b = UIButton(type: .custom)
            b.frame = CGRect(x: x, y: y, width: w, height: h)
            b.backgroundColor = .black
            b.accessibilityLabel = "Room \(Int(w)) by \(Int(h))"
            view.addSubview(b)
            x += w + 12
        }
        // Greys on white, in letters of 17 and of 24
        y += 74; x = 10
        func label(_ t: String, _ font: UIFont, _ r: CGRect, _ c: UIColor = .black) -> UILabel { let l = UILabel(frame: r); (l.text, l.font, l.textColor, l.adjustsFontForContentSizeCategory) = (t, font, c, true); view.addSubview(l); return l }
        for (row, font) in [UIFont.preferredFont(forTextStyle: .body), .preferredFont(forTextStyle: .title1)].enumerated() {
            x = 10
            for white in [0.0, 0.40, 0.45, 0.46, 0.50, 0.55, 0.60, 0.65, 0.75] {
                _ = label("\(Int(white * 100))", font, CGRect(x: x, y: y, width: 40, height: 34), UIColor(white: white, alpha: 1)).accessibilityLabel = "Grey \(Int(white * 100)) \(row)"
                x += 42
            }
            y += 40
        }
        // Words for somebody who listens
        x = 10
        for (i, words) in [nil, "", "button_icon", "image.png", "icon", "IMG_1234.JPG", "x"].enumerated() {
            let b = UIButton(type: .custom)
            b.frame = CGRect(x: x, y: y, width: 46, height: 46)
            b.backgroundColor = .darkGray
            b.accessibilityIdentifier = "words \(i)"
            b.accessibilityLabel = words
            view.addSubview(b)
            x += 54
        }
        y += 56; x = 10
        for (i, words) in [nil, "", "picture_of_it", "image.png", "A cat"].enumerated() {
            let v = UIImageView(frame: CGRect(x: x, y: y, width: 46, height: 46))
            v.image = UIImage(systemName: "circle")
            v.isAccessibilityElement = true
            v.accessibilityIdentifier = "picture \(i)"
            v.accessibilityLabel = words
            view.addSubview(v)
            x += 54
        }
        y += 56
        // Letters that don't grow, that don't follow, and that have no room
        label("Of a fixed size", .systemFont(ofSize: 17), CGRect(x: 10, y: y, width: 180, height: 30)).adjustsFontForContentSizeCategory = false
        label("That doesn't follow", .preferredFont(forTextStyle: .body), CGRect(x: 200, y: y, width: 190, height: 30)).adjustsFontForContentSizeCategory = false
        y += 34
        _ = label("Much too long for the place that it has here", .preferredFont(forTextStyle: .body), CGRect(x: 10, y: y, width: 120, height: 30))
        _ = label("Too low", .preferredFont(forTextStyle: .body), CGRect(x: 150, y: y, width: 100, height: 12))
        _ = label("With a limit", UIFontMetrics(forTextStyle: .body).scaledFont(for: .systemFont(ofSize: 17), maximumPointSize: 19), CGRect(x: 260, y: y, width: 130, height: 40))
        y += 44
        // Traits that don't go together, and words that nobody hears of
        let both = label("Link and button", .preferredFont(forTextStyle: .body), CGRect(x: 10, y: y, width: 140, height: 46))
        both.accessibilityTraits = [.button, .link]
        let tapped = label("Tapped", .preferredFont(forTextStyle: .body), CGRect(x: 160, y: y, width: 80, height: 46))
        tapped.isUserInteractionEnabled = true
        tapped.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(nothing)))
        let hidden = label("Not told", .preferredFont(forTextStyle: .body), CGRect(x: 250, y: y, width: 100, height: 46))
        hidden.isAccessibilityElement = false
        y += 50
        let drawn = Drawn(frame: CGRect(x: 10, y: y, width: 180, height: 40))
        drawn.backgroundColor = .white
        view.addSubview(drawn)
        let header = label("Header, static", .preferredFont(forTextStyle: .body), CGRect(x: 200, y: y, width: 160, height: 46))
        header.accessibilityTraits = [.header, .staticText, .image]
    }
    @objc private func nothing() {}
    private final class Drawn: UIView { override func draw(_ r: CGRect) { ("Drawn by hand" as NSString).draw(at: .zero, withAttributes: [.font: UIFont.systemFont(ofSize: 20)]) } }
}
