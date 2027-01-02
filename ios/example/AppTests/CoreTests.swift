import XCTest

/// Core Foundation as C has it: lists that count by functions of one's own, texts, dates, places, loops.
final class CoreTests: XCTestCase {
    func testListsOfObjectsAndOfNumbers() {
        var ends = kCFTypeArrayCallBacks
        let list = CFArrayCreateMutable(nil, 0, &ends)!
        for word in ["pear", "apple", "fig"] as [CFString] { CFArrayAppendValue(list, Unmanaged.passUnretained(word).toOpaque()) }
        CFArraySortValues(list, CFRange(location: 0, length: 3), { a, b, _ in CFStringCompare(Unmanaged<CFString>.fromOpaque(a!).takeUnretainedValue(), Unmanaged<CFString>.fromOpaque(b!).takeUnretainedValue(), []) }, nil)
        XCTAssertEqual(list as? [String], ["apple", "fig", "pear"])
        CFArrayExchangeValuesAtIndices(list, 0, 2)
        CFArrayRemoveValueAtIndex(list, 1)
        XCTAssertEqual(list as? [String], ["pear", "apple"])
        // Without functions it holds bare words, which needn't be objects.
        let bare = CFArrayCreateMutable(nil, 0, nil)!
        for n in [3, 1, 2] { CFArrayAppendValue(bare, UnsafeRawPointer(bitPattern: n)) }
        XCTAssertEqual(CFArrayGetFirstIndexOfValue(bare, CFRange(location: 0, length: 3), UnsafeRawPointer(bitPattern: 2)), 2)
        XCTAssertEqual(CFArrayGetCountOfValue(bare, CFRange(location: 0, length: 3), UnsafeRawPointer(bitPattern: 7)), 0)
    }
    func testDictionariesSetsAndBags() {
        var keys = kCFTypeDictionaryKeyCallBacks, values = kCFTypeDictionaryValueCallBacks
        let all = CFDictionaryCreateMutable(nil, 0, &keys, &values)!
        let one = "one" as CFString, first = 1 as CFNumber, second = 2 as CFNumber
        CFDictionaryAddValue(all, Unmanaged.passUnretained(one).toOpaque(), Unmanaged.passUnretained(first).toOpaque())
        CFDictionaryAddValue(all, Unmanaged.passUnretained(one).toOpaque(), Unmanaged.passUnretained(second).toOpaque())
        XCTAssertEqual(all as? [String: Int], ["one": 1])
        CFDictionaryReplaceValue(all, Unmanaged.passUnretained(one).toOpaque(), Unmanaged.passUnretained(second).toOpaque())
        XCTAssertEqual(all as? [String: Int], ["one": 2])
        var bags = kCFTypeBagCallBacks
        let bag = CFBagCreateMutable(nil, 0, &bags)!
        for _ in 0..<3 { CFBagAddValue(bag, Unmanaged.passUnretained(one).toOpaque()) }
        CFBagRemoveValue(bag, Unmanaged.passUnretained(one).toOpaque())
        XCTAssertEqual(CFBagGetCountOfValue(bag, Unmanaged.passUnretained(one).toOpaque()), 2)
        XCTAssertEqual(CFBagGetCount(bag), 2)
    }
    func testAHeapATreeAndBits() {
        var calls = CFBinaryHeapCallBacks(version: 0, retain: nil, release: nil, copyDescription: nil, compare: { a, b, _ in Int(bitPattern: a) < Int(bitPattern: b) ? .compareLessThan : Int(bitPattern: a) > Int(bitPattern: b) ? .compareGreaterThan : .compareEqualTo })
        let heap = CFBinaryHeapCreate(nil, 0, &calls, nil)!
        for n in [5, 2, 9, 4] { CFBinaryHeapAddValue(heap, UnsafeMutableRawPointer(bitPattern: n)) }
        var out: [Int] = []
        while CFBinaryHeapGetCount(heap) > 0 { out.append(Int(bitPattern: CFBinaryHeapGetMinimum(heap))); CFBinaryHeapRemoveMinimumValue(heap) }
        XCTAssertEqual(out, [2, 4, 5, 9])
        func leaf(_ n: Int) -> CFTree { var c = CFTreeContext(version: 0, info: UnsafeMutableRawPointer(bitPattern: n), retain: nil, release: nil, copyDescription: nil); return CFTreeCreate(nil, &c) }
        let root = leaf(1), a = leaf(2), b = leaf(3)
        CFTreeAppendChild(root, b); CFTreePrependChild(root, a)
        XCTAssertEqual(CFTreeGetChildCount(root), 2)
        XCTAssertTrue(CFTreeGetFirstChild(root) === a && CFTreeGetNextSibling(a) === b && CFTreeGetParent(b) === root && CFTreeFindRoot(a) === root)
        let bits = CFBitVectorCreateMutable(nil, 0)!
        CFBitVectorSetCount(bits, 12); CFBitVectorSetBitAtIndex(bits, 3, 1); CFBitVectorSetBits(bits, CFRange(location: 8, length: 3), 1)
        XCTAssertEqual(CFBitVectorGetCountOfBit(bits, CFRange(location: 0, length: 12), 1), 4)
        XCTAssertEqual(CFBitVectorGetLastIndexOfBit(bits, CFRange(location: 0, length: 12), 1), 10)
    }
    func testTextsInParts() {
        let text = CFStringCreateMutableCopy(nil, 0, "a-b-c" as CFString)!
        XCTAssertEqual(CFStringFindAndReplace(text, "-" as CFString, "+" as CFString, CFRange(location: 0, length: 5), []), 2)
        CFStringPad(text, "." as CFString, 8, 0)
        XCTAssertEqual(text as String, "a+b+c...")
        CFStringTrim(text, "." as CFString); CFStringUppercase(text, nil)
        XCTAssertEqual(text as String, "A+B+C")
        XCTAssertEqual(CFStringCreateArrayBySeparatingStrings(nil, text, "+" as CFString) as? [String], ["A", "B", "C"])
        XCTAssertEqual(CFStringCreateByCombiningStrings(nil, ["x", "y"] as CFArray, "/" as CFString) as String, "x/y")
        XCTAssertEqual(CFStringGetIntValue("42 and more" as CFString), 42)
        let set = CFCharacterSetCreateWithCharactersInString(nil, "xyz" as CFString)
        XCTAssertTrue(CFCharacterSetIsCharacterMember(set, 121) && !CFCharacterSetIsCharacterMember(set, 97))
    }
    func testDatesZonesAndForms() {
        let zone = CFTimeZoneCreateWithName(nil, "America/New_York" as CFString, true)!
        XCTAssertEqual(CFTimeZoneGetSecondsFromGMT(zone, 0), -18000)
        let calendar = CFCalendarCreateWithIdentifier(nil, .gregorianCalendar)!
        CFCalendarSetTimeZone(calendar, CFTimeZoneCreateWithTimeIntervalFromGMT(nil, 0))
        XCTAssertEqual(CFCalendarGetOrdinalityOfUnit(calendar, .day, .year, 86400 * 40), 41)
        let form = CFDateFormatterCreate(nil, CFLocaleCreate(nil, CFLocaleIdentifier("en_US" as CFString)), .noStyle, .noStyle)!
        CFDateFormatterSetProperty(form, CFDateFormatterKey.timeZone.rawValue, zone)
        CFDateFormatterSetFormat(form, "yyyy-MM-dd HH:mm" as CFString)
        XCTAssertEqual(CFDateFormatterCreateStringWithAbsoluteTime(nil, form, 0) as String, "2000-12-31 19:00")
        let number = CFNumberFormatterCreate(nil, CFLocaleCreate(nil, CFLocaleIdentifier("de_DE" as CFString)), .decimalStyle)!
        CFNumberFormatterSetProperty(number, .minFractionDigits, 2 as CFNumber)
        XCTAssertEqual(CFNumberFormatterCreateStringWithNumber(nil, number, 1234.5 as CFNumber) as String, "1.234,50")
    }
    func testPlacesAndLists() throws {
        let url = CFURLCreateWithString(nil, "http://me:secret@example.com:81/a%20b/c.txt?q=1#end" as CFString, nil)!
        XCTAssertEqual(CFURLCopyHostName(url) as String, "example.com")
        XCTAssertEqual(CFURLGetPortNumber(url), 81)
        XCTAssertEqual(CFURLCopyPathExtension(url) as String, "txt")
        XCTAssertEqual(CFURLCreateStringByReplacingPercentEscapes(nil, "a%20b" as CFString, "" as CFString) as String, "a b")
        let data = CFPropertyListCreateData(nil, ["a": [1, 2]] as CFDictionary, .xmlFormat_v1_0, 0, nil)!.takeRetainedValue()
        XCTAssertEqual(CFPropertyListCreateWithData(nil, data, 0, nil, nil).takeRetainedValue() as? [String: [Int]], ["a": [1, 2]])
        let id = CFUUIDCreateFromString(nil, "68753A44-4D6F-1226-9C60-0050E4C00067" as CFString)!
        XCTAssertEqual(CFUUIDGetUUIDBytes(id).byte0, 0x68)
        XCTAssertEqual(CFUUIDCreateString(nil, id) as String, "68753A44-4D6F-1226-9C60-0050E4C00067")
        XCTAssertEqual(CFGetTypeID(id), CFUUIDGetTypeID())
        XCTAssertEqual(CFCopyTypeIDDescription(CFTimeZoneGetTypeID()) as String, "CFTimeZone")
    }
    func testATimerWithAContext() {
        final class Count { var n = 0 }
        let count = Count()
        var context = CFRunLoopTimerContext(version: 0, info: Unmanaged.passUnretained(count).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        let timer = CFRunLoopTimerCreate(nil, CFAbsoluteTimeGetCurrent(), 0.01, 0, 0, { t, info in
            let count = Unmanaged<Count>.fromOpaque(info!).takeUnretainedValue()
            count.n += 1
            if count.n == 3 { CFRunLoopTimerInvalidate(t) }
        }, &context)
        CFRunLoopAddTimer(CFRunLoopGetCurrent(), timer, .defaultMode)
        CFRunLoopRunInMode(.defaultMode, 0.2, false)
        XCTAssertEqual(count.n, 3)
        XCTAssertFalse(CFRunLoopTimerIsValid(timer))
    }
    /// What a debugger says of things, their numbers and the values of names, as an iPhone has them.
    func testWhatTheySayOfThemselves() {
        func said(_ x: CFTypeRef) -> String { (CFCopyDescription(x) as String).replacingOccurrences(of: "0x[0-9a-f]+", with: "0x…", options: .regularExpression) }
        XCTAssertEqual(said(5 as CFNumber), "<CFNumber 0x… [0x…]>{value = +5, type = kCFNumberSInt64Type}")
        XCTAssertEqual(said(1.5 as CFNumber), "<CFNumber 0x… [0x…]>{value = +1.50000000000000000000, type = kCFNumberFloat64Type}")
        XCTAssertEqual(said(kCFBooleanTrue), "<CFBoolean 0x… [0x…]>{value = true}")
        XCTAssertEqual(said(CFStringCreateMutableCopy(nil, 0, "abc" as CFString)), "<CFString 0x… [0x…]>{contents = \"abc\"}")
        XCTAssertEqual(said(URL(string: "https://a.b/c")! as CFURL), "<CFURL 0x… [0x…]>{string = https://a.b/c, encoding = 134217984, base = (null)}")
        XCTAssertEqual(said(CFTimeZoneCreateWithName(nil, "America/Sao_Paulo" as CFString, true)), "America/Sao_Paulo (GMT-3) offset -10800")
        var bytes: [UInt8] = [0b1010_0101, 0xF0]
        XCTAssertEqual(said(CFBitVectorCreate(nil, &bytes, 12)), "<CFBitVector 0x… [0x…]>{count = 12, capacity = 64, objects = (\n\t0 : 101001011111\n)}")
        var two: [UnsafeRawPointer?] = [UnsafeRawPointer(bitPattern: 16), UnsafeRawPointer(bitPattern: 32)]
        XCTAssertEqual(said(CFArrayCreate(nil, &two, 2, nil)), "<CFArray 0x… [0x…]>{type = immutable, count = 2, values = (\n\t0 : <0x…>\n\t1 : <0x…>\n)}")
        XCTAssertEqual([CFRunLoopGetTypeID(), CFBundleGetTypeID(), CFReadStreamGetTypeID(), CFTreeGetTypeID(), CFUUIDGetTypeID()], [43, 31, 38, 28, 34])
        XCTAssertEqual([kCFURLNameKey, kCFURLPathKey, kCFErrorDomainPOSIX, kCFErrorDescriptionKey, kCFSocketCommandKey].map { $0! as String }, ["NSURLNameKey", "_NSURLPathKey", "NSPOSIXErrorDomain", "NSDescription", "Command"])
        XCTAssertEqual(CFStringEncodings.shiftJIS_X0213.rawValue, 1576)
        XCTAssertEqual(kCFCoreFoundationVersionNumber_iOS_9_0, 1240.1)
    }
    /// A timer keeps the time that it was given, also one that is past, until it rings.
    func testATimerWhoseTimeIsPast() {
        let past = Date(timeIntervalSinceReferenceDate: 100)
        XCTAssertEqual(Timer(fire: past, interval: 5, repeats: true) { _ in }.fireDate, past)
    }
}
