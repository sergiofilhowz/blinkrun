// `continue` with the name of a `do` begins it again.
struct Oops: Error { let n: Int }
final class Held { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone", n) } }

func joined(_ all: [[Int]]) -> [[Int]] {
    var all = all
    again: do {
        for (i, p) in all.enumerated() {
            for (j, q) in all.enumerated() where i != j && p.last == q.first {
                all[i] += q.dropFirst()
                all.remove(at: j)
                continue again
            }
        }
    }
    return all
}
print(joined([[1, 2], [5, 6], [2, 3], [6, 7, 8], [3, 4]]))

func tries(_ most: Int) -> Int {
    var n = 0
    whole: do {
        let h = Held(n)
        n += h.n + 1
        if n < most { continue whole }
        if n > 10 { break whole }
        throw Oops(n: n)
    } catch let e as Oops {
        print("caught", e.n)
        n = 100
    } catch {}
    return n
}
print(tries(3), tries(12))

// One that only ends early stays what it was.
func early(_ n: Int) -> String {
    var s = ""
    one: do { s += "a"; if n > 1 { break one }; s += "b" }
    return s
}
print(early(1), early(2))
