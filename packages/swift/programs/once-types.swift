// What was wrong once: each of these as a Mac answers it.
import Foundation
do {
    func g(_ b: [Int], _ c: Bool, _ c2: Bool) { let t: [UInt8] = [1] + (c ? [UInt8(b.count)] : c2 ? [UInt8(b.count)] : [127] + [2]) + b.map { UInt8($0) }; print(t) }; g([1], true, false); g([1], false, false)
}
do {
    func g(_ b: [UInt8], _ c: Bool, _ c2: Bool) { let t: [UInt8] = [1] + (c ? [UInt8(b.count)] : c2 ? [UInt8(b.count)] : [127] + [2]) + b; print(t) }; g([1], true, false); g([1], false, false)
}
do {
    print([Int].Element.self, [Int].Element.self == Int.self, [String: Int].Value.self, String.Element.self, String.Index.self)
}
do {
    struct Bad: Error {}; func f<T>(_ x: () throws -> T) rethrows -> T { try x() }; print((try? f { throw Bad() }) as Int? as Any)
}
do {
    struct Bad: Error {}; func f<T>(_ x: () throws -> T) throws -> T { try x() }; let r: Int? = try? f { throw Bad() }; print(r as Any)
}
do {
    let f: @convention(c) (UnsafeMutableRawPointer?) -> Int32 = { $0 == nil ? 1 : 2 }; print(f(nil))
}
do {
    print(MemoryLayout<[Int].Element>.size, Array<Int>.Index.self, Dictionary<String, Int>.Key.self)
}
do {
    let x: [String: [Int].Element] = ["a": 1]; print(x)
}
do {
    func h() -> [Int].Element { 3 }; print(h())
}
do {
    let b2: @convention(block) (Int) -> Int = { $0 + 1 }; print(type(of: b2))
}
do {
    let c2: @convention(c) (Int) -> Int = { $0 + 1 }; print(type(of: c2), type(of: { (a: Int) -> Int in a }))
}
do {
    struct Bad: Error {}; func f<T>(_ x: () throws -> T) throws -> T { try x() }; let r = try? f { throw Bad() }; print(r as Any, type(of: r))
}
do {
    struct Bad: Error {}; func f<T>(_ x: () throws -> T) throws -> T { try x() }; let r: Int? = try? f { print(1); throw Bad() }; print(r as Any)
}
do {
    struct Bad: Error {}; func f<T>(_ x: () throws -> T) throws -> T { try x() }; func g() throws -> Int { try f { print(1); throw Bad() } }; print((try? g()) as Any)
}
do {
    struct Bad: Error {}; func f<T>(_ x: () throws -> T, _ y: T) throws -> T { try x() }; print((try? f({ throw Bad() }, 3)) as Any)
}
do {
    struct Bad: Error {}; let g: () throws -> String = { throw Bad() }; print((try? g()) as Any); let h = { throw Bad() }; print(type(of: h))
}
do {
    func f<T>(_ x: () -> T) -> T { x() }; let n = 1; let r: Int = f { if n == 1 { return 2 }; fatalError() }; print(r)
}
do {
    struct Bad: Error {}; func f<T>(_ x: () throws -> T) throws -> T { try x() }; let r: Int? = try? f { while true { throw Bad() } }; print(r as Any)
}
do {
    struct Bad: Error {}; print([1, 2].map { (x: Int) -> Result<Int, Error> in Result { if x == 1 { throw Bad() }; return x } }.count, Result<Int, Error> { throw Bad() })
}
do {
    struct Bad: Error {}; let t = Task<Int, Error> { throw Bad() }; let u = Task { () -> String in throw Bad() }; print(type(of: t), type(of: u))
}
do {
    struct Bad: Error {}; let u = Task { throw Bad() }; print(type(of: u))
}
