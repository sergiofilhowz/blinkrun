// Data and its slices, base64, IndexSet, IndexPath, NSRange, UUID.
func hex(_ d: Data) -> String { d.map { String($0, radix: 16) }.joined(separator: " ") }
var r = Seeded(s: 5)
topic = "data "
do {
    let d = Data([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]), s = d[3..<8]
    say("slice", ["\(s.startIndex)", "\(s.endIndex)", "\(s.count)", hex(s), "\(s[4])", hex(s.dropFirst(2)), hex(s.prefix(2)), hex(s.suffix(2)), hex(s[5...]), "\(s.first ?? 0)", "\(s.last ?? 0)", "\(s.dropFirst().startIndex)", "\(Data(s).startIndex)"])
    say("sub", [hex(d.subdata(in: 2..<5)), "\(s.subdata(in: 4..<6).startIndex)", hex(s.subdata(in: 4..<6))])
    say("equal", [s == Data([3, 4, 5, 6, 7]), s.hashValue == Data([3, 4, 5, 6, 7]).hashValue, d == s, s.elementsEqual([3, 4, 5, 6, 7]), Data() == Data([]), [s: 1][Data([3, 4, 5, 6, 7])] == 1])
    say("text", [d.description, s.description, Data().description, Data([1]).description, "\(d as NSData)", "\(Data(repeating: 7, count: 30) as NSData)"])
    var m = s; m[3] = 99; m.append(1); m.append(contentsOf: [2, 3]); m.append(Data([4])); say("written", [hex(m), hex(s), hex(d), "\(m.startIndex)", "\(m.count)"])
    m.removeFirst(); say("without first", ["\(m.startIndex)", hex(m)]); m.removeLast(2); say("without last", hex(m)); m.insert(50, at: m.startIndex + 1); say("inserted", hex(m)); m.remove(at: m.startIndex); say("removed", hex(m))
    var a = d; a.replaceSubrange(2..<4, with: [7, 7, 7, 7]); say("replaced", hex(a)); a.replaceSubrange(0..<6, with: Data()); say("cut", hex(a)); a.replaceSubrange(1..<1, with: Data([9, 9])); say("put", hex(a)); a.resetBytes(in: 0..<2); say("reset", hex(a)); a.removeSubrange(1..<3); say("removed range", hex(a)); a.count = 9; say("longer", hex(a)); a.count = 2; say("shorter", hex(a)); a.removeAll(); say("none", a.count)
    a.append(contentsOf: "héy".utf8); say("utf8", hex(a)); a += [1, 2]; say("plus", hex(a)); say("sum", hex(Data([1]) + Data([2]) + [3])); a.reserveCapacity(100); a.removeAll(keepingCapacity: true); say("kept", a.isEmpty)
    say("made", [hex(Data(repeating: 3, count: 4)), hex(Data(count: 3)), hex(Data([1, 2] as ArraySlice)), hex(Data("ab".utf8)), hex(Data([UInt8](5...8))), hex("é".data(using: .utf8)!), hex(Data(capacity: 5)), hex(Data(d.reversed())), hex(Data(d.lazy.map { $0 * 2 }))])
    say("find", ["\(d.firstIndex(of: 5) ?? -1)", "\(s.firstIndex(of: 5) ?? -1)", "\(d.firstIndex(of: 50) ?? -1)", "\(d.contains(3))", "\(d.range(of: Data([4, 5])).map { "\($0)" } ?? "nil")", "\(d.range(of: Data([4, 6])).map { "\($0)" } ?? "nil")", "\(s.range(of: Data([6, 7])).map { "\($0)" } ?? "nil")", "\(Data([1, 2, 1, 2]).range(of: Data([1, 2]), options: .backwards).map { "\($0)" } ?? "nil")", "\(Data([1, 2, 1, 2]).range(of: Data([1, 2]), in: 1..<4).map { "\($0)" } ?? "nil")", "\(d.range(of: Data([0]), options: .anchored).map { "\($0)" } ?? "nil")", "\(d.range(of: Data()).map { "\($0)" } ?? "nil")", "\(d.starts(with: [0, 1]))"])
    say("parts", d.split(separator: 5).map(hex)); say("parts begin", d.split(separator: 5).map { $0.startIndex }); say("sorted", [Array(Data([3, 1, 2]).sorted()), Array(Data([3, 1, 2]).reversed())])
    say("bytes", [d.withUnsafeBytes { $0.count }, d.withUnsafeBytes { Int($0.loadUnaligned(fromByteOffset: 0, as: UInt32.self)) }, s.withUnsafeBytes { (p: UnsafeRawBufferPointer) in Int(p[0]) }, s.withUnsafeBytes { (p: UnsafeRawBufferPointer) in p.reduce(0) { $0 + Int($1) } }])
    var w = Data(count: 4); w.withUnsafeMutableBytes { $0.storeBytes(of: UInt32(0x01020304).bigEndian, as: UInt32.self) }; say("stored", hex(w))
    var c = [UInt8](repeating: 0, count: 6); s.copyBytes(to: &c, count: 3); say("copied", c); c.withUnsafeMutableBufferPointer { p in _ = d.copyBytes(to: p, from: 4..<8) }; say("copied from", c)
    say("words", [withUnsafeBytes(of: UInt16(258).bigEndian) { hex(Data($0)) }, hex(Data(bytes: [1, 2, 3], count: 2))])
    say("indexes", ["\(d.index(after: 2))", "\(d.index(2, offsetBy: 3))", "\(d.distance(from: 1, to: 6))", "\(d.indices)", "\(s.indices)", "\(d.index(5, offsetBy: 9, limitedBy: 10).map { "\($0)" } ?? "nil")"])
    var seen: [Int] = []; d.enumerateBytes { b, i, stop in seen.append(b.count); seen.append(i) }; say("enumerated", seen)
    say("coded", [String(decoding: try! JSONEncoder().encode([s]), as: UTF8.self), hex(try! JSONDecoder().decode([Data].self, from: Data("[\"AwQF\"]".utf8))[0])])
}
for i in 0..<300 {
    // The same steps over Data and over an array of bytes.
    var d = Data((0..<Int.random(in: 0...20, using: &r)).map { _ in UInt8.random(in: 0...255, using: &r) }), steps = ""
    for _ in 0..<5 {
        let k = Int.random(in: 0...7, using: &r), n = d.count, x = Int.random(in: 0...n, using: &r), y = Int.random(in: x...n, using: &r), z = d.startIndex
        switch k {
        case 0: d = d[(z + x)..<(z + y)]
        case 1: d.append(UInt8(x))
        case 2: d.replaceSubrange((z + x)..<(z + y), with: [1, 2])
        case 3: d.removeSubrange((z + x)..<(z + y))
        case 4: if x < n { d[z + x] = 255 }
        case 5: d.append(d.prefix(x))
        case 6: d = Data(d)
        default: d = d.dropFirst(x)
        }
        steps += "\(k)"
    }
    say("steps \(i) \(steps)", "\(d.startIndex) \(hex(d)) \(d.base64EncodedString())")
}
topic = "base64 "
for n in 0...8 { let d = Data((0..<n).map { UInt8($0 * 37 & 255) }), s = d.base64EncodedString(); say("\(n)", [s, "\(Data(base64Encoded: s) == d)", hex(d.base64EncodedData())]) }
for s in ["", "=", "==", "a", "aa", "aaa", "aaaa", "aa==", "aa=", "aaa=", "aa===", "aa==aa==", "aaaa=", "aaaa====", "a a a a", "aaaa\n", "\naaaa", "aa\r\n==", "aa=\n=", "a-_a", "a+/a", "aa!a", "é", "aaaaa", "ab==", "abc=", "aaaaaa==x", "=aaa", "a=aa", "!!!!", "a!", "aa=!=", "aa==!", "aa==a", "aaa=aaaa", "aaaa=a", "aaaa==aaaa", "aaaaa===", "aaaa\n=", "===", "aa!==", "aa=!!=!", "\n", "\n\n"] {
    say("'\(s)'".replacingOccurrences(of: "\n", with: "_").replacingOccurrences(of: "\r", with: "."), [Data(base64Encoded: s), Data(base64Encoded: s, options: .ignoreUnknownCharacters), Data(base64Encoded: Data(s.utf8)), Data(base64Encoded: Data(s.utf8), options: .ignoreUnknownCharacters)].map { $0.map(hex) ?? "nil" })
}
let long = Data((0..<120).map { UInt8($0) })
for (n, o) in [("64", Data.Base64EncodingOptions.lineLength64Characters), ("76", .lineLength76Characters), ("64 cr", [.lineLength64Characters, .endLineWithCarriageReturn]), ("64 lf", [.lineLength64Characters, .endLineWithLineFeed]), ("64 both", [.lineLength64Characters, .endLineWithLineFeed, .endLineWithCarriageReturn]), ("lf", .endLineWithLineFeed)] { say("lines \(n)", long.base64EncodedString(options: o)); say("lines of 48 \(n)", long.prefix(48).base64EncodedString(options: o)) }

topic = "indexes "
do {
    var s = IndexSet([1, 2, 3, 7, 10, 11]); say("runs", [s.rangeView.map { "\($0)" }, ["\(s.count)", "\(s.first ?? -1)", "\(s.last ?? -1)", "\(s.isEmpty)", s.description, "\(Array(s))"]])
    s.insert(8); s.remove(2); s.insert(integersIn: 9..<10); say("changed", s.rangeView.map { "\($0)" }); s.shift(startingAt: 7, by: 3); say("shifted", s.rangeView.map { "\($0)" }); s.shift(startingAt: 12, by: -2); say("shifted back", s.rangeView.map { "\($0)" })
    say("around", [s.integerGreaterThan(3) ?? -1, s.integerLessThan(3) ?? -1, s.integerGreaterThanOrEqualTo(3) ?? -1, s.integerLessThanOrEqualTo(2) ?? -1, s.integerGreaterThan(100) ?? -1, s.count(in: 2..<11)])
    say("sets", [IndexSet(1...5).union(IndexSet(4...8)), IndexSet(1...5).intersection(IndexSet(4...8)), IndexSet(1...5).subtracting(IndexSet(3...3)), IndexSet(1...5).symmetricDifference(IndexSet(4...8))].map { $0.rangeView.map { "\($0)" }.joined(separator: " ") })
    say("has", [s.contains(1), s.contains(integersIn: 10..<12), s.intersects(integersIn: 4..<11), s.contains(integersIn: 100..<100), IndexSet() == IndexSet([]), IndexSet([1, 2]) == IndexSet(1...2)])
    say("filtered", Array(IndexSet(1...20).filteredIndexSet { $0 % 3 == 0 })); say("mapped", IndexSet(1...3).map { $0 * 2 }); say("reversed", Array(IndexSet(1...3).reversed()))
    for i in 0..<200 {
        var a = IndexSet(), all = Set<Int>()
        for _ in 0..<12 { let x = Int.random(in: 0...20, using: &r), n = Int.random(in: 0...5, using: &r); if Bool.random(using: &r) { a.insert(integersIn: x..<(x + n)); all.formUnion(x..<(x + n)) } else { a.remove(integersIn: x..<(x + n)); all.subtract(x..<(x + n)) } }
        say("random \(i)", "\(a.rangeView.map { "\($0.lowerBound)-\($0.upperBound)" }.joined(separator: " ")) \(Array(a) == all.sorted())")
    }
    say("coded", { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return String(decoding: try! e.encode(["a": IndexSet([1, 2, 5])]), as: UTF8.self) }())
}
topic = "path "
do {
    var p = IndexPath(indexes: [1, 2, 3]); say("one", ["\(p.count)", "\(p[1])", p.description, p.debugDescription, "\(p.dropLast())", "\(p.appending(4))", "\(IndexPath(index: 5))", "\(IndexPath())"])
    p.append(9); p[0] = 7; say("changed", ["\(p)", "\(p < IndexPath(indexes: [7, 3]))", "\(p.compare(IndexPath(indexes: [7, 2])).rawValue)", "\(p == [7, 2, 3, 9])", "\(p.starts(with: [7, 2]))", "\(p[1...])", "\(p + [1])"])
    say("sorted", [IndexPath(indexes: [1, 2]), IndexPath(indexes: [1]), IndexPath(indexes: [0, 9]), IndexPath(indexes: [1, 1, 5])].sorted().map { "\($0)" }); say("set", Set([IndexPath(indexes: [1, 2]), IndexPath(indexes: [1, 2])]).count)
    say("coded", String(decoding: try! JSONEncoder().encode([IndexPath(indexes: [1, 2])]), as: UTF8.self))
}
topic = "range "
do {
    let t = "a👍é e\u{301}b", n = NSRange(t.startIndex..., in: t); say("whole", "\(n)"); say("in", (0...n.length).map { i in (0...(n.length - i)).map { l in Range(NSRange(location: i, length: l), in: t).map { String(t[$0]) } ?? "nil" }.joined(separator: "|") })
    say("maths", ["\(NSUnionRange(NSRange(location: 1, length: 2), NSRange(location: 5, length: 1)))", "\(NSIntersectionRange(NSRange(location: 1, length: 4), NSRange(location: 3, length: 9)))", "\(NSIntersectionRange(NSRange(location: 1, length: 1), NSRange(location: 3, length: 9)))", "\(NSRange(location: 1, length: 4).intersection(NSRange(location: 9, length: 1)).map { "\($0)" } ?? "nil")", "\(NSMaxRange(NSRange(location: 1, length: 4)))", "\(NSRange(3..<7))", "\(NSRange(3...7))", "\(NSLocationInRange(5, NSRange(location: 1, length: 4)))", "\(NSRangeFromString("{4, 5}"))", "\(Range(NSRange(location: 2, length: 2)).map { "\($0)" } ?? "nil")", "\(Range(NSRange(location: NSNotFound, length: 0)).map { "\($0)" } ?? "nil")", "\(NSRange(location: NSNotFound, length: 0))", NSStringFromRange(NSRange(location: 1, length: 2)), "\(NSRange(location: 1, length: 2) == NSRange(1..<3))"])
    for s in ["{4, 5}", "4 5", "", "a7b8", "12", "{-1, 2}"] { say("read '\(s)'", "\(NSRange(s).map { "\($0)" } ?? "nil") \(NSRangeFromString(s))") }
}
topic = "uuid "
for s in ["12345678-1234-1234-1234-1234567890ab", "12345678-1234-1234-1234-1234567890AB", "123456781234123412341234567890ab", "{12345678-1234-1234-1234-1234567890ab}", "12345678-1234-1234-1234-1234567890a", "12345678-1234-1234-1234-1234567890abc", " 12345678-1234-1234-1234-1234567890ab", "", "g2345678-1234-1234-1234-1234567890ab", "12345678-1234-1234-12341-234567890ab"] { say("'\(s)'", UUID(uuidString: s).map { "\($0) \($0.uuidString) \($0.debugDescription)" } ?? "nil") }
do { let u = UUID(), v = u.uuidString; say("made", [v.count == 36, Array(v)[14] == "4", "89AB".contains(Array(v)[19]), u == UUID(uuidString: v), u != UUID(), UUID(uuid: u.uuid) == u, u.hashValue == UUID(uuid: u.uuid).hashValue]); say("order", [UUID(uuidString: "00000000-0000-0000-0000-000000000001")! < UUID(uuidString: "00000000-0000-0000-0000-000000000002")!]); say("coded", String(decoding: try! JSONEncoder().encode([UUID(uuidString: "12345678-1234-1234-1234-1234567890ab")!]), as: UTF8.self)) }
