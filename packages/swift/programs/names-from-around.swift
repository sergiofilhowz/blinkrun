// What a type in another one is told by the names of what is around it.

protocol Shown {
    associatedtype Coordinator
    typealias Context = ShownContext<Self>
    func begin(_ context: Context) -> String
}
struct ShownContext<View: Shown> { var view: View }

protocol Holder { associatedtype Content; var held: Content { get } }
protocol Marked { associatedtype Content }

struct Screen<Content, Store>: Shown {
    typealias Coordinator = Int
    var content: Content, store: Store
    func begin(_ context: Context) -> String { "\(type(of: context))" }
    // It has no parameters of its own, and nothing else says what its `Content` is.
    struct Part: Marked {}
}

extension Screen {
    struct Configuration: Holder {
        var old: Store
        var context: Context
        var held: Content
    }
    func configured() -> Configuration { Configuration(old: store, context: Context(view: self), held: content) }
}

func content<M: Marked>(of type: M.Type) -> M.Content.Type { M.Content.self }

// A `Self` that a class gives, asked of an `any P` that is for such a class only.
class Shape { func twin() -> Self { self }; func maybe() -> Self? { self } }
protocol Round: Shape { var radius: Int { get } }
final class Disc: Shape, Round { let radius = 3 }

func namesFromAround() {
    let screen = Screen(content: "a", store: 1)
    let configuration = screen.configured()
    print(screen.begin(.init(view: screen)))
    print(configuration.held, configuration.old, type(of: configuration.context.view) == type(of: screen))
    print(content(of: Screen<Bool, Int>.Part.self))
    let round: any Round = Disc()
    print(round.twin().radius, round.maybe()?.radius ?? 0)
    let one: (any Round)? = round
    print(one?.maybe()?.radius ?? 0, type(of: round.twin()))
}
namesFromAround()
