// A result builder that is in another type, by its whole name: on a function, a parameter, and where a protocol asks for it.
enum Table {
    @resultBuilder struct Rows { static func buildBlock(_ r: [Int]...) -> [Int] { r.flatMap { $0 } }; static func buildExpression(_ r: Int) -> [Int] { [r] }; static func buildOptional(_ r: [Int]?) -> [Int] { r ?? [0] } }
    @Rows static var own: [Int] { 7; 8 }
}
protocol Listed { @Table.Rows var all: [Int] { get }; @Table.Rows var others: [Int] { get } }
extension Listed { var all: [Int] { [] }; var others: [Int] { [] } }
struct Few: Listed { var all: [Int] { 1 } }
struct Many: Listed { let more: Bool; var all: [Int] { 1; 2; if more { 3 } }; var others: [Int] { return [9] } }
@Table.Rows func made(_ n: Int) -> [Int] { n; n + 1 }
func take(@Table.Rows _ f: () -> [Int]) -> Int { f().reduce(0, +) }
print(Few().all, Few().others, Many(more: true).all, Many(more: false).all, Many(more: true).others)
print(made(4), take { 1; 2; 3 }, Table.own)
func boxed(@Table.Rows first: () -> [Int], @Table.Rows last: () -> [Int]) -> [Int] { first() + [0] + last() }
print(boxed(first: ({ 1; 2 }), last: ({ })))
