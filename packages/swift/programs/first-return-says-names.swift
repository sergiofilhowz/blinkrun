let a = [(1, 2), (x: 3, y: 4)]
print(a)
let c = [1, 2].map { n in
    if n == 1 { return (x: n, y: n) }
    return (n, n)
}
print(c)
let d = [1, 2].map { n in
    if n == 1 { return (n, n) }
    return (x: n, y: n)
}
print(d)
let e = true ? (1, 2) : (x: 3, y: 4)
print(e)
struct Arg { var shown = true; var kind = 0; var name: String? = "n" }
struct Command {
    var arguments: [Arg]?
    func action(_ a: Arg) -> (String, String?) { (a.name ?? "", a.kind > 1 ? "setup" : nil) }
    var made: [String] {
        let specs = (arguments ?? []).compactMap { arg in
            guard arg.shown else { return nil as (spec: String, script: String?)? }
            let line = "x\(arg.kind)"
            switch arg.kind {
            case 0, 2:
                let (action, script) = action(arg)
                return ("'\(line):\(action)'", script)
            default: return ("'\(line)'", nil)
            }
        }
        var all = specs.map(\.spec)
        let scripts = specs.compactMap(\.script)
        all += scripts
        return all
    }
}
print(Command(arguments: [Arg(), Arg(shown: false), Arg(kind: 1), Arg(kind: 2)]).made, Command().made)
let maybe: [Int]? = [1, 2]
print((maybe ?? []).map { n in let m = n * 2; return m }, (maybe ?? []).filter { $0 > 1 })
