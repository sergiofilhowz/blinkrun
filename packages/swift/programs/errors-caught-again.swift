import Foundation
enum E: Error { case a }
do { throw E.a } catch { print(type(of: error)) }
do { throw E.a } catch let e as E { print("E", e) } catch { print("other") }
do { throw E.a } catch E.a { print("E.a") } catch { print("other") }
func t(_ b: Bool) throws(E) -> Int { if b { throw .a }; return 1 }
do { print(try t(false)); print(try t(true)) } catch .a { print(".a") }
func r() -> Result<Int, E> { do { return .success(try t(true)) } catch { return .failure(error) } }
print(r())
let n = NSError(domain: "d", code: 3)
do { throw n } catch let e as NSError { print(e === n, e.code) }
do { throw E.a as NSError } catch let e as E { print("E", e) } catch { print("no") }
do { throw E.a as NSError } catch { print((error as NSError).domain) }
func p() throws { throw n }
do { try p() } catch { print((error as NSError) === n) }
