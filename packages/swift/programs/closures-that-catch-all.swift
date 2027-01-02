// A closure whose `catch` takes every error throws nothing, however that is written
import Foundation
struct Bad: Error {}
enum Coded: Error, CustomStringConvertible, LocalizedError, CustomNSError {
    case first(String), second(Int), third
    var description: String { "coded" }
    var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: "Error: \(description)."] }
}
func passing<T>(_ f: (Int) throws -> T) rethrows -> T { try f(1) }
func fails(_ n: Int) throws { if n > 0 { throw Coded.second(n) } }
func closuresThatCatchAll() throws {
    passing { n in do { try fails(n); print("no") } catch let error as NSError { print(error.code, error.domain.hasSuffix("Coded")) } }
    passing { n in do { try fails(n) } catch let e as any Error { print(e) } }
    passing { n in do { try fails(n) } catch is Bad { print("bad") } catch { print("any", error) } }
    try passing { n in do { try fails(n) } catch let e as Coded { print("coded", e) } }
    let f = { do { try fails(2) } catch let error as NSError { print(error.code) } }
    let g = { do { try fails(0) } catch let error as Coded { print(error) } }
    f(); try g()
    print(type(of: f), type(of: g))
    print((Coded.first("x") as NSError).code, Coded.second(1).errorCode, (Coded.third as NSError).code, Coded.third.localizedDescription, (Bad() as NSError).code)
}
try closuresThatCatchAll()
// A name that isn't wanted takes all errors too.
let silent: () -> Void = { do { try fails(3) } catch _ { print("any") } }
silent()
let typed: () -> Void = { do { try fails(4) } catch _ as any Error { print("any of them") } }
typed()
