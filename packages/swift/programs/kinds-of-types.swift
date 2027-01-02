// The first word of what a type is, by what code that reads it goes
struct Point { var x = 0 }
enum Side { case left, right }
final class Thing {}
protocol Named {}
func kind(_ t: Any.Type) -> Int { unsafeBitCast(t, to: UnsafePointer<Int>.self).pointee }
func kindsOfTypes() {
    print(kind(Point.self), kind(Side.self), kind(Int?.self), kind((Int, Int).self), kind((() -> Void).self))
    print(kind((any Named).self), kind(Point.Type.self), kind([Int].self), kind(String.self), kind(Thing.self) > 0x7FF)
}
kindsOfTypes()
