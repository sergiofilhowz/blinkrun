// A body with many ways, each with values of its own, that calls itself: no way takes the room of the others.
struct Big { var a = (1, 2, 3, 4, 5, 6, 7, 8), name = "big", list = [1, 2, 3] }
func said(_ b: Big, _ k: Int) -> Int { b.list.count + b.a.7 + k + b.name.count }
func down(_ n: Int, _ k: Int) -> Int {
    if n == 0 { return 0 }
    var sum = 0
    for i in 0..<2 {
        switch (k + i) % 6 {
        case 0: let b = Big(name: "zero"), c = Big(list: [n]); sum += said(b, n) + said(c, 1)
        case 1: var b = Big(); b.a.7 = n; let c = b; b.name += "!"; sum += said(c, 2) + said(b, 3)
        case 2: let all = [Big(), Big(name: "x")]; sum += all.reduce(0) { $0 + said($1, n) }
        case let m where m == 3: let b = Big(name: "\(m)"); defer { sum += said(b, m) }; sum += 1
        case 4: if n % 2 == 0 { let b = Big(name: "even"); sum += said(b, 0) } else { let b = Big(name: "odd"), c = Big(); sum += said(b, 0) - said(c, 0) }
        default: let b: Big? = n % 3 == 0 ? nil : Big(); if let b { sum += said(b, 9) } else { sum -= 1 }
        }
    }
    return (sum + down(n - 1, k + 1)) % 1_000_003
}
print(down(2_000, 0), down(2_001, 4))
var x: Big
if CommandLine.argc > 90 { x = Big(name: "many") } else { let y = Big(name: "few"); x = y }
print(x.name, said(x, 1))
