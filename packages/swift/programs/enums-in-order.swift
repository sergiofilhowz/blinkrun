// The cases of an enum in order, and what can be stepped through
enum L1: Comparable { case a, b }
enum L2: Comparable { case a, b(Int), c(String, x: Int) }
enum L3<T: Comparable>: Comparable { case z(T), y }
print(L1.a < .b, L1.b < .a, [L1.b, .a].sorted(), max(L1.a, .b), L1.a >= .a)
print(L2.a < .b(1), L2.b(1) < .b(2), L2.b(3) < .b(2), L2.c("a", x: 2) < .c("a", x: 3), L2.c("b", x: 2) < .c("a", x: 3), L2.c("a", x: 1) < .b(9), [L2.c("z", x: 1), .b(5), .a, .b(1)].sorted())
print([L3.y, .z(3), .z(1)].sorted())
struct S: Strideable { var n: Int; func distance(to o: S) -> Int { o.n - n }; func advanced(by k: Int) -> S { S(n: n + k) } }
print(S(n: 1) < S(n: 2), S(n: 1) == S(n: 1), Array(stride(from: S(n: 0), to: S(n: 6), by: 2)), (S(n: 1)...S(n: 3)).map(\.n))
