protocol Mark { var name: String { get } }
protocol Inline: Mark {}
struct Raw { var n = 1 }
struct Text: Inline { var name: String; init(_ r: Raw) throws { name = "raw" }; init(_ s: String) { name = s } }
struct Code: Inline { var name: String; init(_ s: String) { name = s } }
struct Head { var kids: [Inline]
  init<C: Sequence>(level: Int, _ c: C) where C.Element == Inline { kids = c.map { $0 }; print("some") }
  init(level: Int, _ c: Inline...) { self.init(level: level, c) }
  mutating func set<C: Sequence>(_ c: C) where C.Element == Inline { kids = c.map { $0 } } }
var h = Head(level: 1, Text("a")); h.set([Text("1"), Text("2")]); print(h.kids.map { $0.name })
print(Head(level: 1, [Text("x")]).kids.count)
func two(_ m: Head?, _ n: Int = 1) -> String { return "\(n)" }
