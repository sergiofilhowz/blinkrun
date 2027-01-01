import Foundation
public func _recordThing() -> Any { 3 }
public func plain(_ a: Int, _ b: Int) -> Int { a + b }
public func named(_ a: Int, to b: String) -> String { "\(a)\(b)" }
public func nothing() { print("nothing") }
func find<F>(_ s: String, _ t: F.Type) -> F? { dlsym(dlopen(nil, RTLD_LAZY), s).map { unsafeBitCast($0, to: t) } }
typealias A = @convention(thin) () -> Any
print(MemoryLayout<A>.size, find("$s4main12_recordThingypyF", A.self)!())
print(find("$s4main5plainyS2i_SitF", (@convention(thin) (Int, Int) -> Int).self)!(2, 3))
print(find("$s4main5named_2toSSSi_SStF", (@convention(thin) (Int, String) -> String).self)!(2, "x"))
find("$s4main7nothingyyF", (@convention(thin) () -> Void).self)!()
print(find("$s4main7missingyyF", A.self) == nil, find("$s5Other7missingyyF", A.self) == nil)
print(CommandLine.argc, String(cString: CommandLine.unsafeArgv[0]!) == CommandLine.arguments[0], CommandLine.unsafeArgv[1] == nil)
