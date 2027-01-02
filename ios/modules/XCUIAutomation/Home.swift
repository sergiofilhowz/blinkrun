import Foundation
import UIKit

// The phone's home screen, which a test finds in `com.apple.springboard` while the app under test isn't in front. Nobody draws it: what is there, and where, is
// that of Apple's simulator when it is new, with the app and its tests after the phone's own apps.

@MainActor enum Home {
    /// The one that is under a finger, since when
    private static var finger: (id: Int, at: CGPoint, since: TimeInterval)?
    /// What the app is called under its icon
    static var own: String {
        let b = Bundle(path: ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"] ?? "")
        return ["CFBundleDisplayName", "CFBundleName"].lazy.compactMap { b?.object(forInfoDictionaryKey: $0) as? String }.first { !$0.isEmpty } ?? b?.bundleURL.deletingPathExtension().lastPathComponent ?? ""
    }
    private static let folder = "Utilities"
    private static var apps: [String] { ["Fitness", "Watch", "Reminders", "Files", "Preview", folder, "Contacts", own] + (ProcessInfo.processInfo.environment["BLINKRUN_TESTS"].map { [$0 + "-Runner"] } ?? []) }

    /// All that a test finds there
    static func look() -> Seen {
        let whole = UIScreen.main.bounds, grid: [CGFloat] = [30.333, 122.667, 215.667, 308], middles: [CGFloat] = [62.2, 154.5, 247.5, 339.85], font = UIFont.systemFont(ofSize: 12, weight: .medium)
        var count = 0
        func one(_ t: XCUIElement.ElementType, _ r: CGRect, _ name: String = "", label: String = "", value: String? = nil, in kids: [Seen] = []) -> Seen {
            count += 1
            let s = Seen(0, count)
            (s.elementType, s.frame, s.identifier, s.label, s.value, s.kids) = (t, r, name, label, value, kids)
            for k in kids { k.up = s }
            return s
        }
        func icon(_ n: String, _ r: CGRect, label: String? = nil, value: String? = nil, in kids: [Seen] = []) -> Seen { one(.icon, r, n, label: label ?? n, value: value, in: kids) }
        func deep(_ n: Int, _ r: CGRect, _ kids: [Seen] = []) -> Seen { (0..<n).reduce(nil as Seen?) { in_, _ in one(.other, r, in: in_.map { [$0] } ?? kids) }! }
        /// Of those on a page that isn't seen, nothing is anywhere.
        func away(_ n: String, _ value: String? = nil) -> Seen { icon(n, .zero, value: value) }
        func dots(_ v: CGFloat) -> CGFloat { (v * 3 + 0.001).rounded(.down) / 3 }
        let today = DateFormatter()
        today.locale = Locale(identifier: "en_US")
        today.dateFormat = "EEEE, MMMM dd"
        let first = one(.icon, .zero, in: ["Maps", "Calendar"].map { away($0) } + [away("Calendar", today.string(from: Date()))] + ["Photos", "Maps", "News", "Health", "Wallet", "Siri", "Settings"].map { away($0) })
        let second = one(.icon, .zero, in: apps.enumerated().map { i, n in
            let p = CGRect(x: grid[i % 4], y: 90 + CGFloat(i / 4) * 301 / 3, width: 64, height: 64), w = min(101, dots((n as NSString).size(withAttributes: [.font: font]).width) + 16)
            let l = CGRect(x: dots(middles[i % 4] - w / 2), y: p.minY + 67, width: w, height: 59 / 3.0), r = p.union(l).insetBy(dx: -2, dy: -2)
            if n == folder { return icon(n, p.insetBy(dx: -2, dy: -2).union(r), label: n + " folder", value: "2 apps", in: ["Passwords", "Shortcuts"].map { away($0) }) }
            let words = one(.other, l, "label-view", in: [deep(2, l, [one(.image, CGRect(x: l.minX - 32.5, y: l.minY - 34.6, width: w + 66, height: 87.667)), one(.image, l)])])
            return icon(n, r, in: [one(.other, CGRect(x: p.minX, y: p.minY, width: 64, height: 78), in: [deep(3, p), words])])
        })
        let pill = CGRect(x: 162, y: 703.667, width: 78, height: 30), dock = CGRect(x: 0, y: 753.667, width: 402, height: 103.333)
        let search = one(.other, pill, "spotlight-pill", label: "Search", value: "Page 2 of 2", in: [
            one(.pageIndicator, CGRect(x: 162, y: 703.667, width: 78, height: 35), "Page control", value: "Page 2 of 2"),
            one(.other, pill, "spotlight-pill", in: [one(.other, pill, in: [one(.image, CGRect(x: 173.667, y: 713, width: 11.333, height: 10.667), "magnifyingglass", label: "Search"), one(.staticText, CGRect(x: 188, y: 711.333, width: 40.333, height: 14.333), label: "Search")])]),
        ])
        let low = one(.other, dock, label: "Dock", in: [one(.other, dock)] + [("Safari", 123.0), ("Messages", 211.0)].map { n, x in icon(n, CGRect(x: x, y: 771.333, width: 68, height: 68), in: [deep(4, CGRect(x: x + 2, y: 773.333, width: 64, height: 64))]) })
        let icons = one(.other, whole, "Home screen icons", in: [deep(2, whole, [one(.other, whole.offsetBy(dx: whole.width, dy: 0)), first, second, search, one(.other, CGRect(x: 0, y: 753.667, width: 402, height: 120.333), in: [one(.other, CGRect(x: 17, y: 753.667, width: 368, height: 103.333), in: [low])])])])
        let window = one(.window, whole, in: [one(.other, whole, in: [one(.other, whole, in: [one(.other, CGRect(x: 0, y: 0, width: 402, height: 100))]), icons])])
        return one(.application, whole, label: " ", in: [window])
    }
    static func hit(_ s: Seen) -> CGPoint? { s.frame.isEmpty ? nil : CGPoint(x: s.frame.midX, y: s.frame.midY) }

    /// What a finger does there
    static func touched(_ what: String, _ id: Int, _ p: CGPoint, at t: TimeInterval) {
        if what == "down" { finger = (id, p, t); return }
        guard let f = finger, f.id == id else { return }
        if what == "move" { if hypot(p.x - f.at.x, p.y - f.at.y) > 10 { unready("another page of the home screen, or an icon that is put elsewhere") }; return }
        finger = nil
        var found: Seen?
        look().walk { if $0.elementType == .icon && !$0.label.isEmpty || $0.identifier == "spotlight-pill", $0.frame.contains(f.at) { found = found ?? $0 } }
        guard let found else { return }
        if found.identifier == "spotlight-pill" { unready("the search of the home screen") }
        if t - f.since >= 0.5 { unready("the menu of an icon on the home screen") }
        if found.label != own { unready("another app than the one under test: \(found.label)") }
        XCUIApplication().comes()
    }
}
