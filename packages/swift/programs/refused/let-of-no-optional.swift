// `if let` and `guard let` of what a generic function gives of what its closure does, which is no optional.
struct Sk { var n: Int; init(_ b: UnsafeBufferPointer<UInt8>) { n = b.count } }
let a: [UInt8] = [1, 2]
func g<T>(_ f: () -> T) -> T { f() }
func h<T>(_ x: T) -> T { x }
func f1() { if let x = a.withUnsafeBufferPointer({ Sk($0) }) { print(x) } } // refused: initializer for conditional binding must have Optional type, not 'Sk'
func f2() { guard let x = a.withUnsafeBufferPointer({ $0.count }) else { return }; print(x) } // refused: initializer for conditional binding must have Optional type, not 'Int'
func f3() { if let x = g({ 1 }) { print(x) } } // refused: initializer for conditional binding must have Optional type, not 'Int'
func f4() { if let x = h(1) { print(x) } } // refused: initializer for conditional binding must have Optional type, not 'Int'
func f5() { if let x = g({ let y = 2; return y }) { print(x) } } // refused: initializer for conditional binding must have Optional type, not 'Int'
func f6() { if let x = a.withUnsafeBufferPointer({ $0.first }) { print(x) } }
func f7() { if let x = a.withUnsafeBufferPointer({ (b) -> Sk? in Sk(b) }) { print(x) } }
func f8() { while let x = g({ "a" }) { print(x) } } // refused: initializer for conditional binding must have Optional type, not 'String'
