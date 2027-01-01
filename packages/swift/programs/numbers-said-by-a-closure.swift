// What a list of numbers is of is said by what a closure does with them, where nothing else says it
struct Sample { let level: Float }
struct Small { let n: UInt8 }
func half(_ x: Float) -> Float { x / 2 }
let all = [0.5, 1.25, 3].map { Sample(level: $0) }
print(all.map(\.level), type(of: all[0].level))
let whole = [1, 2].map { Sample(level: $0) }
print(whole.map(\.level))
print([0.5, 4].map { half($0) }, [1, 2].map { Small(n: $0) }.count)
print([0.5, 1].map { $0 * 2 }, type(of: [0.5, 1].map { $0 * 2 }))
