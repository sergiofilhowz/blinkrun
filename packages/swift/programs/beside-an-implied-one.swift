// `.name` beside a value: it is of that value's type if that has it, even where a protocol's extension has one of the same name for another
protocol Style { var said: String { get } }
struct Plain: Style { var said: String; static let second = Plain(said: "plain second"), only = Plain(said: "plain only") }
struct Level: Style { var said: String; static let second = Level(said: "level second") }
extension Style where Self == Level { static var second: Level { .second }; static var deep: Level { Level(said: "level deep") } }
extension Style where Self == Plain { static var first: Plain { Plain(said: "plain first") } }
func show<S: Style>(_ s: S) { print(S.self, s.said) }
func all(_ on: Bool, _ maybe: Plain?) {
    show(on ? Plain.only : .second)
    show(on ? .second : Plain.only)
    show(on ? .first : .first)
    show(on ? .second : .second)
    show(on ? .second : .deep)
    show(maybe ?? .second)
    show(maybe ?? .first)
    show(.second)
    show(.deep)
}
all(true, nil)
all(false, .only)
// The same with a builder's closure and a closure in brackets
@resultBuilder struct Words { static func buildBlock(_ all: String...) -> String { all.joined(separator: " ") } }
func said(@Words _ f: () -> String, @Words end: () -> String) { print("[\(f())] [\(end())]") }
said({ "a"; "b" }, end: ({ }))
said(({ "a"; "b" }), end: (({ "c"; "d" })))
