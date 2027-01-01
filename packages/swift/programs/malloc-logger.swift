import Darwin
typealias Logger = @convention(c) (UInt32, UInt, UInt, UInt, UInt, UInt32) -> Void
let s = UnsafeMutablePointer<Int>.allocate(capacity: 4)
s.initialize(repeating: 0, count: 4)
let hook: Logger = { type, _, ptr, _, result, _ in
    if type & 2 != 0 { s[0] += malloc_size(UnsafeRawPointer(bitPattern: result)); s[2] += 1; if s[0] > s[1] { s[1] = s[0] } }
    else if type & 4 != 0 { s[0] -= malloc_size(UnsafeRawPointer(bitPattern: ptr)); s[3] += 1 }
}
func peak(_ f: () -> Void) -> Int {
    let slot = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "malloc_logger")!.assumingMemoryBound(to: Logger?.self)
    s[0] = 0; s[1] = 0; s[2] = 0; s[3] = 0
    slot.pointee = hook
    f()
    slot.pointee = nil
    return s[1]
}
var kept: [UInt8] = []
print(peak { kept = [UInt8](repeating: 1, count: 4 << 20) } >= 4 << 20, kept.count == 4 << 20)
print(peak { _ = [UInt8](repeating: 1, count: 4 << 20).count } >= 4 << 20, s[0])
var sum = 0
print(peak { for i in 0..<100_000 { sum &+= i } } < 4096)
class K { var a = 1, b = 2 }
print(peak { for _ in 0..<1000 { let k = K(); sum += k.a } } < 4096, s[2] >= 1000, s[3] >= 1000)
var all: [K] = []
print(peak { for _ in 0..<1000 { all.append(K()) } } > 32000)
all = []
let p = malloc(57 << 20)!
print(malloc_size(p) == 57 << 20)
let q = realloc(p, 60 << 20)!
print(malloc_size(q) == 60 << 20)
free(q)
let w = malloc(100)!; print(malloc_size(w)); free(w)
