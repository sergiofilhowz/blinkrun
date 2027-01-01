struct P2 { var k = 2; var deep: P3? }
struct P3 { var m = 1 }
struct P { var opt: P2?; var list: [P2?] = []
  subscript(a x: Int, b y: Int) -> Int { 1 }; subscript(x: Int, y: Int) -> Int { 1 }; subscript(x: Int, b y: Int, z: Int, c w: Int) -> Int { 1 } ; subscript(a x: Int, y: Int, b w: Int) -> Int { 1 }
  static var s = 3 }
func say(_ p: AnyKeyPath) { print(p) }
say(\P.opt?.k); say(\P.opt?.deep?.m); say(\P.opt?.deep); say(\P.opt?);
say(\P[a: 1, b: 2]); say(\P[1, 2]); say(\P[1, b: 2, 3, c: 4]); say(\P[a: 1, 2, b: 3])

say(\P.opt!.deep!.m)

let q: KeyPath<P, Int?> = \.opt?.k
print(q, "\(q)", String(reflecting: q))
