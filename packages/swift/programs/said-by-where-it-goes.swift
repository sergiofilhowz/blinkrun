// What only the place that something goes to says, or what is asked of it.

class Thing { var name = "thing" }
final class Group: Thing { override init() { super.init(); name = "group" } }
final class File: Thing { override init() { super.init(); name = "file" } }

enum Lost: Error { case none }

final class Link {
    var thing: Thing?
    init(_ thing: Thing?) { self.thing = thing }
    func get<T: Thing>() -> T? { try? find() }
    func find<T: Thing>() throws -> T {
        if let found = thing as? T { return found }
        throw Lost.none
    }
}

extension Array where Element: Link {
    func things<T: Thing>() -> [T] { compactMap { $0.get() } }
}

struct Folder {
    var links: [Link]
    var groups: [Group] { links.things() }
    func group(named name: String) -> Group? { links.things().first(where: { $0.name == name }) }
    func anyFile() -> Thing? { links.things().first(where: { ($0 as? File)?.name == "file" }) as? File }
}

func groups(_ links: [Link]?) -> [Group] { links?.things() ?? [] }

// Of something that is tried, whatever it is: an optional.
enum Kind: Int { case unknown, plain, rich }
struct Values {
    var all: [String: Any]
    func value<T>(_ key: String) throws -> T {
        guard let found = all[key] as? T else { throw Lost.none }
        return found
    }
}

// Where a key path leads to an `any P`, a value of some `P` becomes one.
protocol Style { var says: String { get } }
struct Bold: Style { var says: String { "bold" } }
struct Plain: Style { var says: String { "plain" } }
struct Theme { var text: any Style = Plain(), link: any Style = Plain() }
struct Around { var theme = Theme() }

func put<V>(_ path: WritableKeyPath<Around, V>, _ value: V, in around: inout Around) {
    around[keyPath: path] = value
    print(V.self)
}

func style<S: Style>(_ path: WritableKeyPath<Theme, any Style>, in around: inout Around, _ make: () -> S) {
    put((\Around.theme).appending(path: path), make(), in: &around)
}

// Nothing says what the closure takes but what it asks of it.
struct Check<T> {
    let says: String, holds: (T) -> Bool
    static func custom(_ says: String, _ holds: @escaping (T) -> Bool) -> Check<T> { Check(says: says, holds: holds) }
}

func saidByPlaces() {
    let links = [Link(File()), Link(Group()), Link(nil)]
    let folder = Folder(links: links)
    print(folder.groups.count, folder.group(named: "group")?.name ?? "-", folder.group(named: "file")?.name ?? "-")
    print(folder.anyFile() is File, groups(nil).count, groups(links).count)
    let values = Values(all: ["kind": 2, "name": "x"])
    let kind = (try? values.value("kind")).flatMap(Kind.init(rawValue:)) ?? .unknown
    let other = (try? values.value("name")).flatMap(Kind.init(rawValue:)) ?? .unknown
    let name = (try? values.value("none")) ?? "no name"
    print(kind, other, name)
    var around = Around()
    style(\.link, in: &around) { Bold() }
    print(around.theme.text.says, around.theme.link.says)
    let lowered = Check.custom("has to be low") { $0.lowercased() == $0 }
    print(lowered.holds("abc"), lowered.holds("Abc"), type(of: lowered))
}
saidByPlaces()
