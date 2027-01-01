// Swift 6
// An error that holds an NSError is that NSError as an `any Error`, however it gets there
import Foundation
func box<T: Error>(_ e: T) -> any Error { e }
func named<T>(_ e: T) -> String { "\(type(of: e))" }
func caught(_ body: () throws -> Void) -> any Error { do { try body() } catch { return error }; return URLError(.unknown) }
let plain = URLError(.timedOut), file = CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: "/a"]), posix = POSIXError(.ENOENT)
print(plain); print(file); print(posix); debugPrint(plain)
print(String(describing: plain), String(reflecting: posix), plain as Any, [plain], ["k": posix])
for e: any Error in [plain, file, posix] { print(e, type(of: e), e is NSError, e._domain, e._code) }
print(caught { throw URLError(.cancelled) }, caught { throw posix }, box(plain), named(box(plain)), named(plain))
print([box(posix)], box(posix) as Any, type(of: box(posix) as Any), Optional(box(posix)) as Any)
let e = caught { throw CocoaError(.fileReadNoPermission) }
if let c = e as? CocoaError { print("cocoa", c.code == .fileReadNoPermission, type(of: c)) }
print(e is URLError, e is CocoaError, e as? POSIXError as Any, (e as NSError).code, (e as NSError) === (e as NSError))
do { throw URLError(.badURL) } catch URLError.badURL { print("bad url") } catch { print("other") }
do { throw URLError(.badURL) } catch let u as URLError where u.code == .timedOut { print("late") } catch is URLError { print("one of those") }
do { throw posix } catch CocoaError.fileNoSuchFile { print("file") } catch POSIXError.ENOENT { print("no such") }
let any: Any = plain
print(type(of: any), any is any Error, (any as! any Error), type(of: any as! any Error))
let r = Result<Int, any Error>.failure(plain), s = Result<Int, URLError>.failure(plain)
print(r, s); print(s.mapError { $0 as any Error }, s.mapError(box))
func typed() throws(URLError) { throw URLError(.notConnectedToInternet) }
do { try typed() } catch { print(type(of: error), error) }
do { try typed() } catch let error as any Error { print(type(of: error), error) }
struct Own: Error { var inner: any Error = URLError(.timedOut); var kept = URLError(.cancelled) }
print(Own(), (Own() as NSError).domain); dump(plain)
struct Custom: CustomNSError { static let errorDomain = "mine"; var errorCode: Int { 7 } }
print(box(Custom()), type(of: box(Custom())), box(Custom()) as NSError)
print((box(plain) as? any LocalizedError) as Any, box(plain).localizedDescription, plain.localizedDescription)
print(plain == URLError(.timedOut), plain.hashValue == URLError(.timedOut).hashValue, plain.code, file.code, posix.code)
