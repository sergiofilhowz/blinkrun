// What type Core Foundation says that a number is of, and what it makes of one as another
import Foundation
func numbersOfCoreFoundation() {
    let all: [(String, NSNumber)] = [("int", 1), ("i8", NSNumber(value: Int8(-1))), ("u8", NSNumber(value: UInt8(200))), ("i16", NSNumber(value: Int16(3))), ("u16", NSNumber(value: UInt16(4))), ("i32", NSNumber(value: Int32(5))), ("u32", NSNumber(value: UInt32(6))), ("i64", NSNumber(value: Int64(7))), ("u64", NSNumber(value: UInt64.max)), ("float", NSNumber(value: Float(1.5))), ("double", 2.75), ("bool", true), ("cgfloat", CGFloat(3.5) as NSNumber), ("decimal", NSDecimalNumber(string: "1.25"))]
    for (name, n) in all {
        let c = n as CFNumber, t = CFNumberGetType(c)
        var i: Int32 = 0, d = 0.0, s: Int8 = 0
        let a = CFNumberGetValue(c, .sInt32Type, &i), b = CFNumberGetValue(c, .doubleType, &d), e = CFNumberGetValue(c, .sInt8Type, &s)
        print(name, t.rawValue, CFNumberGetByteSize(c), CFNumberIsFloatType(c), a, i, b, d, e, s)
    }
    var x: Int16 = -7, y = 2.5
    let p = CFNumberCreate(nil, .sInt16Type, &x)!, q = CFNumberCreate(nil, .doubleType, &y)!
    print(p, q, CFNumberGetType(p).rawValue, CFNumberGetType(q).rawValue, CFNumberCompare(p, q, nil).rawValue, CFNumberCompare(q, p, nil).rawValue, CFNumberCompare(p, p, nil).rawValue)
    print(kCFNumberNaN as Any, kCFNumberPositiveInfinity as Any, kCFNumberNegativeInfinity as Any)
}
numbersOfCoreFoundation()
