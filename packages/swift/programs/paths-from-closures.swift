// A closure that gives a path that only says where it begins, or not even that
struct Point { var x = 1; var name = "p" }
func made(_ of: () -> PartialKeyPath<Point>) -> Any { return Point()[keyPath: of()] }
func whole(_ of: () -> AnyKeyPath) -> Any? { return Point()[keyPath: of()] }
func same<T>(_ of: () -> T) -> T { return of() }

let part: PartialKeyPath<Point> = \.x
let any: AnyKeyPath = \Point.name
print(made { part })
print(made { \.name })
print(whole { any } ?? "none")
print(whole { part } ?? "none")
let again = same { part }
print(Point()[keyPath: again], again == part)
let paths: [PartialKeyPath<Point>] = [\.x, \.name]
print(paths.map { $0 }.map { Point()[keyPath: $0] })
print(type(of: same { any }) == KeyPath<Point, Int>.self, paths.contains { $0 == part })
