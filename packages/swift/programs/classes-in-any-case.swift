// Which characters a class has when the case doesn't count, turned round and taken away, too
import Foundation
for p in ["[^a]", "[^A]", "[^a-c]+", "([^aeiouy]|qu)y$", "[a-z&&[^b]]+", "[a[^b]]", "\\P{Lu}", "\\W", "[^\\W\\d]+"] {
    let r = try! NSRegularExpression(pattern: p, options: [.caseInsensitive])
    print(p, ["a", "A", "b", "B", "day", "cityY", "abdA"].map { s in r.stringByReplacingMatches(in: s, range: NSRange(location: 0, length: s.utf16.count), withTemplate: "<$0>") })
}
print("day".replacing(/(?i)[^a]/, with: "-"), "DAY".replacing(/[^a-d]/.ignoresCase(), with: "-"))
