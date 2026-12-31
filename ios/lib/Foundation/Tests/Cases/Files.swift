// Files and folders, and the errors about them, in a folder of its own.
let fm = FileManager.default
let base = fm.temporaryDirectory.appendingPathComponent("blinkrun-files").path
/// What is said of a path is said without where the folder is.
func clean(_ s: String) -> String { s.precomposedStringWithCanonicalMapping.replacingOccurrences(of: "/private" + base, with: "@").replacingOccurrences(of: base, with: "@") }
func at(_ s: String) -> String { s.isEmpty ? base : base + "/" + s }
func url(_ s: String) -> URL { URL(fileURLWithPath: at(s)) }
func told(_ e: Error) -> String {
    let n = e as NSError
    func under(_ e: NSError?) -> String { guard let e else { return "-" }; return "\(e.domain) \(e.code)" }
    let keys = n.userInfo.keys.sorted().map { k -> String in
        switch n.userInfo[k] { case let e as NSError: return "\(k)=\(under(e))"; case let u as URL: return "\(k)=\(u.path)"; case let a as [String]: return "\(k)=\(a)"; case let v?: return "\(k)=\(v)"; default: return k }
    }
    return clean("\(n.domain) \(n.code) | \(n.localizedDescription) | \(keys)")
}
func tried(_ name: String, _ f: () throws -> Any?) { do { let v = try f(); say(name, v.map { clean("\($0)") } ?? "nil") } catch { say(name, told(error)) } }
func tree(_ s: String = "") -> String { clean("\((try? fm.subpathsOfDirectory(atPath: at(s)).sorted()) ?? ["none"])") }
func make(_ s: String, _ text: String = "text") { _ = fm.createFile(atPath: at(s), contents: Data(text.utf8)) }
try? fm.removeItem(atPath: base)
try! fm.createDirectory(atPath: base, withIntermediateDirectories: true)

topic = "folders "
tried("make") { try fm.createDirectory(atPath: at("a"), withIntermediateDirectories: false) }
tried("make again") { try fm.createDirectory(atPath: at("a"), withIntermediateDirectories: false) }
tried("make again with those between") { try fm.createDirectory(atPath: at("a"), withIntermediateDirectories: true) }
tried("make deep") { try fm.createDirectory(atPath: at("b/c/d"), withIntermediateDirectories: false) }
tried("make deep with those between") { try fm.createDirectory(at: url("b/c/d"), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]) }
make("file")
tried("make over a file") { try fm.createDirectory(atPath: at("file"), withIntermediateDirectories: true) }
tried("make under a file") { try fm.createDirectory(atPath: at("file/x"), withIntermediateDirectories: true) }
tried("make of a url that is no file") { try fm.createDirectory(at: URL(string: "http://a/b")!, withIntermediateDirectories: true) }
make("b/one.txt"); make("b/.hidden"); make("b/c/two.txt"); make("b/c/d/três.txt"); make("b/z file", "")
tried("tree") { tree() }
tried("list") { try fm.contentsOfDirectory(atPath: at("b")).sorted() }
tried("list urls") { try fm.contentsOfDirectory(at: url("b"), includingPropertiesForKeys: nil).map { $0.lastPathComponent + ($0.hasDirectoryPath ? "/" : "") }.sorted() }
tried("list urls but hidden") { try fm.contentsOfDirectory(at: url("b"), includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles).map { $0.lastPathComponent }.sorted() }
tried("list relative") { try fm.contentsOfDirectory(at: url("b"), includingPropertiesForKeys: nil, options: .producesRelativePathURLs).map { $0.relativePath }.sorted() }
tried("list of nothing") { try fm.contentsOfDirectory(atPath: at("none")) }
tried("list urls of nothing") { try fm.contentsOfDirectory(at: url("none"), includingPropertiesForKeys: nil) }
tried("list of a file") { try fm.contentsOfDirectory(atPath: at("file")) }
tried("list urls of a file") { try fm.contentsOfDirectory(at: url("file"), includingPropertiesForKeys: nil) }
tried("below nothing") { try fm.subpathsOfDirectory(atPath: at("none")) }
tried("subpaths") { fm.subpaths(atPath: at("b"))?.sorted() }
tried("subpaths of nothing") { fm.subpaths(atPath: at("none")) }
func walk(_ s: String, _ o: FileManager.DirectoryEnumerationOptions) -> [String] {
    guard let e = fm.enumerator(at: url(s), includingPropertiesForKeys: [.isDirectoryKey], options: o) else { return ["nil"] }
    return e.compactMap { ($0 as? URL).map { clean($0.path) } }.sorted()
}
for (n, o) in [("all", FileManager.DirectoryEnumerationOptions()), ("not below", .skipsSubdirectoryDescendants), ("not hidden", .skipsHiddenFiles), ("packages", .skipsPackageDescendants)] { say("walk \(n)", walk("b", o)); say("walk of nothing \(n)", walk("none", o)) }
do {
    let e = fm.enumerator(atPath: at("b"))!
    var seen: [String] = []
    while let p = e.nextObject() as? String { seen.append("\(p) \(e.level) \((e.fileAttributes?[.type] as? FileAttributeType)?.rawValue ?? "-")"); if p == "c" { e.skipDescendants() } }
    say("walk by paths", seen.sorted())
    var bad: [String] = []
    let w = fm.enumerator(at: url("none"), includingPropertiesForKeys: nil, options: []) { u, e in bad.append(clean(u.path) + " " + told(e)); return true }
    say("walk with errors", ["\(w?.nextObject() ?? "nothing")"] + bad)
    say("walk of nothing by paths", fm.enumerator(atPath: at("none"))?.nextObject() ?? "nothing")
}

topic = "is there "
for p in ["", "file", "a", "none", "file/", "a/", "b/c/../one.txt", "file/x", "b/z file"] {
    var dir: ObjCBool = false
    let yes = fm.fileExists(atPath: at(p), isDirectory: &dir)
    say(p, [yes, dir.boolValue, fm.isReadableFile(atPath: at(p)), fm.isWritableFile(atPath: at(p)), fm.isExecutableFile(atPath: at(p)), fm.isDeletableFile(atPath: at(p)), (try? url(p).checkResourceIsReachable()) ?? false])
}
say("empty", fm.fileExists(atPath: ""))
tried("reachable") { try url("none").checkResourceIsReachable() }

topic = "copies "
tried("copy") { try fm.copyItem(atPath: at("file"), toPath: at("copy")); return fm.contents(atPath: at("copy")).map { String(decoding: $0, as: UTF8.self) } }
tried("copy onto") { try fm.copyItem(atPath: at("file"), toPath: at("copy")) }
tried("copy onto by url") { try fm.copyItem(at: url("file"), to: url("copy")) }
tried("copy of nothing") { try fm.copyItem(atPath: at("none"), toPath: at("copy2")) }
tried("copy of nothing by url") { try fm.copyItem(at: url("none"), to: url("copy2")) }
tried("copy to nowhere") { try fm.copyItem(atPath: at("file"), toPath: at("none/copy")) }
tried("copy a folder") { try fm.copyItem(atPath: at("b"), toPath: at("b2")); return tree("b2") }
tried("copy a folder onto one") { try fm.copyItem(at: url("b"), to: url("a")) }
tried("move") { try fm.moveItem(atPath: at("copy"), toPath: at("moved")); return tree() }
tried("move onto") { try fm.moveItem(atPath: at("file"), toPath: at("moved")) }
tried("move onto by url") { try fm.moveItem(at: url("file"), to: url("moved")) }
tried("move of nothing") { try fm.moveItem(atPath: at("none"), toPath: at("x")) }
tried("move to nowhere") { try fm.moveItem(at: url("file"), to: url("none/x")) }
tried("move a folder") { try fm.moveItem(at: url("b2"), to: url("b3")); return tree("b3") }
tried("move a folder onto one") { try fm.moveItem(at: url("b3"), to: url("a")) }
tried("move to itself") { try fm.moveItem(at: url("file"), to: url("file")) }
tried("remove") { try fm.removeItem(atPath: at("moved")); return tree() }
tried("remove of nothing") { try fm.removeItem(atPath: at("moved")) }
tried("remove of nothing by url") { try fm.removeItem(at: url("moved")) }
tried("remove a folder") { try fm.removeItem(at: url("b3")); return tree() }
make("new", "new"); make("old", "old")
tried("replace") { let u = try fm.replaceItemAt(url("old"), withItemAt: url("new")); return "\(u?.lastPathComponent ?? "nil") \(try String(contentsOfFile: at("old"), encoding: .utf8)) \(tree())" }
tried("replace with nothing") { try fm.replaceItemAt(url("old"), withItemAt: url("new")) }
make("new", "new")
tried("replace and keep") { _ = try fm.replaceItemAt(url("old"), withItemAt: url("new"), backupItemName: "kept", options: .withoutDeletingBackupItem); return tree() }
tried("same contents") { [fm.contentsEqual(atPath: at("file"), andPath: at("b/one.txt")), fm.contentsEqual(atPath: at("file"), andPath: at("old")), fm.contentsEqual(atPath: at("b"), andPath: at("b")), fm.contentsEqual(atPath: at("b"), andPath: at("a")), fm.contentsEqual(atPath: at("none"), andPath: at("none"))] }
say("create", [fm.createFile(atPath: at("made"), contents: nil), fm.createFile(atPath: at("made"), contents: Data([1])), fm.createFile(atPath: at("none/made"), contents: nil), fm.createFile(atPath: at("a"), contents: nil), fm.createFile(atPath: at("closed"), contents: Data(), attributes: [.posixPermissions: 0o600])])
say("contents", ["\(fm.contents(atPath: at("made"))?.count ?? -1)", "\(fm.contents(atPath: at("none"))?.count ?? -1)", "\(fm.contents(atPath: at("a"))?.count ?? -1)"])

topic = "links "
tried("make") { try fm.createSymbolicLink(atPath: at("link"), withDestinationPath: "file"); return try fm.destinationOfSymbolicLink(atPath: at("link")) }
tried("make by url") { try fm.createSymbolicLink(at: url("link2"), withDestinationURL: url("b")); return try fm.destinationOfSymbolicLink(atPath: at("link2")) }
tried("make again") { try fm.createSymbolicLink(atPath: at("link"), withDestinationPath: "file") }
tried("to nothing") { try fm.createSymbolicLink(atPath: at("broken"), withDestinationPath: "none"); return fm.fileExists(atPath: at("broken")) }
tried("read of a file") { try fm.destinationOfSymbolicLink(atPath: at("file")) }
tried("read of nothing") { try fm.destinationOfSymbolicLink(atPath: at("none")) }
tried("type") { (try fm.attributesOfItem(atPath: at("link"))[.type] as! FileAttributeType).rawValue }
tried("resolved") { [url("link").resolvingSymlinksInPath().path, url("link2/one.txt").resolvingSymlinksInPath().path, url("broken").resolvingSymlinksInPath().path, (at("link2/c/two.txt") as NSString).resolvingSymlinksInPath] }
tried("copied") { try fm.copyItem(atPath: at("link"), toPath: at("link3")); return try fm.destinationOfSymbolicLink(atPath: at("link3")) }
tried("walk") { walk("", .skipsSubdirectoryDescendants) }
tried("hard") { try fm.linkItem(at: url("file"), to: url("hard")); return try fm.attributesOfItem(atPath: at("hard"))[.referenceCount] }
tried("hard onto") { try fm.linkItem(at: url("file"), to: url("hard")) }
tried("remove a link") { try fm.removeItem(at: url("link2")); return tree() }

topic = "attributes "
func attributes(_ p: String) throws -> [String] {
    let a = try fm.attributesOfItem(atPath: at(p))
    return a.keys.map { $0.rawValue }.sorted().filter { !["NSFileSystemFileNumber", "NSFileSystemNumber", "NSFileOwnerAccountID", "NSFileGroupOwnerAccountID", "NSFileOwnerAccountName", "NSFileGroupOwnerAccountName", "NSFileProtectionKey", "NSFileExtendedAttributes"].contains($0) }.map { k in
        let v = a[FileAttributeKey(rawValue: k)]!
        return v is Date ? k : k == "NSFileSize" && p != "file" ? k : "\(k)=\((v as? FileAttributeType)?.rawValue ?? "\(v)")"
    }
}
tried("of a file") { try attributes("file") }
tried("of a folder") { try attributes("a").filter { !$0.hasPrefix("NSFileReferenceCount") } }
tried("of nothing") { try attributes("none") }
tried("set") { try fm.setAttributes([.posixPermissions: 0o640, .modificationDate: Date(timeIntervalSince1970: 1_000_000.5)], ofItemAtPath: at("file")); let a = try fm.attributesOfItem(atPath: at("file")); return ["\(String((a[.posixPermissions] as! NSNumber).intValue, radix: 8))", "\((a[.modificationDate] as! Date).timeIntervalSince1970)", "\((a[.size] as! NSNumber).intValue)"] }
tried("set of nothing") { try fm.setAttributes([.posixPermissions: 0o640], ofItemAtPath: at("none")) }
#if !JUDGE
tried("through ns") { let d = try fm.attributesOfItem(atPath: at("file")) as NSDictionary; return ["\(d.fileSize())", "\(d.filePosixPermissions())", d.fileType() ?? "-", "\(d.fileModificationDate()?.timeIntervalSince1970 ?? 0)"] }
#endif
tried("resources") { let v = try url("file").resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .nameKey, .contentModificationDateKey, .isHiddenKey, .pathKey]); return ["\(v.fileSize ?? -1)", "\(v.isDirectory ?? true)", "\(v.isRegularFile ?? false)", "\(v.isSymbolicLink ?? true)", v.name ?? "-", "\(v.contentModificationDate?.timeIntervalSince1970 ?? 0)", "\(v.isHidden ?? true)", v.path ?? "-"] }
tried("resources of a folder") { let v = try url("b").resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey, .isRegularFileKey, .isPackageKey]); return ["\(v.fileSize ?? -1)", "\(v.isDirectory ?? false)", "\(v.isRegularFile ?? true)", "\(v.isPackage ?? true)"] }
tried("resources of a link") { let v = try url("link").resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]); return ["\(v.isDirectory ?? true)", "\(v.isRegularFile ?? true)", "\(v.isSymbolicLink ?? false)"] }
tried("resources of nothing") { try url("none").resourceValues(forKeys: [.fileSizeKey]).fileSize ?? -1 }
tried("not asked") { try url("file").resourceValues(forKeys: [.isDirectoryKey]).fileSize ?? -1 }
tried("set resources") { var u = url("file"), v = URLResourceValues(); v.contentModificationDate = Date(timeIntervalSince1970: 5000); v.isExcludedFromBackup = true; try u.setResourceValues(v); let w = try url("file").resourceValues(forKeys: [.contentModificationDateKey, .isExcludedFromBackupKey]); return ["\(w.contentModificationDate!.timeIntervalSince1970)", "\(w.isExcludedFromBackup!)"] }
tried("system") { let a = try fm.attributesOfFileSystem(forPath: at("")); return [a[.systemSize] != nil, a[.systemFreeSize] != nil, ((a[.systemSize] as? NSNumber)?.int64Value ?? 0) > ((a[.systemFreeSize] as? NSNumber)?.int64Value ?? 0)] }

topic = "data "
tried("write") { try Data("hello".utf8).write(to: url("d")); return try Data(contentsOf: url("d")).count }
tried("write atomic") { try Data("hello you".utf8).write(to: url("d"), options: .atomic); return try Data(contentsOf: url("d"), options: .mappedIfSafe).count }
tried("write over none") { try Data("x".utf8).write(to: url("d"), options: .withoutOverwriting) }
tried("write to nowhere") { try Data("x".utf8).write(to: url("none/d")) }
tried("write atomic to nowhere") { try Data("x".utf8).write(to: url("none/d"), options: .atomic) }
tried("write onto a folder") { try Data("x".utf8).write(to: url("a")) }
tried("write atomic onto a folder") { try Data("x".utf8).write(to: url("a"), options: .atomic) }
tried("write under a file") { try Data("x".utf8).write(to: url("file/x")) }
tried("write to the web") { try Data("x".utf8).write(to: URL(string: "http://a/b")!) }
tried("read nothing") { try Data(contentsOf: url("none")) }
tried("read a folder") { try Data(contentsOf: url("a")) }
tried("read under a file") { try Data(contentsOf: url("file/x")) }
tried("ns read") { try NSData(contentsOfFile: at("none"), options: []).length }
tried("ns read of nothing") { NSData(contentsOfFile: at("none")) == nil }
tried("ns write") { [NSData(data: Data("abc".utf8)).write(toFile: at("nd"), atomically: true), NSData(data: Data("abc".utf8)).write(toFile: at("none/nd"), atomically: true)] }
tried("data url") { String(decoding: try Data(contentsOf: URL(string: "data:text/plain;base64,aGk=")!), as: UTF8.self) }
tried("mutable") { let m = NSMutableData(); m.append(Data([1, 2])); m.append([3, 4] as [UInt8], length: 2); m.length = 5; return Array(m as Data) }

topic = "text "
tried("write") { try "olá\n".write(toFile: at("t"), atomically: true, encoding: .utf8); return try String(contentsOfFile: at("t"), encoding: .utf8) }
tried("write utf16") { try "olá".write(to: url("t16"), atomically: false, encoding: .utf16); return try Data(contentsOf: url("t16")).count }
tried("read utf16 by itself") { var e = String.Encoding.utf8; let s = try String(contentsOf: url("t16"), usedEncoding: &e); return "\(s) \(e.rawValue)" }
tried("read utf8 by itself") { var e = String.Encoding.ascii; let s = try String(contentsOfFile: at("t"), usedEncoding: &e); return "\(s) \(e.rawValue)" }
tried("read as ascii") { try String(contentsOfFile: at("t"), encoding: .ascii) }
tried("read as utf8 what isn't") { try Data([0xff, 0xfe, 0xfd]).write(to: url("bad")); return try String(contentsOf: url("bad"), encoding: .utf8) }
tried("write as ascii") { try "olá".write(to: url("t"), atomically: true, encoding: .ascii) }
tried("write to nowhere") { try "a".write(to: url("none/t"), atomically: true, encoding: .utf8) }
tried("write onto a folder") { try "a".write(to: url("a"), atomically: false, encoding: .utf8) }
tried("read nothing") { try String(contentsOf: url("none"), encoding: .utf8) }
tried("read a folder") { try String(contentsOfFile: at("a"), encoding: .utf8) }
tried("ns") { try NSString(contentsOfFile: at("t"), encoding: 4) }
tried("ns nothing") { try NSString(contentsOfFile: at("none"), encoding: 4) }
tried("empty") { try "".write(to: url("e"), atomically: true, encoding: .utf8); return [try String(contentsOf: url("e"), encoding: .utf8).count, try Data(contentsOf: url("e")).count] }

topic = "handle "
tried("read") { let h = try FileHandle(forReadingFrom: url("d")); defer { try? h.close() }; return [String(decoding: try h.read(upToCount: 5) ?? Data(), as: UTF8.self), "\(try h.offset())", String(decoding: try h.readToEnd() ?? Data(), as: UTF8.self), "\(try h.readToEnd()?.count ?? -1)", "\(try h.read(upToCount: 3)?.count ?? -1)"] }
tried("seek") { let h = try FileHandle(forReadingFrom: url("d")); try h.seek(toOffset: 6); return ["\(h.readDataToEndOfFile().count)", "\(try h.seekToEnd())", "\(h.offsetInFile)", "\(h.readData(ofLength: 4).count)"] }
tried("write") { let h = try FileHandle(forWritingTo: url("d")); try h.seekToEnd(); try h.write(contentsOf: Data("!".utf8)); h.write(Data("?".utf8)); try h.synchronize(); try h.close(); return try String(contentsOf: url("d"), encoding: .utf8) }
tried("truncate") { let h = try FileHandle(forUpdating: url("d")); try h.truncate(atOffset: 3); try h.write(contentsOf: Data("++".utf8)); try h.seek(toOffset: 0); let s = try h.readToEnd()!; try h.close(); return String(decoding: s, as: UTF8.self) }
tried("nothing") { try FileHandle(forReadingFrom: url("none")) }
tried("write nothing") { try FileHandle(forWritingTo: url("none")) }
tried("by path") { [FileHandle(forReadingAtPath: at("none")) == nil, FileHandle(forReadingAtPath: at("d")) != nil, FileHandle(forWritingAtPath: at("none")) == nil, FileHandle(forUpdatingAtPath: at("d")) != nil] }
tried("write to a reader") { let h = try FileHandle(forReadingFrom: url("d")); try h.write(contentsOf: Data("a".utf8)); return nil }

topic = "places "
say("now", { let was = fm.currentDirectoryPath; let yes = fm.changeCurrentDirectoryPath(base); let here = fm.fileExists(atPath: "file"), no = fm.changeCurrentDirectoryPath(at("none")); _ = fm.changeCurrentDirectoryPath(was); return [yes, here, no] }())
say("name", [fm.displayName(atPath: at("file")), fm.displayName(atPath: at("b/one.txt"))])
say("parts", fm.componentsToDisplay(forPath: "/tmp") != nil)
say("temporary", [fm.temporaryDirectory.hasDirectoryPath, NSTemporaryDirectory().hasSuffix("/")])
say("home", [NSHomeDirectory() == fm.homeDirectoryForCurrentUser.path, ("~/a" as NSString).expandingTildeInPath == NSHomeDirectory() + "/a"])
#if !JUDGE
say("home short", (NSHomeDirectory() + "/a" as NSString).abbreviatingWithTildeInPath)
#endif
say("documents", fm.urls(for: .documentDirectory, in: .userDomainMask).map { $0.path.hasSuffix("/Documents") && $0.hasDirectoryPath })
tried("url for") { let u = try fm.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: false); return [u.lastPathComponent, "\(u.hasDirectoryPath)"] }
say("relation", { var r = FileManager.URLRelationship.other; try? fm.getRelationship(&r, ofDirectoryAt: url("b"), toItemAt: url("b/c")); let a = r.rawValue; try? fm.getRelationship(&r, ofDirectoryAt: url("b"), toItemAt: url("b")); let b = r.rawValue; try? fm.getRelationship(&r, ofDirectoryAt: url("b"), toItemAt: url("file")); return [a, b, r.rawValue] }())
topic = "links followed "
for (a, b) in [("d", "ld"), ("none", "nowhere"), ("ld", "lld"), ("nowhere", "bb"), ("none/f", "deep"), ("loop", "loop"), ("../d", "d/up")] { try? fm.createDirectory(atPath: at("links/d/e"), withIntermediateDirectories: true); make("links/d/f"); try! fm.createSymbolicLink(atPath: at("links/" + b), withDestinationPath: a) }
for p in ["", "ld", "lld", "ld/f", "lld/f", "ld/none", "none", "none/x", "nowhere", "nowhere/x", "bb", "deep", "loop", "loop/x", "d/up/f", "d/up/none", "ld/../d/f", "none/../d/f", "ld/e/..", "d/./f", "d//f", "ld/", "d/e/"] {
    let s = at("links/" + p)
    say(p, [URL(fileURLWithPath: s).resolvingSymlinksInPath().path, (s as NSString).resolvingSymlinksInPath, (s as NSString).standardizingPath, URL(fileURLWithPath: s).standardizedFileURL.path].map(clean))
}
for p in ["/tmp", "/tmp/none", "/etc/hosts", "a/../b", "./a", "../a", "a/./b", "a//b/", ""] { say(p, [(p as NSString).resolvingSymlinksInPath, (p as NSString).standardizingPath]) }
try? fm.removeItem(atPath: base)
say("gone", fm.fileExists(atPath: base))
