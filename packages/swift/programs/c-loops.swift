// A loop in C that only ends when another thread says so: whoever waits for a time, a queue or a task goes on meanwhile.
import Dispatch
import Foundation
import Loops

func timed(_ name: String, _ which: Int32, _ run: () -> Int64) {
  let from = Date()
  Thread { Thread.sleep(forTimeInterval: 0.03); stop(which) }.start()
  let n = run()
  let took = Date().timeIntervalSince(from)
  print(name, n > 0, took >= 0.03 && took < 0.3 ? "in time" : "took \(took)")
}

timed("for", 0, spin_for)
timed("while", 1, spin_while)
timed("do", 2, spin_do)
timed("goto", 3, spin_goto)
timed("table", 4, spin_by_table)
timed("calls", 5) { spin_down(60) }
timed("comparing", 6, spin_comparing)
timed("copying", 7, spin_copying)
stop(8) // the first again
timed("writing", 0, spin_writing)

// By a queue, and by what is called back from C
final class Flag { var on = true }
let flag = Flag()
DispatchQueue.global().asyncAfter(deadline: .now() + 0.03) { flag.on = false }
let more: @convention(c) (UnsafeMutableRawPointer?) -> Int32 = { Unmanaged<Flag>.fromOpaque($0!).takeUnretainedValue().on ? 1 : 0 }
print("called back", spin_calling(more, Unmanaged.passUnretained(flag).toOpaque()) > 0)
