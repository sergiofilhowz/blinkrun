// What a file keeps besides its bytes: when it was made, that it isn't shown, that nobody may change it, that its ending is left out.
// What is expected here is what an iPhone with iOS 27 says.
import Foundation

let m = FileManager.default, folder = m.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try m.createDirectory(at: folder, withIntermediateDirectories: true)
var file = folder.appendingPathComponent("a.txt"), copy = folder.appendingPathComponent("b.txt")
try Data("one".utf8).write(to: file)
func tried(_ what: String, _ body: () throws -> Void) {
    do { try body(); print(what, "done") } catch { let e = error as NSError; print(what, e.domain, e.code, (e.userInfo[NSUnderlyingErrorKey] as? NSError)?.code ?? 0) }
}
func seen() -> [String] { try! m.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles).map(\.lastPathComponent).sorted() }

try m.setAttributes([.creationDate: Date(timeIntervalSince1970: 1_000_000_000.5)], ofItemAtPath: file.path)
try m.setAttributes([.modificationDate: Date(timeIntervalSince1970: 900_000_000)], ofItemAtPath: file.path)
print("made", (try m.attributesOfItem(atPath: file.path)[.creationDate] as! Date).timeIntervalSince1970)

var values = URLResourceValues()
values.isHidden = true; values.hasHiddenExtension = true
try file.setResourceValues(values)
print(seen(), m.displayName(atPath: file.path), try file.resourceValues(forKeys: [.isHiddenKey]).isHidden!)
values = URLResourceValues(); values.isHidden = false
try file.setResourceValues(values)
print(seen())

try m.setAttributes([.immutable: true], ofItemAtPath: file.path)
tried("write") { try Data("two".utf8).write(to: file) }
tried("write aside") { try Data("two".utf8).write(to: file, options: .atomic) }
tried("open") { _ = try FileHandle(forWritingTo: file) }
tried("permissions") { try m.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path) }
tried("move") { try m.moveItem(at: file, to: copy) }
tried("copy") { try m.copyItem(at: file, to: copy) }
tried("remove the copy") { try m.removeItem(at: copy) }
tried("remove the folder") { try m.removeItem(at: folder) }
print(m.isWritableFile(atPath: file.path), m.isDeletableFile(atPath: file.path), try String(contentsOf: file, encoding: .utf8))
values = URLResourceValues(); values.isUserImmutable = false
try file.setResourceValues(values); try copy.setResourceValues(values)

values.isUserImmutable = true
var shut = folder
try shut.setResourceValues(values)
tried("into a locked folder") { try Data().write(to: folder.appendingPathComponent("c.txt")) }
tried("out of it") { try m.removeItem(at: file) }
tried("in it") { try Data("two".utf8).write(to: file) }
values.isUserImmutable = false
try shut.setResourceValues(values)
tried("given away") { try m.setAttributes([.ownerAccountID: 1], ofItemAtPath: file.path) }
tried("remove the folder") { try m.removeItem(at: folder) }
