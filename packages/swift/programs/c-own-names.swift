import Foundation

// What the program itself declares goes before what C has by the same name.
struct option { var title = "mine" }
struct tm { var tm_year = "a text" }
enum termios { case none }
func qsort(_ x: [Int]) -> [Int] { x.sorted() }
func ffs(_ x: Int32) -> Int32 { -1 }
func strtol(_ text: String, _ base: Int) -> Int { Int(text, radix: base) ?? 0 }
func umask(_ mode: mode_t) -> mode_t { 7 }
func toupper(_ c: Character) -> String { c.uppercased() }
let optind = "a word"
var RLIMIT_NOFILE = [1, 2]
let ECHO = 3.5
class regex_t { let name = "class" }
typealias FTS = Int
func twalk() { print("walked") }

print(option(), tm(), termios.none, qsort([3, 1, 2]), ffs(8), strtol("ff", 16), umask(0), toupper("x"))
print(optind, RLIMIT_NOFILE, ECHO, regex_t().name, FTS(3))
twalk()
// Those of C that it doesn't hide are still there, also under the name of their module.
print(strtol("12", nil, 8), toupper(97), Darwin.ffs(8), Darwin.optind, Darwin.RLIMIT_NOFILE, Darwin.ECHO)
print(MemoryLayout<Darwin.tm>.size, Darwin.option().has_arg)

struct Parser {
    var optarg = "within", stack: [Int] = []
    func getopt() -> String { optarg }
    mutating func index(_ i: Int) { stack.append(i) }
    func both(_ bcmp: Int) -> Int { let ffsl = bcmp + 1; return ffsl }
}
var p = Parser()
p.index(4)
print(p.getopt(), p.stack, p.both(1))
