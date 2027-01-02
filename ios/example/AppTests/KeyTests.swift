import XCTest

private final class Keyed: NSObject {
    @objc dynamic var age = 3, name = "a", nick: String? = "n"
    @objc func getSlow() -> String { "slow" }
    @objc func method() -> String { "method" }
    @objc func countOfParts() -> Int { 3 }
    @objc(objectInPartsAtIndex:) func part(at i: Int) -> Any { "p\(i)" }
    @objc func validateAge(_ value: AutoreleasingUnsafeMutablePointer<AnyObject?>) throws {
        guard let n = value.pointee as? Int else { return }
        if n < 0 { throw NSError(domain: "age", code: n) }
        value.pointee = min(n, 120) as NSNumber
    }
    var without: [String] = []
    override func setNilValueForKey(_ key: String) { without.append(key) }
    @objc func add(_ word: String) { name += word }
}
private final class Newer: NSObject, NSCoding {
    override init() {}
    func encode(with coder: NSCoder) {}
    init?(coder: NSCoder) {}
    override class func classFallbacksForKeyedArchiver() -> [String] { ["Older"] }
    override class func classForKeyedUnarchiver() -> AnyClass { Instead.self }
}
private final class Instead: NSObject, NSCoding {
    override init() {}
    func encode(with coder: NSCoder) {}
    init?(coder: NSCoder) {}
}
/// What every object does by itself: values by their keys, checks of them, messages by name.
final class KeyTests: XCTestCase {
    func testMethodsAreReadAsKeys() {
        let one = Keyed()
        XCTAssertEqual(one.value(forKey: "slow") as? String, "slow")
        XCTAssertEqual(one.value(forKey: "method") as? String, "method")
        XCTAssertEqual(one.value(forKey: "parts") as? [String], ["p0", "p1", "p2"])
        XCTAssertEqual((one.value(forKey: "parts") as? NSArray)?.count, 3)
    }
    func testNothingForANumberIsAsked() {
        let one = Keyed()
        one.setValue(nil, forKey: "age"); one.setValue(nil, forKey: "nick")
        XCTAssertEqual(one.without, ["age"])
        XCTAssertEqual(one.age, 3)
        XCTAssertNil(one.nick)
    }
    func testValuesAreChecked() throws {
        let one = Keyed()
        var value: AnyObject? = 200 as NSNumber
        try one.validateValue(&value, forKey: "age")
        XCTAssertEqual(value as? Int, 120)
        value = -1 as NSNumber
        XCTAssertThrowsError(try one.validateValue(&value, forKeyPath: "self.age")) { XCTAssertEqual(($0 as NSError).code, -1) }
        value = "b" as NSString
        try one.validateValue(&value, forKey: "name")
        XCTAssertEqual(value as? String, "b")
    }
    func testWhoWatchesIsSeen() {
        let one = Keyed()
        XCTAssertNil(one.observationInfo)
        let token = one.observe(\.age) { _, _ in }
        XCTAssertNotNil(one.observationInfo)
        token.invalidate()
        XCTAssertNil(one.observationInfo)
    }
    func testAMessageForAnotherThread() {
        let one = Keyed()
        one.perform(#selector(Keyed.add(_:)), on: .main, with: "b", waitUntilDone: true)
        XCTAssertEqual(one.name, "ab")
        one.performSelector(onMainThread: #selector(Keyed.add(_:)), with: "c", waitUntilDone: false)
        XCTAssertEqual(one.name, "ab")
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        XCTAssertEqual(one.name, "abc")
    }
    func testAClassIsReadAsAnother() throws {
        let data = try NSKeyedArchiver.archivedData(withRootObject: Newer(), requiringSecureCoding: false)
        let list = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        XCTAssertTrue((list["$objects"] as? [Any] ?? []).contains { ($0 as? [String: Any])?["$classhints"] as? [String] == ["Older"] })
        let reader = try NSKeyedUnarchiver(forReadingFrom: data)
        reader.requiresSecureCoding = false
        XCTAssertTrue(reader.decodeObject(forKey: NSKeyedArchiveRootObjectKey) is Instead)
    }
    func testVersionsOfClasses() {
        XCTAssertEqual(Keyed.version(), 0)
        Keyed.setVersion(4)
        XCTAssertEqual(Keyed.version(), 4)
        XCTAssertEqual(KeyTests.version(), 0)
    }
}
