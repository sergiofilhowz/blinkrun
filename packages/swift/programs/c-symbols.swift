import Foundation
import Symbols

// What is in the program is found by its name, also what no header says.
let whole = dlopen(nil, RTLD_LAZY)
let tally = dlsym(whole, "tally")!.assumingMemoryBound(to: Int32.self)
print(tally.pointee, tally_now())
tally.pointee += 1
print(tally_now())
let add = unsafeBitCast(dlsym(whole, "add_up")!, to: (@convention(c) (Int32, Int32) -> Int32).self)
print(add(2, 3))
print(String(cString: dlsym(whole, "greeting")!.assumingMemoryBound(to: UnsafePointer<CChar>.self).pointee))
print(dlsym(whole, "hidden") == nil, dlsym(whole, "nobody_has_this") == nil)
let again = unsafeBitCast(dlsym(UnsafeMutableRawPointer(bitPattern: -2), "tally_now")!, to: (@convention(c) () -> Int32).self)
print(again())
dlclose(whole)
