// A block that goes through C as a pointer and comes back, as libraries of SQLite keep their callbacks.
typealias Box = @convention(block) (Int32, UnsafePointer<CChar>) -> Int32
final class Life { let name: String; init(_ name: String) { self.name = name }; deinit { print("end of", name) } }

func make(_ life: Life, _ add: Int) -> Box { { n, text in n + Int32(add) + Int32(String(cString: text).utf8.count) + Int32(life.name.utf8.count) } }

final class Holder {
    var box: Box?
    var at: UnsafeMutableRawPointer?
    func set(_ life: Life, _ add: Int) { let one = make(life, add); at = unsafeBitCast(one, to: UnsafeMutableRawPointer.self); box = one }
    func call(_ n: Int32) -> Int32 {
        let back: @convention(c) (UnsafeMutableRawPointer?, Int32) -> Int32 = { at, n in unsafeBitCast(at, to: Box.self)(n, "abc") }
        return back(at, n)
    }
}
do {
    let h = Holder()
    h.set(Life("one"), 10)
    for i in 1...3 { print(h.call(Int32(i))) }
    h.set(Life("three"), 100)
    print(h.call(1))
    let plain: Box = { n, _ in n * 2 }
    h.at = unsafeBitCast(plain, to: UnsafeMutableRawPointer.self)
    print(h.call(21))
}
var sum: Int32 = 0
for i in 0..<10_000 { let h = Holder(); h.set(Life2.shared, i); sum &+= h.call(0) }
enum Life2 { static let shared = Life("always") }
print(sum)
