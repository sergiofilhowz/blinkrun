// `&x` beside a pointer, as of a `context`
var context = 0
final class Ob { private static var context = 0; static var other = UInt8(0)
    func a(_ c: UnsafeMutableRawPointer?) -> Bool { c == &Self.context }
    func b(_ c: UnsafeMutableRawPointer?) -> Bool { if c == &Ob.other { return true }; return c != &Ob.context } }
func d(_ c: UnsafeMutableRawPointer) -> Bool { return c == &context }
func e(_ c: UnsafeMutableRawPointer?) -> Bool { guard c == &context else { return false }; return true }
print(Ob().a(nil), Ob().b(nil))
func with(_ p: UnsafeMutableRawPointer) -> (Bool, Bool, Bool) { (Ob().a(p), d(p), e(p)) }
print(with(&context))
