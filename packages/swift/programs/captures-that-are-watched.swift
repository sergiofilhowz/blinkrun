struct Tr { var n: [String: Int] = [:], ids: [Int: Int] = [:] }
func dump(_ v: Int, _ t: inout Tr, _ out: inout String) {
  func inner(_ out: inout String, _ t: inout Tr) {
    switch v {
    case 0: out += "zero"
    case let w where w < 100:
      let item = w
      let kind = "k\(w % 2)"
      var occurrence = t.n[kind, default: 0] { didSet { t.n[kind] = occurrence } }
      var id: String {
        let id = t.ids[item, default: occurrence]
        t.ids[item] = id
        return id > 0 ? "#\(id)" : ""
      }
      if item > 50 { out.write("\(id) \(kind)"); occurrence += 1 } else { occurrence += 2; out.write("[\(id)]") }
    default: break
    }
  }
  inner(&out, &t)
}
var t = Tr(), s = ""
for x in [1, 2, 3, 60, 61, 0, 1] { dump(x, &t, &s) }
print(s, t.n.sorted { $0.key < $1.key }, t.ids.sorted { $0.key < $1.key })
