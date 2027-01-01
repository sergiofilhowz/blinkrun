struct Tr { var seen: [Int: Int] = [:], order: [String] = [] }
func dump<T, S: TextOutputStream>(_ value: T, to target: inout S, deep: Int, tracker: inout Tr) {
  func help<I, O: TextOutputStream>(_ value: I, to target: inout O, deep: Int) {
    let text = "\(value)"
    var out = ""
    func children(of n: Int, prefix: String, by less: (Int, Int) -> Bool = { _, _ in false }) {
      out.write(prefix)
      if n > 0 {
        var child = ""
        help(n - 1, to: &child, deep: deep - 1)
        out.write(child)
        help("s\(n - 1)", to: &out, deep: deep - 1)
      }
      out.write(")")
    }
    switch value {
    case let value as Int:
      let item = value
      var times = tracker.seen[item, default: 0] { didSet { tracker.seen[item] = times } }
      var id: String { tracker.order.append(text); return "#\(times)" }
      out.write(id)
      if times < 1 { times += 1; children(of: value, prefix: "(") }
    default: out.write(text)
    }
    target.write(out)
  }
  help(value, to: &target, deep: deep)
}
var t = Tr(), s = ""
dump(3, to: &s, deep: 5, tracker: &t); print(s); print(t.order, t.seen.count)
