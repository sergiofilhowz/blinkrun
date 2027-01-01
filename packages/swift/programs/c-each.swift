import Each
import Foundation

// What one thread says of itself
@Sendable func all() -> String { "\(get_mine()) \(count()) \(String(cString: name_of_thread())) \(sum_of_table()) \(visits())" }
set_mine(5); name_thread("main"); change_table(0, 100)
print(all(), all())
nonisolated(unsafe) var others = [String](repeating: "", count: 3), places = [Int](repeating: 0, count: 3)
let threads = (0..<3).map { i in
    let t = Thread {
        let first = all()
        set_mine(UInt(i) + 10); name_thread("thread \(i)"); change_table(1, Int32(i))
        Thread.sleep(forTimeInterval: 0.01 * Double(3 - i))
        places[i] = Int(bitPattern: own_place())
        others[i] = first + " | " + all()
    }
    t.start()
    return t
}
while threads.contains(where: { !$0.isFinished }) { usleep(1000) }
others.forEach { print($0) }
print(Set(places + [Int(bitPattern: own_place())]).count, spawn_and_ask(), all())

// Seen from Swift, they are of each thread too.
mine += 1; counted = 7
print(mine, get_mine(), counted, count())

// A thread that comes after has nothing of those before it.
let done = DispatchSemaphore(value: 0)
Thread.detachNewThread { print(mine, counted, all()); done.signal() }
done.wait()

// A variable that is called as its structure
shared.turn += 4
print(shared.turn, shared.rate, turn_of_shared(), limits.most, limits.least, point.x + point.y)
point = Each.point(x: 7, y: 8)
var copy = shared
copy.turn = 1
print(copy.turn, shared.turn, turn_of_shared(), MemoryLayout<shared>.size)
let fresh: shared = shared(turn: 9, rate: 1), none = Each.shared()
print(fresh.turn, none.turn, none.rate)
withUnsafeMutablePointer(to: &shared) { $0.pointee.turn = 6 }
print(turn_of_shared())
