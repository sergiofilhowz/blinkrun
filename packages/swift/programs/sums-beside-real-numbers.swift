// Whole numbers in a sum are of what a number with a point beside the sum is, wherever that stands.
import Foundation
let aa = 2 * 3 / 4.0
let bb = 2 + 3 + 4.0
let cc = (2 * 3) / 4.0
let dd = 1 + 2 * 3 - 4.5
let ee = 7 / 2 * 1.0
let ff = -2 * 3 / 4.0
let gg = [1 + 2, 3.5]
let hh = 1 + 2 < 3.5
let ii = max(1 + 2, 3.5)
let jj = 1 + 2 + 3 + 4 + 5 + 6.5
let kk = true ? 1 + 2 : 0.5
print(aa, bb, cc, dd, ee, ff, gg, hh, ii, jj, kk)
func cg(_ v: CGFloat) -> String { "cg \(v)" }
func fl(_ v: Float) -> String { "fl \(v)" }
func any(_ v: Any) -> String { "\(type(of: v)) \(v)" }
let c: CGFloat = 2, f: Float = 2, n = 3
print(cg(2 * 3 / 4.0), fl(2 * 3 / 4.0), any(2 * 3 / 4.0), any(2 * 3 / 4))
print(2 * 3 / 4.0 < c, 1 + 2 < f, 1 + 2.5 < f, 2 * 3 / f, 2 * 3 / c)
let p: CGFloat = 2 * 3 / 4.0, q: Float = (1 + 2) * 0.5, r: [Double] = [1 + 2, 2 * 3 / 4.0], s: Float? = 1 + 2 + 0.5
print(p, q, r, s as Any)
print([2 * 3 / 4.0, 1], (2 * 3 / 4.0).rounded(), (1 + 2) * 1.5 == 4.5, 4.5 == 3 * 3 / 2, 10 - 2 * 3 - 0.5)
print(1 + 2...3.5, (1 + 2...3.5).contains(3.2), abs(1 - 3 - 0.5), [1, 2].map { $0 * 2 * 3 / 4 }, [1.5].map { 2 * 3 / 4.0 + $0 })
print(1 + 2 + 3 + 4 + 5 + 6 + 7 + 8 + 9 + 10 + 11 + 12 + 13 + 14 + 15 + 16 + 17 + 18 + 19 + 20.5)
print(Double(n) * 2 * 3 / 4.0, -(2 * 3) / 4.0, 7 % 4, 7 / 2, 7 / 2 + 0 * 1)
let w = n > 2 ? 1 + 2 : 3 * 2 / 4.0
print(w, max(1 + 2, 3, 2 * 1.75))
