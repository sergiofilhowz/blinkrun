protocol Visitor { associatedtype Result; mutating func visit(_ m: Markup) -> Result; mutating func visitText(_ t: Text) -> Result; mutating func defaultVisit(_ m: Markup) -> Result }
protocol Markup { var n: Int { get }; var kids: [Markup] { get }; func accept<V: Visitor>(_ v: inout V) -> V.Result }
struct Text: Markup { var n: Int; var kids: [Markup] = []; func accept<V: Visitor>(_ v: inout V) -> V.Result { return v.visitText(self) } }
extension Visitor { mutating func visit(_ m: Markup) -> Result { return m.accept(&self) }; mutating func visitText(_ t: Text) -> Result { return defaultVisit(t) } }
protocol Rewriter: Visitor where Result == Markup? {}
extension Rewriter { mutating func defaultVisit(_ m: Markup) -> Markup? { let k = m.kids.compactMap { return self.visit($0) }; return Text(n: m.n, kids: k) }
  mutating func visitText(_ t: Text) -> Result { return defaultVisit(t) } }
struct Deleter: Rewriter { mutating func visitText(_ t: Text) -> Markup? { return t.n == 2 ? nil : defaultVisit(t) } }
struct Null: Rewriter {}
var d = Deleter(), e = Null()
let tree = Text(n: 1, kids: [Text(n: 2), Text(n: 3, kids: [Text(n: 4), Text(n: 2)])])
func show(_ m: Markup?) -> String { m.map { "\($0.n)(" + $0.kids.map(show).joined(separator: ",") + ")" } ?? "nil" }
print(show(d.visit(tree)), show(e.visit(tree)))
