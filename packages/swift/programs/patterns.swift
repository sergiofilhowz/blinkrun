enum Op { case add(Int, Int), neg(Int), named(String, value: Int?), none }
func eval(_ o: Op) -> String { switch o { case .add(let a, let b) where a == b: return "double \(a)"; case .add(let a, let b): return "\(a + b)"; case let .neg(x): return "\(-x)"; case .named(let n, value: let v?): return "\(n)=\(v)"; case .named(let n, value: nil): return "\(n)?"; case .none: return "-" } }
for o in [Op.add(1, 2), .add(3, 3), .neg(4), .named("x", value: 5), .named("y", value: nil), .none] { print(eval(o)) }
enum Dir: String, CaseIterable { case north, south = "S", east }
print(Dir.allCases.map(\.rawValue), Dir(rawValue: "S")!, Dir(rawValue: "q") as Any, Dir.allCases.count)
enum Level: Int, Comparable { case low = 1, mid, high = 10; static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue } }
print(Level.mid.rawValue, Level.low < .high, [Level.high, .low].min()!)
func classify(_ n: Int) -> String { switch n { case ..<0: return "neg"; case 0: return "zero"; case 1...9: return "digit"; case 10, 20, 30: return "tens"; case let x where x % 2 == 0: return "even"; default: return "odd" } }
print([-5, 0, 7, 20, 44, 45].map(classify))
let point = (2, 0)
switch point { case (0, 0): print("origin"); case (_, 0): print("on x"); case (0, _): print("on y"); default: print("else") }
let s = "hello"; switch s { case "bye": print("no"); case "hello", "hi": print("greet"); fallthrough; default: print("fell") }
let v: Any = 3.5; switch v { case is Int: print("int"); case let d as Double: print("double \(d)"); default: print("other") }
let grade = switch 85 { case 90...: "A"; case 80..<90: "B"; default: "C" }; print(grade)
let z = if grade == "B" { 1 } else { 2 }; print(z)
outer: for i in 0..<5 { for j in 0..<5 { if j == 3 { continue outer }; if i == 2 { break outer }; print(i, j, terminator: ";") } }; print()
var n = 10; repeat { n -= 3 } while n > 0; print(n)
if case .add(let a, _) = Op.add(7, 8), a > 5 { print("a", a) }
guard case let (q, r) = (17 / 5, 17 % 5) else { fatalError() }; print(q, r)
for case let x? in [1, nil, 3] { print(x) }
indirect enum Expr { case num(Int), sum(Expr, Expr), mul(Expr, Expr) }
func ev(_ e: Expr) -> Int { switch e { case .num(let n): n; case .sum(let a, let b): ev(a) + ev(b); case .mul(let a, let b): ev(a) * ev(b) } }
print(ev(.sum(.num(2), .mul(.num(3), .num(4)))))
enum Maybe<T> { case some(T), nothing }; let mm: Maybe<[Int]> = .some([1]); if case .some(let l) = mm { print(l) }; print(mm)
print(Op.named("k", value: 3), Op.none, Dir.south)
enum Bits: UInt8 { case a = 0x41, b }; print(Bits.b.rawValue, Bits(rawValue: 65)!)
struct S: OptionSet { let rawValue: Int; static let one = S(rawValue: 1), two = S(rawValue: 2) }; let ss: S = [.one, .two]; print(ss.contains(.two), ss.rawValue, ss.subtracting(.one).rawValue)
