import Foundation
setvbuf(stdout, nil, _IOLBF, 0)
func on() -> String { Thread.isMainThread ? "main" : "off" }
func free() async -> String { on() }

print("begin", on()); DispatchQueue.main.async { print("block") }; Timer.scheduledTimer(withTimeInterval: 0.01, repeats: false) { _ in print("timer", on()) }
print(await free(), on())
try await Task.sleep(nanoseconds: 30_000_000)
Task { print("task", on()) }; await Task.yield(); print("yielded", on())
let v = await Task.detached { on() }.value; print(v)
print("end")
