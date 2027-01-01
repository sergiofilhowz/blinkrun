protocol V { static func name(_ n: Int) -> Int? }
struct One: V { static func name(_ n: Int) -> Int? { 1 + n } }
struct Two: V { static func name(_ n: Int) -> Int? { nil } }
struct Three: V { static func name(_ n: Int) -> Int? { 3 } }
func f() {
  let v: [V.Type] = [
    One.self, Two.self,
    {
      if #available(macOS 10.15, iOS 13, *) {
        Three.self
      } else {
        nil
      }
    }(),
  ]
  .compactMap { $0 }
  print(v.compactMap { x in x.name(4) })
}
f()
