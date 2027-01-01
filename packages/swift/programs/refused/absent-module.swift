// ways: --language=6
// A module that isn't there is told once, and not every name that it may have had
import Nowhere // refused: no such module 'Nowhere'
struct Shown: Drawn { @Drawing var a: Int; var b: Mark = .x }
func draw(_ s: Shown) -> Mark { sketch(s, by: 2).first }
func count(_ s: Shown) -> Int { let c: Int = "a"; return c } // refused: cannot convert value of type 'String' to specified type 'Int'
