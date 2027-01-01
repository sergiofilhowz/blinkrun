import Darwin
import Foundation
import Mach

setvbuf(stdout, nil, _IONBF, 0)
print(mach_calls())

// A lock that C has is waited for by Swift, and the other way.
let lock = os_unfair_lock_t.allocate(capacity: 1)
lock.initialize(to: os_unfair_lock())
let turn = UnsafeMutablePointer<Int32>.allocate(capacity: 1)
turn.initialize(to: 0)
var both: Int32 = 0
let group = DispatchGroup()
for i in 0..<6 {
    DispatchQueue.global().async(group: group) {
        for _ in 0..<5 {
            if i % 2 == 0 {
                _ = take(lock, turn)
            } else {
                os_unfair_lock_lock(lock)
                turn.pointee += 1
                both += 1
                usleep(300)
                os_unfair_lock_unlock(lock)
            }
        }
    }
}
group.wait()
print(turn.pointee, both, os_unfair_lock_trylock(lock))

// One environment
setenv("OF_SWIFT", "a=b", 1)
print(String(cString: variable("OF_SWIFT")), listed("OF_SWIFT=a=b"))
set("OF_C", "é")
print(getenv("OF_C").map { String(cString: $0) } ?? "nil", ProcessInfo.processInfo.environment["OF_C"] ?? "nil")
set("OF_SWIFT", "c")
print(getenv("OF_SWIFT").map { String(cString: $0) } ?? "nil", listed("OF_SWIFT=a=b"), listed("OF_SWIFT=c"))
set("OF_SWIFT", nil)
unsetenv("OF_C")
print(getenv("OF_SWIFT") == nil, variable("OF_C") == nil, listed("OF_C=é"), variable("OF") == nil)
print(arguments())
