// What a type that is only known as a protocol's has for a value that is only known as another's; enums of many parts in memory
protocol Node { var n: Int { get } }
protocol Bodied { var body: String { get } }
protocol Context: AnyObject { func name() -> String }
final class Basic: Context { func name() -> String { "basic" } }
protocol Macro {}
protocol BodyMacro: Macro {
    static func expansion(of x: Int, body d: some Node & Bodied, in c: some Context) throws -> [String]
    static func expansion(of x: Int, body d: Int, in c: some Context) throws -> [String]
}
extension BodyMacro {
    static func expansion(of x: Int, body d: Int, in c: some Context) throws -> [String] { ["none"] }
}
protocol MemberMacro: Macro {
    init(of d: some Node, _ c: some Context)
    var text: String { get }
    static func expansion(of x: Int, to d: some Node, in c: some Context) throws -> [String]
}
struct F: Node, Bodied { var n = 1; var body = "f" }
struct G: Node { var n = 2 }
struct Both: BodyMacro, MemberMacro {
    var text: String
    init(of d: some Node, _ c: some Context) { text = "made of \(d.n) \(type(of: d)) \(c.name())" }
    static func expansion(of x: Int, body d: some Node & Bodied, in c: some Context) throws -> [String] { ["\(x) \(d.n) \(d.body) \(c.name()) \(type(of: d))"] }
    static func expansion(of x: Int, to d: some Node, in c: some Context) throws -> [String] { ["member \(d.n) \(type(of: d))"] }
}
func expand(_ m: Macro.Type, _ d: any Node, _ c: some Context) throws -> [String] {
    switch m {
    case let m as MemberMacro.Type where !(d is Bodied):
        return [m.init(of: d, c).text] + (try m.expansion(of: 1, to: d, in: c))
    case let m as BodyMacro.Type:
        guard let b = d as? any (Node & Bodied) else { return [] }
        return try m.expansion(of: 3, body: b, in: c) + m.expansion(of: 3, body: 4, in: c)
    default: return []
    }
}
enum Side { case x, y, z }
enum Payload {
    struct Parsed { var k: UInt8; var w: UnsafeBufferPointer<UInt8>; var r: Range<Int>; var s: Side; var d: Side?; var o: UInt16 }
    struct Made { var k: UInt8; var t: UnsafeBufferPointer<UInt8>; var p: UnsafeBufferPointer<Int>; var n: UInt32; var l: UInt32; var s: Side; var d: Side?; var o: UInt16 }
    struct Layout { var k: UInt8; var l: UnsafeBufferPointer<Int>; var n: Int; var c: Int; var f: UInt8 }
    case parsed(Parsed), made(Made), layout(Layout)
    var text: String {
        switch self {
        case .parsed(let p): "parsed \(p.k) \(p.r) \(p.s) \(p.d as Any) \(p.o)"
        case .made(let m): "made \(m.k) \(m.n) \(m.l) \(m.s) \(m.d as Any) \(m.o)"
        case .layout(let l): "layout \(l.k) \(l.n) \(l.c) \(l.f)"
        }
    }
}
struct Whole { var p: Payload; var a: UnsafeRawPointer? }
func size<T>(_ t: T.Type) { print(t, MemoryLayout<T>.size, MemoryLayout<T>.stride, MemoryLayout<T>.alignment) }
func macrosByTheirKind() {
    print(try! expand(Both.self, F(), Basic()), try! expand(Both.self, G(), Basic()))
    size(Payload.Parsed.self)
    size(Payload.Made.self)
    size(Payload.Layout.self)
    size(Whole.self)
    let none = UnsafeBufferPointer<UInt8>(start: nil, count: 0), no = UnsafeBufferPointer<Int>(start: nil, count: 0)
    var all: [Payload] = [.parsed(.init(k: 255, w: none, r: 3..<9, s: .z, d: nil, o: 65535)), .made(.init(k: 2, t: none, p: no, n: 7, l: 8, s: .y, d: .z, o: 9)), .layout(.init(k: 3, l: no, n: -1, c: 5, f: 255))]
    all += all.reversed()
    all[1] = all[2]
    for one in all { print(one.text) }
    let maybe: [Payload?] = [all[0], nil, all[4]]
    print(maybe.map { $0?.text ?? "nil" })
}
macrosByTheirKind()
