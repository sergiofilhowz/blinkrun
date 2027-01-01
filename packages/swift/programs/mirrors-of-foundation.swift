import Foundation
import CoreGraphics
func show(_ name: String, _ v: Any) {
    func style(_ m: Mirror) -> String { m.displayStyle.map { "\($0)" } ?? "-" }
    func walk(_ v: Any, _ label: String, _ depth: Int) {
        let m = Mirror(reflecting: v)
        let leaf = m.children.isEmpty && label != "pointerValue" ? " = \(v)" : ""
        print(String(repeating: "  ", count: depth) + label + ": \(m.subjectType) \(style(m))" + leaf)
        if depth < 3 { for (l, c) in m.children { walk(c, l ?? "_", depth + 1) } }
    }
    walk(v, name, 0)
    if let s = Mirror(reflecting: v).superclassMirror { print("  super \(s.subjectType) \(s.children.count)") }
}
show("indexPath", IndexPath(indexes: [1, 2, 3])); show("indexPath0", IndexPath())
show("indexSet", IndexSet([1, 2, 5]))
show("measurement", Measurement(value: 42, unit: UnitMass.kilograms))
show("components", URLComponents(string: "https://u:p@x.co:80/a?b=c&d#e")!)
show("item", URLQueryItem(name: "a", value: nil))
show("notification", Notification(name: Notification.Name("x"), object: nil, userInfo: ["a": 1]))
show("notification0", Notification(name: Notification.Name("x")))
show("data", Data([1, 2])); show("interval", DateInterval(start: Date(timeIntervalSinceReferenceDate: 0), duration: 3))
show("range", NSRange(location: 1, length: 2))
show("request", URLRequest(url: URL(string: "https://x.co")!))
show("name", Notification.Name("x"))
show("point", CGPoint(x: 1, y: 2)); show("rect", CGRect(x: 1, y: 2, width: 3, height: 4))
