// Core Foundation's functions for strings, sets of characters and data, which are Foundation's own under other names.

public typealias ConstStr255Param = UnsafePointer<UInt8>
public typealias StringPtr = UnsafeMutablePointer<UInt8>
public typealias ConstStringPtr = UnsafePointer<UInt8>
public struct CFStringCompareFlags: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let compareCaseInsensitive = Self(rawValue: 1), compareBackwards = Self(rawValue: 4), compareAnchored = Self(rawValue: 8), compareNonliteral = Self(rawValue: 16), compareLocalized = Self(rawValue: 32)
    public static let compareNumerically = Self(rawValue: 64), compareDiacriticInsensitive = Self(rawValue: 128), compareWidthInsensitive = Self(rawValue: 256), compareForcedOrdering = Self(rawValue: 512)
    /// Foundation says it when letters are compared as they are written, Core Foundation when they aren't.
    fileprivate var own: NSString.CompareOptions { NSString.CompareOptions(rawValue: rawValue & ~48 | (contains(.compareNonliteral) ? 0 : 2)) }
    fileprivate func locale(_ l: CFLocale?) -> Locale? { contains(.compareLocalized) ? l.map { $0 as Locale } ?? .current : nil }
}
extension CFRange { var own: NSRange { NSRange(location: location, length: length) } }
private extension NSRange { var core: CFRange { CFRange(location: location == NSNotFound ? kCFNotFound : location, length: length) } }
private func order(_ c: ComparisonResult) -> CFComparisonResult { CFComparisonResult(rawValue: c.rawValue)! }
private func whole(_ s: CFString) -> CFRange { CFRange(location: 0, length: s.length) }

// MARK: To look for something and to compare

public func CFStringCompare(_ theString1: CFString!, _ theString2: CFString!, _ compareOptions: CFStringCompareFlags) -> CFComparisonResult { CFStringCompareWithOptionsAndLocale(theString1, theString2, whole(theString1), compareOptions, nil) }
public func CFStringCompareWithOptions(_ theString1: CFString!, _ theString2: CFString!, _ rangeToCompare: CFRange, _ compareOptions: CFStringCompareFlags) -> CFComparisonResult { CFStringCompareWithOptionsAndLocale(theString1, theString2, rangeToCompare, compareOptions, nil) }
public func CFStringCompareWithOptionsAndLocale(_ theString1: CFString!, _ theString2: CFString!, _ rangeToCompare: CFRange, _ compareOptions: CFStringCompareFlags, _ locale: CFLocale!) -> CFComparisonResult {
    order(theString1.compare(theString2 as String, options: compareOptions.own, range: rangeToCompare.own, locale: compareOptions.locale(locale)))
}
public func CFStringHasPrefix(_ theString: CFString!, _ prefix: CFString!) -> Bool { theString.hasPrefix(prefix as String) }
public func CFStringHasSuffix(_ theString: CFString!, _ suffix: CFString!) -> Bool { theString.hasSuffix(suffix as String) }
public func CFStringFind(_ theString: CFString!, _ stringToFind: CFString!, _ compareOptions: CFStringCompareFlags) -> CFRange { theString.range(of: stringToFind as String, options: compareOptions.own, range: whole(theString).own, locale: compareOptions.locale(nil)).core }
public func CFStringFindWithOptions(_ theString: CFString!, _ stringToFind: CFString!, _ rangeToSearch: CFRange, _ searchOptions: CFStringCompareFlags, _ result: UnsafeMutablePointer<CFRange>!) -> Bool { CFStringFindWithOptionsAndLocale(theString, stringToFind, rangeToSearch, searchOptions, nil, result) }
public func CFStringFindWithOptionsAndLocale(_ theString: CFString!, _ stringToFind: CFString!, _ rangeToSearch: CFRange, _ searchOptions: CFStringCompareFlags, _ locale: CFLocale!, _ result: UnsafeMutablePointer<CFRange>!) -> Bool {
    let r = theString.range(of: stringToFind as String, options: searchOptions.own, range: rangeToSearch.own, locale: searchOptions.locale(locale))
    if r.location == NSNotFound { return false }
    result?.pointee = r.core
    return true
}
public func CFStringFindCharacterFromSet(_ theString: CFString!, _ theSet: CFCharacterSet!, _ rangeToSearch: CFRange, _ searchOptions: CFStringCompareFlags, _ result: UnsafeMutablePointer<CFRange>!) -> Bool {
    let r = theString.rangeOfCharacter(from: theSet as CharacterSet, options: searchOptions.own, range: rangeToSearch.own)
    if r.location == NSNotFound { return false }
    result?.pointee = r.core
    return true
}
private func places(_ s: CFString, _ x: CFString, _ r: CFRange, _ o: CFStringCompareFlags) -> [NSRange] {
    var out: [NSRange] = [], left = r.own
    while left.length > 0 {
        let found = s.range(of: x as String, options: o.own, range: left, locale: o.locale(nil))
        if found.location == NSNotFound || found.length == 0 { break }
        out.append(found)
        left = o.contains(.compareBackwards) ? NSRange(location: left.location, length: found.location - left.location) : NSRange(location: found.upperBound, length: left.upperBound - found.upperBound)
    }
    return out
}
/// The ranges lie in memory that goes with the list.
public func CFStringCreateArrayWithFindResults(_ alloc: CFAllocator!, _ theString: CFString!, _ stringToFind: CFString!, _ rangeToSearch: CFRange, _ compareOptions: CFStringCompareFlags) -> CFArray! {
    let all = places(theString, stringToFind, rangeToSearch, compareOptions)
    if all.isEmpty { return nil }
    let keep: CFArrayRetainCallBack = { _, p in let new = UnsafeMutablePointer<CFRange>.allocate(capacity: 1); new.initialize(to: p!.load(as: CFRange.self)); return UnsafeRawPointer(new) }
    let drop: CFArrayReleaseCallBack = { _, p in p?.assumingMemoryBound(to: CFRange.self).deallocate() }
    let equal: CFArrayEqualCallBack = { a, b in DarwinBoolean(a!.load(as: CFRange.self) == b!.load(as: CFRange.self)) }
    let describe: CFArrayCopyDescriptionCallBack = { p in let r = p!.load(as: CFRange.self); return .passRetained("{\(r.location), \(r.length)}" as CFString) }
    var calls = CFArrayCallBacks(version: 0, retain: keep, release: drop, copyDescription: describe, equal: equal)
    let list = CFArrayCreateMutable(nil, 0, &calls)!
    for r in all { var c = r.core; CFArrayAppendValue(list, &c) }
    return list
}
public func CFStringFindAndReplace(_ theString: CFMutableString!, _ stringToFind: CFString!, _ replacementString: CFString!, _ rangeToSearch: CFRange, _ compareOptions: CFStringCompareFlags) -> CFIndex {
    let all = places(theString, stringToFind, rangeToSearch, compareOptions)
    for r in all.sorted(by: { $0.location > $1.location }) { theString.replaceCharacters(in: r, with: replacementString as String) }
    return all.count
}

// MARK: To make one

private extension CFStringEncoding { var own: String.Encoding { String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(self)) } }
/// Without a mark of the order of its bytes in front it is in the order of this machine.
private let plain: [CFStringEncoding: String.Encoding] = [0x100: .utf16LittleEndian, 0x0C00_0100: .utf32LittleEndian]
public func CFStringCreateCopy(_ alloc: CFAllocator!, _ theString: CFString!) -> CFString! { theString.copy() as? CFString }
public func CFStringCreateMutable(_ alloc: CFAllocator!, _ maxLength: CFIndex) -> CFMutableString! { NSMutableString() }
public func CFStringCreateMutableCopy(_ alloc: CFAllocator!, _ maxLength: CFIndex, _ theString: CFString!) -> CFMutableString! { NSMutableString(string: theString as String) }
public func CFStringCreateWithSubstring(_ alloc: CFAllocator!, _ str: CFString!, _ range: CFRange) -> CFString! { str.substring(with: range.own) as CFString }
public func CFStringCreateWithCharacters(_ alloc: CFAllocator!, _ chars: UnsafePointer<UniChar>!, _ numChars: CFIndex) -> CFString! { chars.map { NSString(characters: $0, length: numChars) } ?? NSString() }
public func CFStringCreateWithCString(_ alloc: CFAllocator!, _ cStr: UnsafePointer<CChar>!, _ encoding: CFStringEncoding) -> CFString! { cStr.flatMap { NSString(cString: $0, encoding: encoding.own.rawValue) } }
public func CFStringCreateWithPascalString(_ alloc: CFAllocator!, _ pStr: ConstStr255Param!, _ encoding: CFStringEncoding) -> CFString! { CFStringCreateWithBytes(alloc, pStr + 1, Int(pStr.pointee), encoding, false) }
public func CFStringCreateWithBytes(_ alloc: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ numBytes: CFIndex, _ encoding: CFStringEncoding, _ isExternalRepresentation: Bool) -> CFString! {
    let data = numBytes > 0 ? Data(bytes: bytes, count: numBytes) : Data()
    return String(data: data, encoding: isExternalRepresentation ? encoding.own : plain[encoding] ?? encoding.own) as CFString?
}
// What is handed over is read at once and freed.
public func CFStringCreateWithBytesNoCopy(_ alloc: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ numBytes: CFIndex, _ encoding: CFStringEncoding, _ isExternalRepresentation: Bool, _ contentsDeallocator: CFAllocator!) -> CFString! {
    guard let s = CFStringCreateWithBytes(alloc, bytes, numBytes, encoding, isExternalRepresentation) else { return nil }
    contentsDeallocator.own.free(UnsafeMutableRawPointer(mutating: bytes))
    return s
}
public func CFStringCreateWithCharactersNoCopy(_ alloc: CFAllocator!, _ chars: UnsafePointer<UniChar>!, _ numChars: CFIndex, _ contentsDeallocator: CFAllocator!) -> CFString! { defer { contentsDeallocator.own.free(UnsafeMutableRawPointer(mutating: chars)) }; return CFStringCreateWithCharacters(alloc, chars, numChars) }
public func CFStringCreateWithCStringNoCopy(_ alloc: CFAllocator!, _ cStr: UnsafePointer<CChar>!, _ encoding: CFStringEncoding, _ contentsDeallocator: CFAllocator!) -> CFString! {
    guard let s = CFStringCreateWithCString(alloc, cStr, encoding) else { return nil }
    contentsDeallocator.own.free(UnsafeMutableRawPointer(mutating: cStr))
    return s
}
public func CFStringCreateWithPascalStringNoCopy(_ alloc: CFAllocator!, _ pStr: ConstStr255Param!, _ encoding: CFStringEncoding, _ contentsDeallocator: CFAllocator!) -> CFString! {
    guard let s = CFStringCreateWithPascalString(alloc, pStr, encoding) else { return nil }
    contentsDeallocator.own.free(UnsafeMutableRawPointer(mutating: pStr))
    return s
}
/// On an iPhone it goes on living in the app's own memory, and the app writes there.
public func CFStringCreateMutableWithExternalCharactersNoCopy(_ alloc: CFAllocator!, _ chars: UnsafeMutablePointer<UniChar>!, _ numChars: CFIndex, _ capacity: CFIndex, _ externalCharactersAllocator: CFAllocator!) -> CFMutableString! { unready("CFStringCreateMutableWithExternalCharactersNoCopy") }
public func CFStringSetExternalCharactersNoCopy(_ theString: CFMutableString!, _ chars: UnsafeMutablePointer<UniChar>!, _ length: CFIndex, _ capacity: CFIndex) { unready("CFStringSetExternalCharactersNoCopy") }
public func CFStringCreateFromExternalRepresentation(_ alloc: CFAllocator!, _ data: CFData!, _ encoding: CFStringEncoding) -> CFString! { String(data: data as Data, encoding: encoding.own) as CFString? }
public func CFStringCreateWithFileSystemRepresentation(_ alloc: CFAllocator!, _ buffer: UnsafePointer<CChar>!) -> CFString! { buffer.flatMap { NSString(utf8String: $0) } }
private func plain(_ options: CFDictionary?) { if let options, options.count > 0 { unready("numbers in a CFString's format written by options or a locale") } }
public func CFStringCreateWithFormatAndArguments(_ alloc: CFAllocator!, _ formatOptions: CFDictionary!, _ format: CFString!, _ arguments: CVaListPointer) -> CFString! { plain(formatOptions); return NSString(format: format as String, arguments: arguments) }
public func CFStringCreateByCombiningStrings(_ alloc: CFAllocator!, _ theArray: CFArray!, _ separatorString: CFString!) -> CFString! { theArray.componentsJoined(by: separatorString as String) as CFString }
public func CFStringCreateArrayBySeparatingStrings(_ alloc: CFAllocator!, _ theString: CFString!, _ separatorString: CFString!) -> CFArray! { theString.components(separatedBy: separatorString as String) as CFArray }

// MARK: To change one

public func CFStringAppend(_ theString: CFMutableString!, _ appendedString: CFString!) { theString.append(appendedString as String) }
public func CFStringAppendCharacters(_ theString: CFMutableString!, _ chars: UnsafePointer<UniChar>!, _ numChars: CFIndex) { if numChars > 0 { theString.append(NSString(characters: chars, length: numChars) as String) } }
public func CFStringAppendCString(_ theString: CFMutableString!, _ cStr: UnsafePointer<CChar>!, _ encoding: CFStringEncoding) { if let s = CFStringCreateWithCString(nil, cStr, encoding) { theString.append(s as String) } }
public func CFStringAppendPascalString(_ theString: CFMutableString!, _ pStr: ConstStr255Param!, _ encoding: CFStringEncoding) { if let s = CFStringCreateWithPascalString(nil, pStr, encoding) { theString.append(s as String) } }
public func CFStringAppendFormatAndArguments(_ theString: CFMutableString!, _ formatOptions: CFDictionary!, _ format: CFString!, _ arguments: CVaListPointer) { plain(formatOptions); theString.append(NSString(format: format as String, arguments: arguments) as String) }
public func CFStringInsert(_ str: CFMutableString!, _ idx: CFIndex, _ insertedStr: CFString!) { str.insert(insertedStr as String, at: idx) }
public func CFStringDelete(_ theString: CFMutableString!, _ range: CFRange) { theString.deleteCharacters(in: range.own) }
public func CFStringReplace(_ theString: CFMutableString!, _ range: CFRange, _ replacement: CFString!) { theString.replaceCharacters(in: range.own, with: replacement as String) }
public func CFStringReplaceAll(_ theString: CFMutableString!, _ replacement: CFString!) { theString.setString(replacement as String) }
/// Nothing to fill it with only cuts it.
public func CFStringPad(_ theString: CFMutableString!, _ padString: CFString!, _ length: CFIndex, _ indexIntoPad: CFIndex) {
    if length <= theString.length { theString.deleteCharacters(in: NSRange(location: length, length: theString.length - length)) } else if let padString { theString.setString(theString.padding(toLength: length, withPad: padString as String, startingAt: indexIntoPad)) }
}
public func CFStringTrim(_ theString: CFMutableString!, _ trimString: CFString!) {
    let n = trimString.length
    if n == 0 { return }
    while theString.hasPrefix(trimString as String) { theString.deleteCharacters(in: NSRange(location: 0, length: n)) }
    while theString.hasSuffix(trimString as String) { theString.deleteCharacters(in: NSRange(location: theString.length - n, length: n)) }
}
public func CFStringTrimWhitespace(_ theString: CFMutableString!) { theString.setString(theString.trimmingCharacters(in: .whitespacesAndNewlines)) }
public func CFStringFold(_ theString: CFMutableString!, _ theFlags: CFStringCompareFlags, _ theLocale: CFLocale!) { theString.setString(theString.folding(options: theFlags.own, locale: theLocale as Locale?)) }
public enum CFStringNormalizationForm: CFIndex, Sendable { case D, KD, C, KC }
public func CFStringNormalize(_ theString: CFMutableString!, _ theForm: CFStringNormalizationForm) {
    theString.setString(switch theForm {
    case .D: theString.decomposedStringWithCanonicalMapping
    case .KD: theString.decomposedStringWithCompatibilityMapping
    case .C: theString.precomposedStringWithCanonicalMapping
    case .KC: theString.precomposedStringWithCompatibilityMapping
    })
}

// MARK: What is in one

public func CFStringGetDoubleValue(_ str: CFString!) -> Double { str.doubleValue }
public func CFStringGetIntValue(_ str: CFString!) -> Int32 { str.intValue }
public func CFStringIsSurrogateHighCharacter(_ character: UniChar) -> Bool { character >> 10 == 0x36 }
public func CFStringIsSurrogateLowCharacter(_ character: UniChar) -> Bool { character >> 10 == 0x37 }
public func CFStringGetLongCharacterForSurrogatePair(_ surrogateHigh: UniChar, _ surrogateLow: UniChar) -> UTF32Char { (UTF32Char(surrogateHigh) &- 0xD800) << 10 &+ (UTF32Char(surrogateLow) &- 0xDC00) &+ 0x10000 }
/// Whether it took two; one that needn't two is in the first.
@discardableResult public func CFStringGetSurrogatePairForLongCharacter(_ character: UTF32Char, _ surrogates: UnsafeMutablePointer<UniChar>!) -> Bool {
    guard (0x10000...0x10FFFF).contains(character) else { if character < 0x10000 { surrogates?[0] = UniChar(character) }; return false }
    if let surrogates { (surrogates[0], surrogates[1]) = (UniChar(0xD800 + (character - 0x10000) >> 10), UniChar(0xDC00 + character & 0x3FF)) }
    return true
}
public func CFStringGetLineBounds(_ theString: CFString!, _ range: CFRange, _ lineBeginIndex: UnsafeMutablePointer<CFIndex>!, _ lineEndIndex: UnsafeMutablePointer<CFIndex>!, _ contentsEndIndex: UnsafeMutablePointer<CFIndex>!) { theString.getLineStart(lineBeginIndex, end: lineEndIndex, contentsEnd: contentsEndIndex, for: range.own) }
public func CFStringGetParagraphBounds(_ string: CFString!, _ range: CFRange, _ parBeginIndex: UnsafeMutablePointer<CFIndex>!, _ parEndIndex: UnsafeMutablePointer<CFIndex>!, _ contentsEndIndex: UnsafeMutablePointer<CFIndex>!) { string.getParagraphStart(parBeginIndex, end: parEndIndex, contentsEnd: contentsEndIndex, for: range.own) }
public typealias _Pieces = (UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar, UniChar)
/// For who goes through a string letter by letter: 64 of them at a time.
public struct CFStringInlineBuffer {
    public var buffer: _Pieces, theString: Unmanaged<CFString>!, directUniCharBuffer: UnsafePointer<UniChar>!, directCStringBuffer: UnsafePointer<CChar>!, rangeToBuffer = CFRange(), bufferedRangeStart: CFIndex = 0, bufferedRangeEnd: CFIndex = 0
    public init() { buffer = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
    public init(buffer: _Pieces, theString: Unmanaged<CFString>!, directUniCharBuffer: UnsafePointer<UniChar>!, directCStringBuffer: UnsafePointer<CChar>!, rangeToBuffer: CFRange, bufferedRangeStart: CFIndex, bufferedRangeEnd: CFIndex) {
        (self.buffer, self.theString, self.directUniCharBuffer, self.directCStringBuffer) = (buffer, theString, directUniCharBuffer, directCStringBuffer)
        (self.rangeToBuffer, self.bufferedRangeStart, self.bufferedRangeEnd) = (rangeToBuffer, bufferedRangeStart, bufferedRangeEnd)
    }
}
public func CFStringInitInlineBuffer(_ str: CFString!, _ buf: UnsafeMutablePointer<CFStringInlineBuffer>!, _ range: CFRange) { (buf.pointee.theString, buf.pointee.rangeToBuffer, buf.pointee.directUniCharBuffer, buf.pointee.directCStringBuffer, buf.pointee.bufferedRangeStart, buf.pointee.bufferedRangeEnd) = (.passUnretained(str), range, nil, nil, 0, 0) }
/// Places count from where its range begins, and out of it there is a 0.
public func CFStringGetCharacterFromInlineBuffer(_ buf: UnsafeMutablePointer<CFStringInlineBuffer>!, _ idx: CFIndex) -> UniChar {
    let all = buf.pointee.rangeToBuffer
    if idx < 0 || idx >= all.length { return 0 }
    return withUnsafeMutableBytes(of: &buf.pointee.buffer) { raw in
        let p = raw.baseAddress!.assumingMemoryBound(to: UniChar.self)
        if idx < buf.pointee.bufferedRangeStart || idx >= buf.pointee.bufferedRangeEnd {
            // A few before it too, for who goes back
            let from = max(0, idx - 4), to = min(all.length, from + 64)
            buf.pointee.theString.takeUnretainedValue().getCharacters(p, range: NSRange(location: all.location + from, length: to - from))
            (buf.pointee.bufferedRangeStart, buf.pointee.bufferedRangeEnd) = (from, to)
        }
        return p[idx - buf.pointee.bufferedRangeStart]
    }
}

// MARK: As bytes

/// How many letters went, and how many bytes they are. A letter that the encoding hasn't ends it, or is `lossByte` if that isn't 0; one that has no room ends it too.
public func CFStringGetBytes(_ theString: CFString!, _ range: CFRange, _ encoding: CFStringEncoding, _ lossByte: UInt8, _ isExternalRepresentation: Bool, _ buffer: UnsafeMutablePointer<UInt8>!, _ maxBufLen: CFIndex, _ usedBufLen: UnsafeMutablePointer<CFIndex>!) -> CFIndex {
    let e = plain[encoding] ?? encoding.own
    var n = 0, letters = 0
    func put(_ b: [UInt8]) -> Bool {
        if buffer != nil { if n + b.count > maxBufLen { return false }; for (i, x) in b.enumerated() { buffer[n + i] = x } }
        n += b.count
        return true
    }
    defer { usedBufLen?.pointee = n }
    if isExternalRepresentation, let mark: [UInt8] = encoding == 0x100 ? [0xFF, 0xFE] : encoding == 0x0C00_0100 ? [0xFF, 0xFE, 0, 0] : nil, !put(mark) { return 0 }
    let text = theString.substring(with: range.own)
    if let all = bytesOf(text, e, false), buffer == nil || n + all.count <= maxBufLen { _ = put(all); return range.length }
    for c in text.unicodeScalars {
        let k = UTF16.width(c)
        guard let b = bytesOf(String(c), e, false) ?? (lossByte == 0 ? nil : Array(repeating: lossByte, count: k)), put(b) else { break }
        letters += k
    }
    return letters
}
/// Ends with a 0, for which there has to be room.
public func CFStringGetCString(_ theString: CFString!, _ buffer: UnsafeMutablePointer<CChar>!, _ bufferSize: CFIndex, _ encoding: CFStringEncoding) -> Bool {
    if bufferSize < 1 { return false }
    var n = 0
    let done = buffer.withMemoryRebound(to: UInt8.self, capacity: bufferSize) { CFStringGetBytes(theString, whole(theString), encoding, 0, false, $0, bufferSize - 1, &n) }
    buffer[done == theString.length ? n : 0] = 0
    return done == theString.length
}
public func CFStringGetPascalString(_ theString: CFString!, _ buffer: StringPtr!, _ bufferSize: CFIndex, _ encoding: CFStringEncoding) -> Bool {
    if bufferSize < 1 { return false }
    var n = 0
    let done = CFStringGetBytes(theString, whole(theString), encoding, 0, false, buffer + 1, min(255, bufferSize - 1), &n) == theString.length
    buffer[0] = done ? UInt8(n) : 0
    return done
}
public func CFStringGetPascalStringPtr(_ theString: CFString!, _ encoding: CFStringEncoding) -> ConstStringPtr! { nil }
public func CFStringCreateExternalRepresentation(_ alloc: CFAllocator!, _ theString: CFString!, _ encoding: CFStringEncoding, _ lossByte: UInt8) -> CFData! {
    var n = 0
    guard CFStringGetBytes(theString, whole(theString), encoding, lossByte, true, nil, 0, &n) == theString.length else { return nil }
    let d = NSMutableData(length: n)!
    _ = CFStringGetBytes(theString, whole(theString), encoding, lossByte, true, d.mutableBytes.assumingMemoryBound(to: UInt8.self), n, nil)
    return d.copy() as? CFData
}
public func CFStringGetFileSystemRepresentation(_ string: CFString!, _ buffer: UnsafeMutablePointer<CChar>!, _ maxBufLen: CFIndex) -> Bool { CFStringGetCString(string.decomposedStringWithCanonicalMapping as CFString, buffer, maxBufLen, CFStringBuiltInEncodings.UTF8.rawValue) }
public func CFStringGetMaximumSizeOfFileSystemRepresentation(_ string: CFString!) -> CFIndex { string.length * 9 + 1 }

// MARK: Sets of characters

public typealias CFCharacterSet = NSCharacterSet
public typealias CFMutableCharacterSet = NSMutableCharacterSet
public enum CFCharacterSetPredefinedSet: CFIndex, Sendable { case control = 1, whitespace, whitespaceAndNewline, decimalDigit, letter, lowercaseLetter, uppercaseLetter, nonBase, decomposable, alphaNumeric, punctuation, illegal, capitalizedLetter, symbol, newline }
public func CFCharacterSetGetPredefined(_ theSetIdentifier: CFCharacterSetPredefinedSet) -> CFCharacterSet! {
    let all: CharacterSet = switch theSetIdentifier {
    case .control: .controlCharacters
    case .whitespace: .whitespaces
    case .whitespaceAndNewline: .whitespacesAndNewlines
    case .decimalDigit: .decimalDigits
    case .letter: .letters
    case .lowercaseLetter: .lowercaseLetters
    case .uppercaseLetter: .uppercaseLetters
    case .nonBase: .nonBaseCharacters
    case .decomposable: .decomposables
    case .alphaNumeric: .alphanumerics
    case .punctuation: .punctuationCharacters
    case .illegal: .illegalCharacters
    case .capitalizedLetter: .capitalizedLetters
    case .symbol: .symbols
    case .newline: .newlines
    }
    return all as NSCharacterSet
}
private func range(_ r: CFRange) -> CharacterSet { CharacterSet((r.location..<r.location + r.length).lazy.compactMap { Unicode.Scalar(UInt32($0)) }) }
public func CFCharacterSetCreateCopy(_ alloc: CFAllocator!, _ theSet: CFCharacterSet!) -> CFCharacterSet! { theSet.copy() as? CFCharacterSet }
public func CFCharacterSetCreateInvertedSet(_ alloc: CFAllocator!, _ theSet: CFCharacterSet!) -> CFCharacterSet! { theSet.inverted as NSCharacterSet }
public func CFCharacterSetCreateWithCharactersInRange(_ alloc: CFAllocator!, _ theRange: CFRange) -> CFCharacterSet! { range(theRange) as NSCharacterSet }
public func CFCharacterSetCreateWithCharactersInString(_ alloc: CFAllocator!, _ theString: CFString!) -> CFCharacterSet! { NSCharacterSet(charactersIn: theString as String) }
public func CFCharacterSetCreateWithBitmapRepresentation(_ alloc: CFAllocator!, _ theData: CFData!) -> CFCharacterSet! { NSCharacterSet(bitmapRepresentation: theData as Data) }
public func CFCharacterSetCreateBitmapRepresentation(_ alloc: CFAllocator!, _ theSet: CFCharacterSet!) -> CFData! { theSet.bitmapRepresentation as CFData }
public func CFCharacterSetCreateMutable(_ alloc: CFAllocator!) -> CFMutableCharacterSet! { NSMutableCharacterSet() }
public func CFCharacterSetCreateMutableCopy(_ alloc: CFAllocator!, _ theSet: CFCharacterSet!) -> CFMutableCharacterSet! { theSet.mutableCopy() as? CFMutableCharacterSet }
public func CFCharacterSetHasMemberInPlane(_ theSet: CFCharacterSet!, _ thePlane: CFIndex) -> Bool { (0...16).contains(thePlane) && theSet.held.hasMember(inPlane: UInt8(thePlane)) }
public func CFCharacterSetIsCharacterMember(_ theSet: CFCharacterSet!, _ theChar: UniChar) -> Bool { theSet.characterIsMember(theChar) }
public func CFCharacterSetIsLongCharacterMember(_ theSet: CFCharacterSet!, _ theChar: UTF32Char) -> Bool { theSet.longCharacterIsMember(theChar) }
public func CFCharacterSetIsSupersetOfSet(_ theSet: CFCharacterSet!, _ theOtherset: CFCharacterSet!) -> Bool { theSet.held.isSuperset(of: theOtherset.held) }
public func CFCharacterSetAddCharactersInRange(_ theSet: CFMutableCharacterSet!, _ theRange: CFRange) { theSet.held.formUnion(range(theRange)) }
public func CFCharacterSetRemoveCharactersInRange(_ theSet: CFMutableCharacterSet!, _ theRange: CFRange) { theSet.held.subtract(range(theRange)) }
public func CFCharacterSetAddCharactersInString(_ theSet: CFMutableCharacterSet!, _ theString: CFString!) { theSet.addCharacters(in: theString as String) }
public func CFCharacterSetRemoveCharactersInString(_ theSet: CFMutableCharacterSet!, _ theString: CFString!) { theSet.removeCharacters(in: theString as String) }
public func CFCharacterSetUnion(_ theSet: CFMutableCharacterSet!, _ theOtherSet: CFCharacterSet!) { theSet.held.formUnion(theOtherSet.held) }
public func CFCharacterSetIntersect(_ theSet: CFMutableCharacterSet!, _ theOtherSet: CFCharacterSet!) { theSet.held.formIntersection(theOtherSet.held) }
public func CFCharacterSetInvert(_ theSet: CFMutableCharacterSet!) { theSet.held.invert() }

// MARK: Data

public struct CFDataSearchFlags: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let backwards = Self(rawValue: 1), anchored = Self(rawValue: 2) }
/// What is given up goes by who allocated it, once nobody has the data.
public func CFDataCreateWithBytesNoCopy(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ bytesDeallocator: CFAllocator!) -> CFData! { let a = bytesDeallocator.own; return NSData(bytesNoCopy: UnsafeMutableRawPointer(mutating: bytes), length: length) { p, _ in a.free(p) } }
public func CFDataFind(_ theData: CFData!, _ dataToFind: CFData!, _ searchRange: CFRange, _ compareOptions: CFDataSearchFlags) -> CFRange { theData.range(of: dataToFind as Data, options: NSData.SearchOptions(rawValue: compareOptions.rawValue), in: searchRange.own).core }
public func CFDataDeleteBytes(_ theData: CFMutableData!, _ range: CFRange) { theData.replaceBytes(in: range.own, withBytes: nil, length: 0) }
public func CFDataReplaceBytes(_ theData: CFMutableData!, _ range: CFRange, _ newBytes: UnsafePointer<UInt8>!, _ newLength: CFIndex) { theData.replaceBytes(in: range.own, withBytes: newBytes, length: newLength) }
public func CFDataIncreaseLength(_ theData: CFMutableData!, _ extraLength: CFIndex) { theData.increaseLength(by: extraLength) }

// MARK: Strings with looks

public func CFAttributedStringGetTypeID() -> CFTypeID { 62 }
public func CFAttributedStringCreateCopy(_ alloc: CFAllocator!, _ aStr: CFAttributedString!) -> CFAttributedString! { aStr.copy() as? CFAttributedString }
public func CFAttributedStringCreateWithSubstring(_ alloc: CFAllocator!, _ aStr: CFAttributedString!, _ range: CFRange) -> CFAttributedString! { aStr.attributedSubstring(from: range.own) }
private func told<T>(_ to: UnsafeMutablePointer<CFRange>?, _ ask: (NSRangePointer) -> T) -> T { var r = NSRange(location: 0, length: 0); defer { to?.pointee = r.core }; return ask(&r) }
public func CFAttributedStringGetAttribute(_ aStr: CFAttributedString!, _ loc: CFIndex, _ attrName: CFString!, _ effectiveRange: UnsafeMutablePointer<CFRange>!) -> CFTypeRef! { told(effectiveRange) { aStr.attribute(NSAttributedString.Key(rawValue: attrName as String), at: loc, effectiveRange: $0) } as CFTypeRef? }
public func CFAttributedStringGetAttributes(_ aStr: CFAttributedString!, _ loc: CFIndex, _ effectiveRange: UnsafeMutablePointer<CFRange>!) -> CFDictionary! { told(effectiveRange) { aStr.attributes(at: loc, effectiveRange: $0) } as CFDictionary }
public func CFAttributedStringGetAttributeAndLongestEffectiveRange(_ aStr: CFAttributedString!, _ loc: CFIndex, _ attrName: CFString!, _ inRange: CFRange, _ longestEffectiveRange: UnsafeMutablePointer<CFRange>!) -> CFTypeRef! { told(longestEffectiveRange) { aStr.attribute(NSAttributedString.Key(rawValue: attrName as String), at: loc, longestEffectiveRange: $0, in: inRange.own) } as CFTypeRef? }
public func CFAttributedStringGetAttributesAndLongestEffectiveRange(_ aStr: CFAttributedString!, _ loc: CFIndex, _ inRange: CFRange, _ longestEffectiveRange: UnsafeMutablePointer<CFRange>!) -> CFDictionary! { told(longestEffectiveRange) { aStr.attributes(at: loc, longestEffectiveRange: $0, in: inRange.own) } as CFDictionary }
public func CFAttributedStringGetMutableString(_ aStr: CFMutableAttributedString!) -> CFMutableString! { aStr.mutableString }
public func CFAttributedStringReplaceAttributedString(_ aStr: CFMutableAttributedString!, _ range: CFRange, _ replacement: CFAttributedString!) { aStr.replaceCharacters(in: range.own, with: replacement) }
public func CFAttributedStringGetBidiLevelsAndResolvedDirections(_ attributedString: CFAttributedString!, _ range: CFRange, _ baseDirection: Int8, _ bidiLevels: UnsafeMutablePointer<UInt8>!, _ baseDirections: UnsafeMutablePointer<UInt8>!) -> Bool { unready("CFAttributedStringGetBidiLevelsAndResolvedDirections") }
public func CFAttributedStringGetStatisticalWritingDirections(_ attributedString: CFAttributedString!, _ range: CFRange, _ baseDirection: Int8, _ bidiLevels: UnsafeMutablePointer<UInt8>!, _ baseDirections: UnsafeMutablePointer<UInt8>!) -> Bool { unready("CFAttributedStringGetStatisticalWritingDirections") }
