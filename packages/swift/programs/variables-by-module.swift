import Darwin
import Foundation
var system: CInt { get { Darwin.errno } set { Darwin.errno = newValue } }
system = 7
print(errno, system)
Darwin.errno = 0
Darwin.errno += 3
func up(_ n: inout Int32) { n += 1 }
up(&Darwin.errno)
print(Darwin.errno)
Darwin.opterr = 0; Darwin.optind += 4
up(&Darwin.optind)
print(Darwin.opterr, optind)
withUnsafeMutablePointer(to: &Darwin.optind) { $0.pointee = 1 }
print(Darwin.optind)
