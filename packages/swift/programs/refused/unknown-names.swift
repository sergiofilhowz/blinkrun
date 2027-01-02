// Names that aren't there, in closures of one expression and in those within them: all of them are told
func f(_ a: [Double]) -> Bool { a.contains { $0 < skin } } // refused: cannot find 'skin' in scope
func g(_ a: [Double]) -> Bool { a.contains { $0 < 1 && skin2 > 0 } } // refused: cannot find 'skin2' in scope
func h(_ a: [Double]) -> [Double] { a.map { x in let y = skin3; return x + y } } // refused: cannot find 'skin3' in scope
func i(_ a: [Double]) -> Bool { 1.0 < skin4 } // refused: cannot find 'skin4' in scope
func j(_ a: [Double]) { a.forEach { _ in skin5() } } // refused: cannot find 'skin5' in scope
func l(_ a: [[Double]]) -> [[Double]] { a.map { $0.map { $0 + skin7 } } } // refused: cannot find 'skin7' in scope
func m(_ a: [Double]) -> [Double] { a.map { $0 + $0.skin8 } } // refused: value of type 'Double' has no member 'skin8'
func n(_ a: [String]) -> [String] { a.filter { $0.hasPrefix(skin9) } } // refused: cannot find 'skin9' in scope
func o(_ a: [String]) -> [Int] { a.map { Int($0, radix: skin10) ?? 0 } } // refused: cannot find 'skin10' in scope
func p(_ a: [Int]) -> Int { a.reduce(0) { $0 + skin11($1) } } // refused: cannot find 'skin11' in scope
struct S {
    var count = 0
    func q(_ a: [Int]) -> [Int] { a.map { $0 + coun } } // refused: cannot find 'coun' in scope
    func r(_ a: [Int]) -> [Int] { a.map { $0 + count } }
}
func s() { let f: (Int) -> Int = { $0 + skin12 }; print(f(1)); let g = { skin13 }; _ = g } // refused: cannot find 'skin13' in scope
func t(_ a: [Double]) -> [Double] { a.sorted { $0 > $1 }.map { [skin14, $0][0] } } // refused: cannot find 'skin14' in scope
func u(_ a: [Double]) -> [Double] { a.map { -skin15 * $0 } } // refused: cannot find 'skin15' in scope
func v(_ a: [Int]) -> [String] { a.map { "\($0) \(skin16)" } } // refused: cannot find 'skin16' in scope
func w(_ a: [Int]) { a.forEach { print($0, skin17) } } // refused: cannot find 'skin17' in scope
func x(_ a: [Int]) -> [Int] { a.map { $0 > 1 ? skin18 : $0 } } // refused: cannot find 'skin18' in scope
func z(_ a: [Int]) -> [Any] { a.map { _ in Skin20() } } // refused: cannot find 'Skin20' in scope
func several(_ a: [Int], _ b: [[Int]]) -> Int {
    return (
        a.map { $0 + one }.reduce(0, +) // refused: cannot find 'one' in scope
            + two // refused: cannot find 'two' in scope
            + b.map { c in
                c.filter { $0 > three } // refused: cannot find 'three' in scope
                    .map { d in
                        let e = d + four // refused: cannot find 'four' in scope
                        return e + five(d) // refused: cannot find 'five' in scope
                    }
                    .count
            }.reduce(six, +) // refused: cannot find 'six' in scope
    )
}
// What is there
func there(_ a: [Int], _ b: [[Int]]) -> [Int] {
    let more = 2
    func twice(_ x: Int) -> Int { x * 2 }
    return b.flatMap { $0.filter { $0 > more }.map { twice($0) + a.count } }
}
