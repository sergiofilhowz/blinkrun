// Who waits for the disk lets the others go on: what a queue was given before is done once that is over.
import Foundation
let at = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
FileManager.default.createFile(atPath: at.path, contents: nil)
let file = try FileHandle(forUpdating: at), queue = DispatchQueue(label: "teller"), lock = NSLock()
nonisolated(unsafe) var told: [String] = []
func tell(_ s: String) { lock.withLock { told.append(s) } }
for i in 0..<4 {
    queue.async { tell("change \(i)") }
    for _ in 0..<3 { file.write(Data(repeating: UInt8(i), count: 1 << 18)); if i % 2 == 0 { try file.synchronize() } else { fsync(file.fileDescriptor) } }
    tell("written \(i)")
}
queue.sync {}
print(told)
try file.close()
try FileManager.default.removeItem(at: at)
