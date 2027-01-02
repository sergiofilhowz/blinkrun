// A number that a variable is set to by its name is cut to what the variable is.
import Foundation

final class Numbers: NSObject {
    @objc dynamic var w: CGFloat = 0, f: Float = 0, d = 0.0, n = 0, i8: Int8 = 0, u8: UInt8 = 0, i32: Int32 = 0, u: UInt = 0, b = false
    @objc dynamic var p = CGPoint.zero, o: NSNumber?
}
func numbersByName() {
    let a = Numbers()
    let given: [Any] = [7, 2.75, -3, 300, 0.1, true, Float(1.5), NSNumber(value: 41), UInt8(200), CGFloat(9.5), Int64.max]
    for x in given {
        for key in ["w", "f", "d", "n", "i8", "u8", "i32", "b", "o"] where !(x is Int64) || key != "f" { a.setValue(x, forKey: key) }
        print(a.w, a.f, a.d, a.n, a.i8, a.u8, a.i32, a.b, a.o!)
    }
    a.setValue(CGPoint(x: 1, y: 2), forKey: "p")
    print(a.p)
    a.setValuesForKeys(["n": 2.5, "b": 0, "u": 3.0])
    print(a.n, a.b, a.u, a.value(forKey: "b") as Any, a.value(forKey: "u") as Any, a.dictionaryWithValues(forKeys: ["d", "b"]).count)
}
numbersByName()
