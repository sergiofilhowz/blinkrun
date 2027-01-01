// A class whose `==` is written beside the class above it
class Typed { let text: String; init(_ text: String) { self.text = text } }
extension Typed: Hashable { func hash(into hasher: inout Hasher) { hasher.combine(text) } }
func == (a: Typed, b: Typed) -> Bool { a.text == b.text }
class TagName: Typed {}
final class OwnTag: TagName {}
func equals() {
    var all: Set<TagName> = []
    for name in ["a", "b", "a"] { all.insert(TagName(name)) }
    print(all.count, TagName("x") == TagName("x"), all.contains(OwnTag("b")))
    print([OwnTag("a")] == [OwnTag("a")], Set([OwnTag("q"), OwnTag("q")]).count, [TagName("a"): 1][OwnTag("a")] as Any)
}
equals()
