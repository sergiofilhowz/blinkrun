// What C calls atomic is done without another thread's turn in the middle, in whichever way it is said.
import Atoms
import Dispatch

let times = 2_000_001, threads = 3
for which in 0..<Int32(CASES) {
    DispatchQueue.concurrentPerform(iterations: threads) { _ in work(which, Int32(times)) }
    print(String(cString: name_of(which)), result(which))
}
print("a large struct", swap_large())
