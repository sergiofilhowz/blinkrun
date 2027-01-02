// `nil` on one side and a closure or a function on the other, and no type written anywhere.
let on = CommandLine.arguments.count > 99
let first = on ? nil : { (all: [Int]) -> String? in all.isEmpty ? nil : "\(all.count)" }
let second = on ? { (n: Int) -> Int in n + 1 } : nil
let third = on ? nil : { 5 }
func plain(_ n: Int) -> Int { n * 2 }
let fourth = on ? nil : plain
let list = [nil, { (n: Int) in n - 1 }]
func takes(_ f: (([Int]) -> String?)?) -> String { f?([3]) ?? "nothing" }
print(first?([1, 2]) as Any, second == nil, third!(), fourth!(4), list.compactMap { $0?(3) }, takes(first))
