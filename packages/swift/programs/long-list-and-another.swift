// A long list with another one put to it, as the manifests of large packages have: nothing says what is in it but the other list.
struct Condition {
    let on: [Place]
    static func when(on: [Place]? = nil, more: Set<String>? = nil) -> Condition { Condition(on: on ?? []) }
    static func when(on: [Place]) -> Condition? { Condition(on: on) }
}
struct Place { let name: String; static let phone = Place(name: "phone"), tv = Place(name: "tv") }
enum Part: ExpressibleByStringLiteral {
    case name(String), part(String, Int), product(String, String)
    init(stringLiteral s: String) { self = .name(s) }
    static func target(name: String, condition: Condition? = nil) -> Part { .part(name, condition?.on.count ?? 0) }
    static func product(name: String, package: String? = nil, condition: Condition? = nil) -> Part { .product(name, package ?? "own") }
}
struct Setting { let text: String; static func define(_ n: String, to v: String? = nil, _ c: Condition? = nil) -> Setting { Setting(text: n + "=" + (v ?? "1")) }; static func path(_ p: String) -> Setting { Setting(text: p) } }
struct Target {
    let name: String, parts: [Part], path: String?, out: [String], settings: [Setting]?
    static func target(name: String, parts: [Part] = [], path: String? = nil, out: [String] = [], settings: [Setting]? = nil) -> Target { Target(name: name, parts: parts, path: path, out: out, settings: settings) }
    static func test(name: String, parts: [Part] = [], path: String? = nil, settings: [Setting]? = nil) -> Target { Target(name: name, parts: parts, path: path, out: [], settings: settings) }
}
func more() -> [Target] { [.target(name: "last")] }
let version = "1.2"

let all: [Target] = [
    .target(
        name: "T0",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T0",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests0", parts: ["T0", .product(name: "M", package: "N")]),
    .target(
        name: "T1",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T1",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests1", parts: ["T1", .product(name: "M", package: "N")]),
    .target(
        name: "T2",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T2",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests2", parts: ["T2", .product(name: "M", package: "N")]),
    .target(
        name: "T3",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T3",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests3", parts: ["T3", .product(name: "M", package: "N")]),
    .target(
        name: "T4",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T4",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests4", parts: ["T4", .product(name: "M", package: "N")]),
    .target(
        name: "T5",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T5",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests5", parts: ["T5", .product(name: "M", package: "N")]),
    .target(
        name: "T6",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T6",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests6", parts: ["T6", .product(name: "M", package: "N")]),
    .target(
        name: "T7",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T7",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests7", parts: ["T7", .product(name: "M", package: "N")]),
    .target(
        name: "T8",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T8",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests8", parts: ["T8", .product(name: "M", package: "N")]),
    .target(
        name: "T9",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T9",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests9", parts: ["T9", .product(name: "M", package: "N")]),
    .target(
        name: "T10",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T10",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests10", parts: ["T10", .product(name: "M", package: "N")]),
    .target(
        name: "T11",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T11",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests11", parts: ["T11", .product(name: "M", package: "N")]),
    .target(
        name: "T12",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T12",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests12", parts: ["T12", .product(name: "M", package: "N")]),
    .target(
        name: "T13",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T13",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests13", parts: ["T13", .product(name: "M", package: "N")]),
    .target(
        name: "T14",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T14",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests14", parts: ["T14", .product(name: "M", package: "N")]),
    .target(
        name: "T15",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T15",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests15", parts: ["T15", .product(name: "M", package: "N")]),
    .target(
        name: "T16",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T16",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests16", parts: ["T16", .product(name: "M", package: "N")]),
    .target(
        name: "T17",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T17",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests17", parts: ["T17", .product(name: "M", package: "N")]),
    .target(
        name: "T18",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T18",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests18", parts: ["T18", .product(name: "M", package: "N")]),
    .target(
        name: "T19",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T19",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests19", parts: ["T19", .product(name: "M", package: "N")]),
    .target(
        name: "T20",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T20",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests20", parts: ["T20", .product(name: "M", package: "N")]),
    .target(
        name: "T21",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T21",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests21", parts: ["T21", .product(name: "M", package: "N")]),
    .target(
        name: "T22",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T22",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests22", parts: ["T22", .product(name: "M", package: "N")]),
    .target(
        name: "T23",
        parts: ["A", "B", .target(name: "C", condition: .when(on: [.phone, .tv])), .product(name: "P", package: "Q"), .product(name: "R", condition: .when(on: [.phone]))],
        path: "Sources/T23",
        out: ["a", "b", "c"],
        settings: [.path("../"), .define("VERSION", to: version), .define("X", to: "1", .when(on: [.tv]))]
    ),
    .test(name: "Tests23", parts: ["T23", .product(name: "M", package: "N")]),
] + more()

print(all.count, all[0].settings!.map(\.text), all[0].parts.map { "\($0)" }.joined(separator: " "), all[47].name, all[48].name)
