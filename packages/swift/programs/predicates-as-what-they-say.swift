// What a predicate that was read from a text is, and what its parts are
import Foundation
func predicatesAsWhatTheySay() {
    func told(_ e: NSExpression) -> String { "\(e.expressionType.rawValue) \(e)" }
    for f in ["$IntRow_s1 > 23", "$NameRow_s1 contains 'God'", "$a.b == 2", "$a.b.c == $d", "name == 'x'", "a.b == c", "SELF == 1", "SELF.a == 1", "$a + 1 > 2", "count(a) > 2", "a.@count > 2", "a IN {1, 2}", "ANY a == 1", "a BETWEEN {1, 2}"] {
        guard let c = NSPredicate(format: f) as? NSComparisonPredicate else { print(f, "isn't a comparison"); continue }
        print(f, "|", c, "|", told(c.leftExpression), "|", told(c.rightExpression), "|", c.predicateOperatorType.rawValue, c.comparisonPredicateModifier.rawValue)
    }
    for f in ["a == 'x' AND $v != nil", "NOT a == 1", "a == 1 OR b == 2 OR c == 3", "a == 1 AND (b == 2 OR c == 3)", "TRUEPREDICATE", "NOT (a == 1 AND b == 2)"] {
        let p = NSPredicate(format: f)
        print(f, "|", p, "|", (p as? NSCompoundPredicate).map { "\($0.compoundPredicateType.rawValue) \($0.subpredicates.map { $0 is NSCompoundPredicate })" } ?? "no compound", p is NSComparisonPredicate)
    }
    let p = NSPredicate(format: "$n > 23")
    print(p.evaluate(with: nil, substitutionVariables: ["n": 24]), p.evaluate(with: nil, substitutionVariables: ["n": NSNull()]), p.withSubstitutionVariables(["n": 30]), p.withSubstitutionVariables(["n": 30]) is NSComparisonPredicate)
    print(NSPredicate(format: "a == %@", argumentArray: ["x"]), NSPredicate(format: "%K == %d", "k", 3) is NSComparisonPredicate)
}
predicatesAsWhatTheySay()
