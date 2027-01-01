func walk(_ n: Int) -> String {
  var seen = 0
  func help(_ n: Int) -> String {
    func children(_ k: Int) -> String { k <= 0 ? "." : help(k - 1) + "c" }
    let kind = "k\(n)"
    var times = seen { didSet { seen = times + kind.count } }
    var id: String { "\(kind)#\(times)" }
    func label(_ s: String?) -> String { s.map { "\($0):\(id)" } ?? id }
    if n > 3 { return label("big") }
    let l = label(nil)
    times += 1
    return l + children(n)
  }
  return help(n) + "/\(seen)"
}
print(walk(2), walk(5), walk(0))
func look(_ n: Int) -> String {
  var all: [String] = []
  func help(_ n: Int) {
    func children(_ k: Int) { if k > 0 { help(k - 1) } else { all.append("end") } }
    if n % 2 == 0 {
      let kind = "even\(n)"
      var times = n { didSet { all.append("\(kind) \(oldValue)>\(times)") } }
      var id: String { kind + "!" }
      func label() -> String { id + "?" }
      all.append(label()); times += 1; children(n)
    } else { children(n) }
  }
  help(n)
  return all.joined(separator: " ")
}
print(look(3)); print(look(4))
