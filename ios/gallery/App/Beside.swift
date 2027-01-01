#if !BLINKRUN_IOS
import SwiftUI
import UIKit

/// What Apple's simulator can tell about a screen besides its picture: where each view and layer is, how round, what colour. Numbers alone, to draw ours by.
enum Beside {
    static func go() async {
        guard let folder = ProcessInfo.processInfo.environment["MEASURE"] else { return }
        if ProcessInfo.processInfo.environment["SCREEN"] == nil { return Measures.write() }
        // While somebody taps on it, again and again: the last one is what the picture shows.
        repeat {
            try? await Task.sleep(for: .seconds(1.2))
            var out = ""
            for w in UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.windows }).joined() { say(w.layer, w.layer, 0, &out) }
            try? out.write(toFile: folder + "/" + ProcessInfo.processInfo.environment["SCREEN"]! + ".txt", atomically: true, encoding: .utf8)
        } while ProcessInfo.processInfo.environment["LATE"] != nil
    }
    private static func say(_ l: CALayer, _ root: CALayer, _ depth: Int, _ out: inout String) {
        guard !l.isHidden, l.opacity > 0, depth < 60 else { return }
        func n(_ v: CGFloat) -> String { String(format: "%.2f", v) }
        func c(_ c: CGColor?) -> String? { c.flatMap { $0.alpha > 0 ? ($0.components ?? []).map { n($0) }.joined(separator: ",") : nil } }
        let r = l.convert(l.bounds, to: root)
        var s = String(repeating: " ", count: depth) + "\(l.delegate.map { "\(type(of: $0))" } ?? "\(type(of: l))") \(n(r.minX)) \(n(r.minY)) \(n(r.width))x\(n(r.height))"
        if let b = c(l.backgroundColor) { s += " back=\(b)" }
        if l.cornerRadius > 0 { s += " round=\(n(l.cornerRadius))\(l.cornerCurve == .continuous ? "c" : "")" }
        if l.borderWidth > 0 { s += " border=\(n(l.borderWidth)):\(c(l.borderColor) ?? "")" }
        if l.shadowOpacity > 0 { s += " shadow=\(l.shadowOpacity):\(n(l.shadowRadius)):\(l.shadowOffset)" }
        if l.opacity < 1 { s += " opacity=\(l.opacity)" }
        if l.masksToBounds { s += " clips" }
        if let f = l.filters, !f.isEmpty { s += " filters=\(f)" }
        if let v = l.delegate as? UILabel { s += " font=\(v.font.pointSize):\(v.font.fontDescriptor.postscriptName) ink=\(c(v.textColor.resolvedColor(with: v.traitCollection).cgColor) ?? "") text=\(v.text ?? "")" }
        if let v = l.delegate as? UIImageView, let i = v.image { s += " image=\(i.size) tint=\(c(v.tintColor.cgColor) ?? "")" }
        out += s + "\n"
        for one in l.sublayers ?? [] { say(one, root, depth + 1, &out) }
    }
}
#endif
