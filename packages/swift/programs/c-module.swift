import Foundation
import Shapes

print(add(2, 40), scale(1.5, 2), is_even(4), is_even(7))
print(swap(small_point(x: 1, y: 2)))
let big = grow(large_point(x: 1, y: 2, z: 3, w: 4, v: 5), 1.5)
print(big.x, big.y, big.z, big.w, big.v)
let m = mix(mixed(a: 250, b: 1.5, c: 65535, d: -3), 10)
print(m.a, m.b, m.c, m.d, shapes_made)
shapes_made = 10
_ = mix(m, 1)
print(shapes_made)
var e = either_of(1)
print(e.i, e.f, e.bytes.3)
e.i = 0
print(e.f)
var f = flags_of(21)
print(f.on, f.level, f.shift)
f.level = 7
print(f.on, f.level, f.shift, MemoryLayout<flags>.size)
let text = greet("Swift")!
print(String(cString: text))
free(text)
let numbers: [Int32] = [3, 9, 4, 1]
print(fold(numbers, numbers.count, 0, { $0 + $1 }))
print(fold(numbers, numbers.count, 1) { a, b in a &* b })
print(fold(numbers, numbers.count, 0, add))
print(fold(numbers, numbers.count, .max, best(false)), fold(numbers, numbers.count, .min, best(true)))
let least = best(false)!
print(least(7, 3))
let asSwift: (Int32, Int32) -> Int32 = least
print([5, 2, 8].map { Int32($0) }.reduce(100, asSwift))

final class Names { var all: [String] = []; var sum = 0 }
let names = Names()
visit(Unmanaged.passUnretained(names).toOpaque()) { context, name, value in
    let names = Unmanaged<Names>.fromOpaque(context!).takeUnretainedValue()
    names.all.append(String(cString: name!))
    names.sum += Int(value)
}
print(names.all, names.sum)
print(next_color(COLOR_RED) == COLOR_GREEN, next_color(COLOR_BLUE).rawValue, next_color(COLOR_GREEN).rawValue)
var list: UnsafeMutablePointer<node>? = nil
for i in 1...3 { list = push(list, Int32(i)) }
var at = list
while let one = at { print(one.pointee.value, terminator: " "); at = one.pointee.next }
print()
free_list(list)
print(many(-1, 255, -300, 65535, -70000, 4_000_000_000, -5, 6, 7.9))
print("before")
say("hi")
print("after", SHAPES_MAX, SHAPES_NAME)
var squares = [Int32](repeating: 0, count: 5)
fill(&squares, 5)
print(squares)
squares.withUnsafeMutableBufferPointer { fill($0.baseAddress! + 1, 3) }
print(squares)
print(String(cString: shapes_words.1!), MemoryLayout<mixed>.size, MemoryLayout<mixed>.stride, MemoryLayout<large_point>.size)
var zero = mixed()
zero.b = 2
print(zero.a, zero.b, zero.c, zero.d)
let pointers: [reducer?] = [best(true), nil, { $0 - $1 }]
print(pointers.map { $0?(8, 3) ?? -1 })
