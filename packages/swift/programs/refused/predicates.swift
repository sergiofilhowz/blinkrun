// What the macro `#Predicate` takes and what not, and its words: each line as Apple's answered
import Foundation

enum Kind: String, Codable { case one, two }
final class Thing: Equatable {
    var id = UUID(), name = "", note: String?, tags: [String] = [], table: [String: Int] = [:], numbers: [Int] = [], n = 0, x = 0.5, when = Date(), kind = Kind.one, any: Any = 1, on = false, other: Thing?, others: [Thing] = []
    var isShort: Bool { name.count < 3 }
    func short(_ n: Int) -> Bool { name.count < n }
    func upper() -> String { name.uppercased() }
    static func == (a: Thing, b: Thing) -> Bool { a === b }
}
func helper(_ s: String) -> String { s }
func p000(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.hasPrefix(s) } } // refused: The hasPrefix(_:) function is not supported in this predicate
func p001(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.hasSuffix(s) } } // refused: The hasSuffix(_:) function is not supported in this predicate
func p002(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.lowercased() == s } } // refused: The lowercased() function is not supported in this predicate
func p003(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name == s.lowercased() } } // refused: The lowercased() function is not supported in this predicate
func p004(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.uppercased() == s } } // refused: The uppercased() function is not supported in this predicate
func p005(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.contains(s) } }
func p006(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.contains(s.lowercased()) } } // refused: The lowercased() function is not supported in this predicate
func p007(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.starts(with: s) } }
func p008(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.localizedStandardContains(s) } }
func p009(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.localizedCaseInsensitiveContains(s) } } // refused: The localizedCaseInsensitiveContains(_:) function is not supported in this predicate
func p010(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.localizedCompare(s) == .orderedSame } } // refused: Member access without an explicit base is not supported in this predicate
func p011(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.caseInsensitiveCompare(s) == .orderedSame } } // refused: Member access without an explicit base is not supported in this predicate
func p012(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.compare(s) == .orderedSame } } // refused: The compare(_:) function is not supported in this predicate
func p013(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.isEmpty } }
func p014(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.count > 2 } }
func p015(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.trimmingCharacters(in: .whitespaces).isEmpty } } // refused: The trimmingCharacters(in:) function is not supported in this predicate
func p016(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.first == "a" } }
func p017(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name + s == "ab" } }
func p018(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.note == nil } }
func p019(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.note != nil && $0.note! == s } }
func p020(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.note?.contains(s) == true } }
func p021(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { ($0.note ?? "") == s } }
func p022(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.note.map { $0 == s } ?? false } } // refused: The map() function is not supported in this predicate
func p023(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.note.flatMap { $0.contains(s) } ?? false } }
func p024(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.contains(s) } }
func p025(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.contains { $0 == s } } }
func p026(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.contains(where: { $0 == s }) } }
func p027(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.allSatisfy { $0 == s } } }
func p028(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.filter { $0 == s }.count == 1 } }
func p029(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.filter { $0 == s }.isEmpty } }
func p030(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.map { $0 }.isEmpty } } // refused: The map() function is not supported in this predicate
func p031(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.first == s } }
func p032(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.first(where: { $0 == s }) != nil } } // refused: The first(where:) function is not supported in this predicate
func p033(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.reduce(0) { n, _ in n + 1 } == 1 } } // refused: The reduce(_:) function is not supported in this predicate
func p034(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.sorted().isEmpty } } // refused: The sorted() function is not supported in this predicate
func p035(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags.isEmpty } }
func p036(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags[0] == s } }
func p037(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.table["a", default: 0] == 1 } }
func p038(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.table["a"] == 1 } }
func p039(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.numbers.min() == 1 } }
func p040(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.numbers.max() == 1 } }
func p041(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.numbers.min()! == 1 } }
func p042(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.n + 1 > 2 && $0.n - 1 < 9 || !($0.n == 3) } }
func p043(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.n % 2 == 0 } }
func p044(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.n / 2 == 0 } }
func p045(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.x / 2 == 0 } }
func p046(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.n * 2 == 0 } }
func p047(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { -$0.n == 0 } }
func p048(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.n & 1 == 0 } } // refused: The '&' operator is not supported in this predicate
func p049(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.n << 1 == 0 } } // refused: The '<<' operator is not supported in this predicate
func p050(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { abs($0.n) == 1 } } // refused: Global functions are not supported in this predicate
func p051(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { max($0.n, 1) == 1 } } // refused: Global functions are not supported in this predicate
func p052(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { Double($0.n) > 1.5 } } // refused: Global functions are not supported in this predicate
func p053(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { Int($0.x) > 1 } } // refused: Global functions are not supported in this predicate
func p054(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { String($0.n) == s } } // refused: Global functions are not supported in this predicate
func p055(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { "\($0.n)" == s } }
func p056(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.when < Date() } } // refused: Global functions are not supported in this predicate
func p057(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.when < Date.now } }
func p058(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.when < .now } } // refused: Member access without an explicit base is not supported in this predicate
func p059(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.when < now } }
func p060(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.when > now.addingTimeInterval(-60) } } // refused: The addingTimeInterval(_:) function is not supported in this predicate
func p061(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { Calendar.current.isDateInToday($0.when) } } // refused: The isDateInToday(_:) function is not supported in this predicate
func p062(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.when.timeIntervalSince1970 > 3 } }
func p063(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { (1...5).contains($0.n) } }
func p064(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { (1..<5).contains($0.n) } }
func p065(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { (1...).contains($0.n) } }
func p066(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { 1...5 ~= $0.n } } // refused: The '~=' operator is not supported in this predicate
func p067(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.kind == .one } } // refused: Member access without an explicit base is not supported in this predicate
func p068(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.kind == Kind.one } }
func p069(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.kind == one } }
func p070(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.kind.rawValue == "one" } }
func p071(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.kind.rawValue == Kind.one.rawValue } }
func p072(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.any is String } }
func p073(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { ($0.any as? String) == s } }
func p074(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { ($0.any as! String) == s } }
func p075(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name == ($0.n == 1 ? "a" : s) } }
func p076(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { if $0.n == 1 { true } else { false } } }
func p077(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { if let note = $0.note { note == s } else { false } } }
func p078(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { if $0.n == 1 { true } else if $0.n == 2 { false } else { $0.name == s } } }
func p079(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { if $0.n == 1 { true } } } // refused: If expressions without an else expression are not supported in this predicate
func p080(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { switch $0.n { case 1: true; default: false } } } // refused: Switch expressions are not supported in this predicate
func p082(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { all.evaluate($0) } }
func p083(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.isShort } }
func p084(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.short(3) } } // refused: The short(_:) function is not supported in this predicate
func p085(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0 == me } }
func p086(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name == me.name } }
func p087(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name == me.upper() } } // refused: The upper() function is not supported in this predicate
func p088(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name == helper(s) } } // refused: Global functions are not supported in this predicate
func p089(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.tags == [s] } }
func p090(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { [s, "b"].contains($0.name) } }
func p091(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { names.contains($0.name) } }
func p092(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { Set(names).contains($0.name) } } // refused: Global functions are not supported in this predicate
func p093(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.self.n == 1 } }
func p094(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name as String == s } }
func p096(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { try $0.n == 1 } } // refused: invalid conversion from throwing function of type '(Thing) throws -> Bool' to non-throwing function type '(Thing) -> Bool'
func p097(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { true } } // refused: pack expansion requires that 'Thing' and '' have the same shape
func p098(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { on } } // refused: pack expansion requires that 'Thing' and '' have the same shape
func p099(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { !$0.on } }
func p100(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.on == false } }
func p101(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.on != on } }
func p102(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.id == UUID() } } // refused: Global functions are not supported in this predicate
func p103(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.id == me.id } }
func p104(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name ~= s } } // refused: The '~=' operator is not supported in this predicate
func p105(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name < s } }
func p106(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name === s } } // refused: argument type 'String' expected to be an instance of a class or class-constrained type
func p107(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name == #"a"# } }
func p108(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name == """
    a
    """ } }
func p109(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.n == .max } } // refused: Member access without an explicit base is not supported in this predicate
func p110(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.n == Int.max } }
func p111(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.x == .pi } } // refused: Member access without an explicit base is not supported in this predicate
func p112(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name.utf8.count == 1 } }
func p113(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.name[$0.name.startIndex] == "a" } }
func p114(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.other?.name == s } }
func p115(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.other?.other?.name == s } }
func p116(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.others.contains { o in o.others.contains { $0.name == s } } } }
func p117(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.others.contains { o in o.n == 1 && o.name == s } } }
func p118(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.others.flatMap { $0.others }.contains { $0.n == 1 } } }
func p119(_ s: String, _ now: Date, _ one: Kind, _ me: Thing, _ names: [String], _ on: Bool, _ all: Predicate<Thing>) -> Predicate<Thing> { #Predicate<Thing> { $0.others.count(where: { $0.n == 1 }) == 1 } } // refused: The count(where:) function is not supported in this predicate
