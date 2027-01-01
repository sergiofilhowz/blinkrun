// `try?` of an optional is one optional, but where only an optional has the member that is asked for, two.
func scalar(_ s: String) throws -> Any? { s == "none" ? nil : Int64(7) }
print((try? scalar("") as? Int64)?.map(Int32.init) as Any, (try? scalar("none") as? Int64)?.map(Int32.init) as Any)
let plain = try? scalar("") as? Int64
print(plain as Any, type(of: plain))
struct Row { var count: Int?; var map: [String: Int] = ["a": 1] }
func row(_ n: Int?) throws -> Row? { Row(count: n) }
// A row has `map` itself, so it is the row's.
print((try? row(1))?.map["a"] as Any, ((try? row(nil))?.count).map { $0 + 1 } as Any)
func failing() throws -> Int? { throw CancellationError() }
print((try? failing())?.flatMap { $0 } as Any, (try? failing())?.description ?? "none")
