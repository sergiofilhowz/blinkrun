// A tuple that a condition chooses, each part going where the type says
import Foundation
func pick(_ v: [CGFloat]) -> String {
    let c: (CGFloat, CGFloat, CGFloat) = v.count >= 4 ? (min(1, v[0] + v[3]), min(1, v[1] + v[3]), min(1, v[2] + v[3])) : v.count == 3 ? (v[0], v[1], v[2]) : (v.first ?? 0, v.first ?? 0, v.first ?? 0)
    return "\(c)"
}
print(pick([1, 2, 3, 4]), pick([0.1, 0.2, 0.3]), pick([0.5]), pick([]))
func plain(_ v: [CGFloat]) -> String {
    let c: (CGFloat, CGFloat) = v.count == 1 ? (1, 2) : (v.first ?? 0, v.last ?? 0.5)
    let d: (CGFloat, Double) = v.isEmpty ? (v.first ?? 0, 2) : (v[0], Double(v.first ?? 1))
    let e: (x: CGFloat, y: CGFloat) = v.isEmpty ? (0, 1) : (x: v.first ?? 0, y: v[0] * 2)
    return "\(c) \(d) \(e)"
}
print(plain([3]), plain([4, 5]), plain([]))
func mixed(_ v: [CGFloat], _ w: Double) -> (CGFloat, CGFloat) { v.count > 1 ? (w, v[0] + w) : (v.first ?? w, v.first ?? 0) }
print(mixed([1, 2], 3), mixed([7], 3), mixed([], 3))
func inferred(_ v: [CGFloat]) -> String { let c = v.count >= 2 ? (1, 2) : (v.first ?? 0, v.first ?? 0); return "\(c) \(type(of: c))" }
print(inferred([7]), inferred([1, 2]))
func maybe(_ v: [CGFloat]) -> (CGFloat?, Int)? { v.isEmpty ? nil : (v.first, 1) }
print(maybe([]) as Any, maybe([2]) as Any)
struct C { var r, g, b: CGFloat; init(_ v: [CGFloat]) { (r, g, b) = v.count >= 3 ? (v[0], v[1], v[2]) : (v.first ?? 0, v.first ?? 0, v.first ?? 0) } }
print(C([1]), C([1, 2, 3]))
