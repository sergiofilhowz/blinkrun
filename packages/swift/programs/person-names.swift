// The parts of a person's name, written in each style and read again.
import Foundation
var c = PersonNameComponents()
(c.namePrefix, c.givenName, c.middleName, c.familyName, c.nameSuffix, c.nickname) = ("Dr.", "John", "Fitzgerald", "Appleseed", "Jr.", "Johnny")
for s in [PersonNameComponentsFormatter.Style.default, .short, .medium, .long, .abbreviated] { print(s.rawValue, PersonNameComponentsFormatter.localizedString(from: c, style: s)) }
print(c.formatted(), "|", c.formatted(.name(style: .long)), "|", c.formatted(.name(style: .abbreviated)))
c.nickname = nil
print(PersonNameComponentsFormatter.localizedString(from: c, style: .short))
var k = PersonNameComponents()
(k.givenName, k.familyName) = ("太郎", "山田")
for s in [PersonNameComponentsFormatter.Style.default, .short, .long, .abbreviated] { print(PersonNameComponentsFormatter.localizedString(from: k, style: s)) }
for s in ["John Appleseed", "Dr. Jane Mary Smith", "Smith, John", "Madonna", "Ludwig van Beethoven", "Martin Luther King Jr.", "Juan Carlos García López", ""] {
    let p = PersonNameComponentsFormatter().personNameComponents(from: s)
    print(s, "->", [p?.namePrefix, p?.givenName, p?.middleName, p?.familyName, p?.nameSuffix].map { $0 ?? "-" })
}
var only = PersonNameComponents(); only.familyName = "Solo"
for s in [PersonNameComponentsFormatter.Style.default, .short, .long, .abbreviated] { print(PersonNameComponentsFormatter.localizedString(from: only, style: s)) }
print(c == c, PersonNameComponents().formatted().isEmpty)
