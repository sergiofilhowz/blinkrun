import Foundation

typealias Done = () -> Void
class Work: NSObject {
    @objc func stop() throws {}
    @objc func save(_ name: String) throws {}
    @objc func save(_ name: String, to place: String) throws {}
    @objc func load(named name: String, done: @escaping (Int) -> Void) throws {}
    @objc func run(_ done: (() -> Void)?) throws {}
    @objc func rest() async {}
    @objc func rest(for seconds: Double) async throws {}
    @objc(own:error:) func other(_ x: Int) throws {}
    @objc func plain(_ x: Int, done: () -> Void) {}
}
print(#selector(Work.stop), #selector(Work.save(_:)), #selector(Work.save(_:to:)))
print(#selector(Work.load(named:done:)), #selector(Work.run(_:)))
print(#selector(Work.rest as (Work) -> () async -> Void), #selector(Work.rest(for:)))
print(#selector(Work.plain(_:done:)))
let w = Work()
for name in ["stop", "stopAndReturnError:", "save:", "save:error:", "save:to:error:", "loadWithNamed:error:done:", "loadWithNamed:done:"] { print(name, w.responds(to: Selector(name))) }
