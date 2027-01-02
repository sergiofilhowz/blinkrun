// What C has that no header says is found by its name.
import Foundation
import kinds

func number(_ name: String) -> UInt16? {
    let all = dlopen(nil, RTLD_LAZY)
    defer { dlclose(all) }
    return dlsym(all, name)?.assumingMemoryBound(to: UInt16.self).pointee
}
kinds_register()
print(number("KIND_TABLE") as Any, number("KIND_LATER") as Any, number("KIND_NEVER") as Any, kinds_count())
typealias Twice = @convention(c) (Int32) -> Int32
if let at = dlsym(dlopen(nil, RTLD_NOW), "kinds_twice") { print(unsafeBitCast(at, to: Twice.self)(21)) }
print(dlsym(dlopen(nil, RTLD_NOW), "count") == nil)
