/// What is in a text of XML, told piece by piece as it is read.
public protocol XMLParserDelegate: NSObjectProtocol {
    func parserDidStartDocument(_ parser: XMLParser)
    func parserDidEndDocument(_ parser: XMLParser)
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String])
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?)
    func parser(_ parser: XMLParser, didStartMappingPrefix prefix: String, toURI namespaceURI: String)
    func parser(_ parser: XMLParser, didEndMappingPrefix prefix: String)
    func parser(_ parser: XMLParser, foundCharacters string: String)
    func parser(_ parser: XMLParser, foundIgnorableWhitespace whitespaceString: String)
    func parser(_ parser: XMLParser, foundProcessingInstructionWithTarget target: String, data: String?)
    func parser(_ parser: XMLParser, foundComment comment: String)
    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data)
    func parser(_ parser: XMLParser, foundInternalEntityDeclarationWithName name: String, value: String?)
    func parser(_ parser: XMLParser, foundExternalEntityDeclarationWithName name: String, publicID: String?, systemID: String?)
    func parser(_ parser: XMLParser, foundUnparsedEntityDeclarationWithName name: String, publicID: String?, systemID: String?, notationName: String?)
    func parser(_ parser: XMLParser, foundNotationDeclarationWithName name: String, publicID: String?, systemID: String?)
    func parser(_ parser: XMLParser, foundElementDeclarationWithName elementName: String, model: String)
    func parser(_ parser: XMLParser, foundAttributeDeclarationWithName attributeName: String, forElement elementName: String, type: String?, defaultValue: String?)
    func parser(_ parser: XMLParser, resolveExternalEntityName name: String, systemID: String?) -> Data?
    func parser(_ parser: XMLParser, parseErrorOccurred parseError: any Error)
    func parser(_ parser: XMLParser, validationErrorOccurred validationError: any Error)
}
extension XMLParserDelegate {
    public func parserDidStartDocument(_ parser: XMLParser) {}
    public func parserDidEndDocument(_ parser: XMLParser) {}
    public func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String]) {}
    public func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {}
    public func parser(_ parser: XMLParser, didStartMappingPrefix prefix: String, toURI namespaceURI: String) {}
    public func parser(_ parser: XMLParser, didEndMappingPrefix prefix: String) {}
    public func parser(_ parser: XMLParser, foundCharacters string: String) {}
    public func parser(_ parser: XMLParser, foundIgnorableWhitespace whitespaceString: String) {}
    public func parser(_ parser: XMLParser, foundProcessingInstructionWithTarget target: String, data: String?) {}
    public func parser(_ parser: XMLParser, foundComment comment: String) {}
    public func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) { if let s = String(data: CDATABlock, encoding: .utf8) { self.parser(parser, foundCharacters: s) } }
    public func parser(_ parser: XMLParser, foundInternalEntityDeclarationWithName name: String, value: String?) {}
    public func parser(_ parser: XMLParser, foundExternalEntityDeclarationWithName name: String, publicID: String?, systemID: String?) {}
    public func parser(_ parser: XMLParser, foundUnparsedEntityDeclarationWithName name: String, publicID: String?, systemID: String?, notationName: String?) {}
    public func parser(_ parser: XMLParser, foundNotationDeclarationWithName name: String, publicID: String?, systemID: String?) {}
    public func parser(_ parser: XMLParser, foundElementDeclarationWithName elementName: String, model: String) {}
    public func parser(_ parser: XMLParser, foundAttributeDeclarationWithName attributeName: String, forElement elementName: String, type: String?, defaultValue: String?) {}
    public func parser(_ parser: XMLParser, resolveExternalEntityName name: String, systemID: String?) -> Data? { nil }
    public func parser(_ parser: XMLParser, parseErrorOccurred parseError: any Error) {}
    public func parser(_ parser: XMLParser, validationErrorOccurred validationError: any Error) {}
}

open class XMLParser: NSObject {
    public static let errorDomain = "NSXMLParserErrorDomain"
    @_foreign("NSXMLParserExternalEntityResolvingPolicy") public enum ExternalEntityResolvingPolicy: UInt, Sendable { case never, noNetwork, sameOriginOnly, always }
    /// The numbers are those of libxml2, which Apple's is made with.
    @_foreign("NSXMLParserError") public enum ErrorCode: Int, Sendable {
        case internalError = 1, outOfMemoryError, documentStartError, emptyDocumentError, prematureDocumentEndError, invalidHexCharacterRefError, invalidDecimalCharacterRefError, invalidCharacterRefError
        case invalidCharacterError = 9, characterRefAtEOFError, characterRefInPrologError, characterRefInEpilogError, characterRefInDTDError, entityRefAtEOFError, entityRefInPrologError
        case entityRefInEpilogError = 16, entityRefInDTDError, parsedEntityRefAtEOFError, parsedEntityRefInPrologError, parsedEntityRefInEpilogError, parsedEntityRefInInternalSubsetError
        case entityReferenceWithoutNameError = 22, entityReferenceMissingSemiError, parsedEntityRefNoNameError, parsedEntityRefMissingSemiError, undeclaredEntityError, unparsedEntityError = 28
        case entityIsExternalError = 29, entityIsParameterError, unknownEncodingError, encodingNotSupportedError, stringNotStartedError, stringNotClosedError, namespaceDeclarationError
        case entityNotStartedError = 36, entityNotFinishedError, lessThanSymbolInAttributeError, attributeNotStartedError, attributeNotFinishedError, attributeHasNoValueError, attributeRedefinedError
        case literalNotStartedError = 43, literalNotFinishedError, commentNotFinishedError, processingInstructionNotStartedError, processingInstructionNotFinishedError, notationNotStartedError
        case notationNotFinishedError = 49, attributeListNotStartedError, attributeListNotFinishedError, mixedContentDeclNotStartedError, mixedContentDeclNotFinishedError, elementContentDeclNotStartedError
        case elementContentDeclNotFinishedError = 55, xmlDeclNotStartedError, xmlDeclNotFinishedError, conditionalSectionNotStartedError, conditionalSectionNotFinishedError, externalSubsetNotFinishedError
        case documentTypeDeclNotFinishedError = 61, doctypeDeclNotFinishedError = 61, misplacedCDATAEndStringError, cdataNotFinishedError, misplacedXMLDeclarationError, spaceRequiredError
        case separatorRequiredError = 66, nmtokenRequiredError, nameRequiredError, pcdataRequiredError, uriRequiredError, publicIdentifierRequiredError, ltRequiredError, greaterThanSymbolRequiredError
        case gtRequiredError = 73, lessThanSlashRequiredError, ltSlashRequiredError = 74, equalExpectedError, tagNameMismatchError, unfinishedTagError, standaloneValueError, invalidEncodingNameError
        case commentContainsDoubleHyphenError = 80, invalidEncodingError, externalStandaloneEntityError, invalidConditionalSectionError, entityValueRequiredError, notWellBalancedError, extraContentError
        case invalidCharacterInEntityError = 87, parsedEntityRefInInternalError, entityRefLoopError, entityBoundaryError, invalidURIError, uriFragmentError, noDTDError = 94, delegateAbortedParseError = 512
    }

    private let bytes: [UInt8]
    private var from: URL?
    public init(data: Data) { bytes = [UInt8](data) }
    public convenience init?(contentsOf url: URL) { let d = try? Data(contentsOf: url); if d == nil, url.isFileURL { return nil }; self.init(data: d ?? Data()); from = url }
    public convenience init(stream: InputStream) {
        var all = Data(), some = [UInt8](repeating: 0, count: 65536)
        stream.open()
        while true { let n = stream.read(&some, maxLength: some.count); guard n > 0 else { break }; all.append(contentsOf: some[..<n]) }
        stream.close()
        self.init(data: all)
    }
    open weak var delegate: (any XMLParserDelegate)?
    open var shouldProcessNamespaces = false, shouldReportNamespacePrefixes = false, shouldResolveExternalEntities = false
    open var externalEntityResolvingPolicy = ExternalEntityResolvingPolicy.never, allowedExternalEntityURLs: Set<URL>?
    open private(set) var parserError: (any Error)?
    open private(set) var publicID: String?, systemID: String?
    private var text: [UInt8] = [], at = 0, stopped = false, entities: [String: String] = [:]
    /// Entities that lie elsewhere, each with its address
    private var outside: [String: String] = [:]
    /// Something was wrong; and that was of the kind after which the rest is still gone through, of which nobody hears.
    private var failed = false, quiet = false, started = false
    /// The next letters aren't told: the first ones of an entity never are, nor those after one that wasn't fetched.
    private var skips = false
    /// The entities that are being read, one in the other
    private var going: [String] = []
    /// What elements have without saying so, by their names
    private var usual: [String: [(String, String)]] = [:]
    /// Something that may declare more wasn't read.
    private var isPart = false
    private var heard: (any XMLParserDelegate)? { quiet ? nil : delegate }
    open var lineNumber: Int { !started ? 0 : 1 + text[..<min(at, text.count)].count { $0 == 10 } }
    open var columnNumber: Int {
        guard started else { return 0 }
        let t = text[..<min(at, text.count)], line = t.lastIndex(of: 10).map { $0 + 1 } ?? 0
        return t.count - line + 1 - missed.count { $0 >= line }
    }
    /// Where letters are that no column is counted for: what is after a `]]>` in a text
    private var missed: [Int] = []
    open func abortParsing() { stopped = true; parserError = NSError(domain: XMLParser.errorDomain, code: ErrorCode.delegateAbortedParseError.rawValue) }

    private struct Wrong: Error { let code: ErrorCode }
    private func tell(_ code: Int) {
        failed = true
        guard !quiet, !stopped else { return }
        let e = NSError(domain: XMLParser.errorDomain, code: code, userInfo: ["NSXMLParserErrorLineNumber": lineNumber, "NSXMLParserErrorColumn": columnNumber, "NSXMLParserErrorMessage": ""])
        parserError = e
        delegate?.parser(self, parseErrorOccurred: e)
    }
    private func goOn(_ code: Int) { tell(code); quiet = true }
    @discardableResult open func parse() -> Bool {
        (text, at, stopped, parserError, failed, quiet, started, outside) = ([], 0, false, nil, false, false, false, [:])
        (skips, going, usual, isPart, publicID, systemID) = (false, [], [:], false, nil, nil)
        // The first four bytes say how it is written.
        guard bytes.count > 3 else { parserError = NSError(domain: XMLParser.errorDomain, code: ErrorCode.internalError.rawValue); return false }
        (text, started) = (XMLParser.utf8(bytes), true)
        entities = [:]
        do { try document() } catch { if let w = error as? Wrong { tell(w.code.rawValue) } }
        if stopped { return false }
        // Whatever it was, in the end it is that somebody made it stop.
        if failed { parserError = NSError(domain: XMLParser.errorDomain, code: 111) }
        return !failed
    }
    private static let others: [String: String.Encoding] = {
        var out: [String: String.Encoding] = ["iso-8859-1": .isoLatin1, "latin1": .isoLatin1, "windows-1250": .windowsCP1250, "windows-1251": .windowsCP1251, "windows-1252": .windowsCP1252, "windows-1253": .windowsCP1253, "windows-1254": .windowsCP1254,
            "iso-8859-2": .isoLatin2, "macintosh": .macOSRoman, "shift_jis": .shiftJIS, "euc-jp": .japaneseEUC, "iso-2022-jp": .iso2022JP]
        for (n, e) in [("gb2312", 0x930), ("gbk", 0x631), ("gb18030", 0x632), ("big5", 0xA03), ("euc-kr", 0x940), ("koi8-r", 0xA02), ("koi8-u", 0xA08), ("iso-8859-15", 0x20F)] as [(String, UInt)] { out[n] = String.Encoding(rawValue: 0x80000000 | e) }
        for n in 3...10 { out["iso-8859-\(n)"] = String.Encoding(rawValue: 0x80000200 | UInt(n)) }
        for n in 5...8 { out["windows-125\(n)"] = String.Encoding(rawValue: 0x80000500 | UInt(n)) }
        return out
    }()
    /// The same text in UTF-8, by the mark it begins with or by what it says itself.
    private static func utf8(_ b: [UInt8]) -> [UInt8] {
        if b.starts(with: [0xEF, 0xBB, 0xBF]) { return Array(b[3...]) }
        if b.starts(with: [0xFE, 0xFF]) || b.starts(with: [0xFF, 0xFE]) { return String(data: Data(b), encoding: .utf16).map { Array($0.utf8) } ?? b }
        let head = String(decoding: b.prefix(200), as: UTF8.self)
        guard head.hasPrefix("<?xml"), let r = head.range(of: "encoding="), let end = head.range(of: "?>"), r.upperBound < end.lowerBound else { return b }
        let name = head[r.upperBound...].dropFirst().prefix { $0 != "\"" && $0 != "'" }.lowercased()
        return others[name].flatMap { String(data: Data(b), encoding: $0) }.map { Array($0.utf8) } ?? b
    }

    /// What the line at the top may say: what is read as it is, or what `utf8` knows.
    private static func reads(_ name: String) -> Bool {
        let n = name.lowercased()
        if ["utf-8", "utf8", "us-ascii", "ascii", "utf-16", "utf16", "utf-16le", "utf-16be"].contains(n) || others[n] != nil { return true }
        if n.contains(where: { $0.isNumber }) { unready("XML in \(name)") }
        return false
    }

    // MARK: Reading

    private func next(_ s: StaticString) -> Bool {
        let n = s.utf8CodeUnitCount
        guard at + n <= text.count else { return false }
        for i in 0..<n where text[at + i] != s.utf8Start[i] { return false }
        return true
    }
    private func isSpace(_ b: UInt8) -> Bool { b == 32 || b == 10 || b == 13 || b == 9 }
    private func space() { while at < text.count, isSpace(text[at]) { at += 1 } }
    private func until(_ s: StaticString, _ or: ErrorCode) throws -> String {
        let from = at
        while at < text.count { if next(s) { let r = String(decoding: text[from..<at], as: UTF8.self); at += s.utf8CodeUnitCount; return r.contains("\r") ? XMLParser.lines(r) : r }; at += 1 }
        throw Wrong(code: or)
    }
    private static func lines(_ s: String) -> String { s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n") }
    private func name() -> String {
        let from = at
        while at < text.count {
            let b = text[at], letter = b >= 0x80 || b == 0x3A || b == 0x5F || (b | 0x20) >= 0x61 && (b | 0x20) <= 0x7A
            guard letter || at > from && (b >= 0x30 && b <= 0x39 || b == 0x2D || b == 0x2E) else { break }
            at += 1
        }
        return String(decoding: text[from..<at], as: UTF8.self)
    }
    private static let marks = ["lt": "<", "gt": ">", "amp": "&", "apos": "'", "quot": "\""]
    private enum Named { case letters(String), entity(String) }
    /// What `&` begins, of which `at` is past.
    private func named() throws -> Named {
        if at < text.count, text[at] == 0x23 {
            at += 1
            let hex = at < text.count && text[at] == 0x78
            if hex { at += 1 }
            var n: UInt32 = 0, any = false
            while at < text.count, let d = Character(UnicodeScalar(text[at])).hexDigitValue, hex || d < 10 { n = min(n &* (hex ? 16 : 10) &+ UInt32(d), 0x110000); any = true; at += 1 }
            guard any, at < text.count, text[at] == 0x3B else { goOn((hex ? ErrorCode.invalidHexCharacterRefError : .invalidDecimalCharacterRefError).rawValue); return .letters("") }
            at += 1
            guard n == 9 || n == 10 || n == 13 || n >= 32, let u = UnicodeScalar(n) else { goOn(ErrorCode.invalidCharacterError.rawValue); return .letters("") }
            return .letters(String(Character(u)))
        }
        let n = name()
        guard !n.isEmpty else { throw Wrong(code: .nameRequiredError) }
        guard at < text.count, text[at] == 0x3B else { throw Wrong(code: .entityReferenceMissingSemiError) }
        at += 1
        return XMLParser.marks[n].map { .letters($0) } ?? .entity(n)
    }
    /// The delegate is asked, but what it gives never gets into the text. Where a list of types lies elsewhere it may be declared there.
    private func unknown(_ n: String) {
        if !isPart { _ = heard?.parser(self, resolveExternalEntityName: n, systemID: nil) }
        if systemID == nil { goOn(ErrorCode.undeclaredEntityError.rawValue) }
    }
    /// With `other` in the place of the text, until `read` is through
    private func instead<T>(_ other: [UInt8], _ name: String, _ read: () throws -> T) throws -> T? {
        guard !going.contains(name) else { goOn(ErrorCode.entityRefLoopError.rawValue); return nil }
        let was = (text, at)
        (text, at) = (other, 0)
        going.append(name)
        defer { (text, at) = was; going.removeLast() }
        return try read()
    }
    /// What `&` begins within a value
    private func reference() throws -> String {
        switch try named() {
        case .letters(let s): return s
        case .entity(let n):
            if let v = entities[n] { return try instead(Array(v.utf8), n) { try value { _ in false } } ?? "" }
            if outside[n] != nil { goOn(ErrorCode.entityIsExternalError.rawValue) } else { unknown(n) }
            return ""
        }
    }
    /// The letters of a value up to its end, every kind of space as one
    private func value(until isEnd: (UInt8) -> Bool) throws -> String {
        var v: [UInt8] = []
        while true {
            guard at < text.count, text[at] != 0x3C else {
                if at >= text.count, !going.isEmpty { return String(decoding: v, as: UTF8.self) }
                tell((at < text.count ? ErrorCode.lessThanSymbolInAttributeError : .attributeNotFinishedError).rawValue)
                throw Wrong(code: .spaceRequiredError)
            }
            let b = text[at]
            at += 1
            if isEnd(b) { return String(decoding: v, as: UTF8.self) }
            if b == 0x26 { v += try reference().utf8 } else if b == 13, at < text.count, text[at] == 10 { continue } else { v.append(isSpace(b) ? 32 : b) }
        }
    }
    private func say(_ s: String) {
        if skips { skips = false; return }
        if !s.isEmpty { heard?.parser(self, foundCharacters: s) }
    }
    /// What `&` begins among words: what stands for something else comes by itself.
    private func another(_ spaces: [String: String]) throws {
        switch try named() {
        case .letters(let s): say(s)
        case .entity(let n):
            var all = entities[n].map { Array($0.utf8) }
            if all == nil {
                guard let place = outside[n] else { return unknown(n) }
                all = fetched(place)
            }
            skips = true
            if let all { _ = try instead(all, n) { try elements(within: spaces) } }
        }
    }
    /// What lies there, if it may be fetched
    private func fetched(_ place: String) -> [UInt8]? {
        guard let u = URL(string: place, relativeTo: from)?.absoluteURL, u.scheme != nil else { return nil }
        let free: Bool
        switch externalEntityResolvingPolicy {
        case .never: free = false
        case .noNetwork: free = u.isFileURL
        case .sameOriginOnly: free = from.map { !$0.isFileURL && $0.scheme == u.scheme && $0.host == u.host && $0.port == u.port } ?? true
        case .always: free = true
        }
        guard free || allowedExternalEntityURLs?.contains(u) == true, let d = try? Data(contentsOf: u) else { return nil }
        var all = XMLParser.utf8([UInt8](d))
        if all.starts(with: "<?xml".utf8), let end = all.indices.first(where: { all[$0] == 0x3E }) { all.removeFirst(end + 1) }
        return all
    }
    private func document() throws {
        if next("<?xml"), at + 5 < text.count, isSpace(text[at + 5]) {
            let says = try until("?>", .xmlDeclNotFinishedError)
            if let r = says.range(of: "encoding="), let name = says[r.upperBound...].dropFirst().split(whereSeparator: { $0 == "'" || $0 == "\"" }).first, !XMLParser.reads(String(name)) {
                at = says.utf8.distance(from: says.startIndex, to: name.endIndex) + 1
                throw Wrong(code: .encodingNotSupportedError)
            }
        }
        heard?.parserDidStartDocument(self)
        try around(before: true)
        guard at < text.count else { throw Wrong(code: .emptyDocumentError) }
        guard text[at] == 0x3C else { throw Wrong(code: .emptyDocumentError) }
        try elements()
        if stopped { return }
        try around(before: false)
        if stopped { return }
        guard at >= text.count else { throw Wrong(code: .prematureDocumentEndError) }
        if !quiet { delegate?.parserDidEndDocument(self) }
    }
    /// What may stand before and after the one element.
    private func around(before: Bool) throws {
        while !stopped {
            space()
            if next("<!--") { try comment() } else if next("<?") { try instruction() } else if before, next("<!DOCTYPE") { try kind() } else { return }
        }
    }
    private func comment() throws {
        at += 4
        let from = at, s = try until("-->", .commentNotFinishedError), end = at
        // Two of them in a row are only for its end.
        if let two = (from..<end - 3).first(where: { text[$0] == 0x2D && text[$0 + 1] == 0x2D }) { at = two; goOn(80); at = end }
        heard?.parser(self, foundComment: s)
    }
    private func instruction() throws {
        at += 2
        let n = name()
        guard !n.isEmpty else { throw Wrong(code: .processingInstructionNotStartedError) }
        if n.lowercased() == "xml" { goOn(64) }
        space()
        let s = try until("?>", .processingInstructionNotFinishedError)
        heard?.parser(self, foundProcessingInstructionWithTarget: n, data: s.isEmpty ? nil : s)
    }
    private func quote() throws -> String {
        guard at < text.count, text[at] == 0x22 || text[at] == 0x27 else { throw Wrong(code: .literalNotStartedError) }
        at += 1
        return try text[at - 1] == 0x22 ? until("\"", .literalNotFinishedError) : until("'", .literalNotFinishedError)
    }
    /// `PUBLIC "its name" "where it lies"` or `SYSTEM "where it lies"`
    private func address() throws -> (String?, String?)? {
        let open = next("PUBLIC")
        guard open || next("SYSTEM") else { return nil }
        at += 6
        space()
        let one = try quote()
        guard open else { return (nil, one) }
        space()
        return (one, at < text.count && (text[at] == 0x22 || text[at] == 0x27) ? try quote() : nil)
    }
    private func kind() throws {
        at += 9
        space()
        _ = name()
        space()
        if let (open, place) = try address() { (publicID, systemID) = (open, place); space() }
        if at < text.count, text[at] == 0x5B {
            at += 1
            while true {
                space()
                guard at < text.count else { throw Wrong(code: .documentTypeDeclNotFinishedError) }
                if text[at] == 0x5D { at += 1; space(); break }
                if next("<!--") { try comment() } else if next("<?") { try instruction() } else if next("<!ENTITY") {
                    at += 8
                    space()
                    // One with a `%` is for the list itself.
                    let own = at < text.count && text[at] == 0x25
                    if own { at += 1; space() }
                    let n = name()
                    space()
                    if at < text.count, text[at] == 0x22 || text[at] == 0x27 {
                        let v = try letters(quote()), isNew = entities[n] == nil && outside[n] == nil
                        // An empty one is for an iPhone one that lies elsewhere.
                        if v.isEmpty {
                            if isNew, !own { outside[n] = "" }
                            if shouldResolveExternalEntities { heard?.parser(self, foundExternalEntityDeclarationWithName: n, publicID: nil, systemID: nil) }
                        } else {
                            if isNew, !own { entities[n] = v }
                            heard?.parser(self, foundInternalEntityDeclarationWithName: n, value: v)
                        }
                    } else if let (open, place) = try address() {
                        space()
                        if next("NDATA") {
                            at += 5
                            space()
                            heard?.parser(self, foundUnparsedEntityDeclarationWithName: n, publicID: open, systemID: place, notationName: name())
                        } else {
                            if entities[n] == nil, outside[n] == nil, !own { outside[n] = place }
                            if shouldResolveExternalEntities { heard?.parser(self, foundExternalEntityDeclarationWithName: n, publicID: open, systemID: place) }
                        }
                    }
                    _ = try until(">", .documentTypeDeclNotFinishedError)
                } else if next("<!NOTATION") {
                    at += 10
                    space()
                    let n = name()
                    space()
                    if let (open, place) = try address() { heard?.parser(self, foundNotationDeclarationWithName: n, publicID: open, systemID: place) }
                    _ = try until(">", .documentTypeDeclNotFinishedError)
                } else if next("<!ELEMENT") {
                    at += 9
                    space()
                    // (What it is made of an iPhone doesn't tell, nor of which kind a value is.)
                    heard?.parser(self, foundElementDeclarationWithName: name(), model: "")
                    _ = try until(">", .documentTypeDeclNotFinishedError)
                } else if next("<!ATTLIST") { at += 9; try values() } else if text[at] == 0x25 { isPart = true; _ = try until(";", .parsedEntityRefMissingSemiError) } else if next("<!") { throw Wrong(code: .internalError) } else { throw Wrong(code: .documentTypeDeclNotFinishedError) }
            }
        }
        guard at < text.count, text[at] == 0x3E else { throw Wrong(code: .documentTypeDeclNotFinishedError) }
        at += 1
    }
    /// The value of an entity, in which only letters that are told by their numbers are changed
    private func letters(_ s: String) throws -> String {
        guard s.contains("&#") else { return s }
        return try instead(Array(s.utf8), "") {
            var out: [UInt8] = []
            while at < text.count { if next("&#") { at += 1; if case .letters(let s) = try named() { out += s.utf8 } } else { out.append(text[at]); at += 1 } }
            return String(decoding: out, as: UTF8.self)
        } ?? s
    }
    /// `<!ATTLIST a k CDATA "usual" l (x|y) #REQUIRED>`
    private func values() throws {
        space()
        let element = name()
        while true {
            space()
            guard at < text.count else { throw Wrong(code: .attributeListNotFinishedError) }
            if text[at] == 0x3E { at += 1; return }
            let n = name()
            guard !n.isEmpty else { throw Wrong(code: .nameRequiredError) }
            space()
            _ = name()
            space()
            if at < text.count, text[at] == 0x28 { _ = try until(")", .attributeListNotFinishedError); space() }
            var v: String?
            if next("#REQUIRED") { at += 9 } else if next("#IMPLIED") { at += 8 } else {
                if next("#FIXED") { at += 6; space() }
                guard at < text.count, text[at] == 0x22 || text[at] == 0x27 else { throw Wrong(code: .attributeNotStartedError) }
                let mark = text[at]
                at += 1
                v = try value { $0 == mark }
            }
            if let v, !(usual[element] ?? []).contains(where: { $0.0 == n }) { usual[element, default: []].append((n, v)) }
            heard?.parser(self, foundAttributeDeclarationWithName: n, forElement: element, type: "", defaultValue: v)
        }
    }
    /// The one element of it all, or what is in an entity, `within` being the names of spaces around it
    private func elements(within outer: [String: String]? = nil) throws {
        var open: [(name: String, spaces: [String: String], new: [String])] = [], spaces = outer ?? ["xml": "http://www.w3.org/XML/1998/namespace"]
        func told(_ q: String, _ spaces: [String: String]) -> (name: String, space: String?, whole: String?) {
            guard shouldProcessNamespaces else { return (q, nil, nil) }
            guard let i = q.firstIndex(of: ":") else { return (q, spaces[""] ?? "", q) }
            guard let s = spaces[String(q[..<i])] else { return (q, "", q) }
            return (String(q[q.index(after: i)...]), s, q)
        }
        func end(_ q: String) {
            let had = open.removeLast(), t = told(q, spaces)
            heard?.parser(self, didEndElement: t.name, namespaceURI: t.space, qualifiedName: t.whole)
            if shouldReportNamespacePrefixes { for p in had.new { heard?.parser(self, didEndMappingPrefix: p) } }
            spaces = had.spaces
        }
        repeat {
            if stopped || outer != nil && open.isEmpty && at >= text.count { return }
            // (One byte alone is left where it is.)
            guard text.count - at > (open.isEmpty ? 0 : 1) else { throw Wrong(code: .prematureDocumentEndError) }
            if text[at] != 0x3C {
                if text[at] == 0x26 { at += 1; try another(spaces); continue }
                let from = at
                while at < text.count, text[at] != 0x3C, text[at] != 0x26 {
                    if next("]]>") { goOn(ErrorCode.misplacedCDATAEndStringError.rawValue); missed.append(at) } else if text[at] < 32, !isSpace(text[at]) { goOn(ErrorCode.invalidCharacterError.rawValue) }
                    at += 1
                }
                let s = String(decoding: text[from..<at], as: UTF8.self)
                say(s.contains("\r") ? XMLParser.lines(s) : s)
                continue
            }
            if next("<!--") { try comment(); continue }
            if next("<![CDATA[") { at += 9; let from = at; guard let s = try? until("]]>", .cdataNotFinishedError) else { at = from; throw Wrong(code: .prematureDocumentEndError) }; heard?.parser(self, foundCDATA: Data(s.utf8)); continue }
            if next("<?") { try instruction(); continue }
            if next("</"), !open.isEmpty {
                at += 2
                let q = name()
                space()
                guard !open.isEmpty, at < text.count, text[at] == 0x3E else { throw Wrong(code: .greaterThanSymbolRequiredError) }
                at += 1
                if open.last!.name != q { goOn(ErrorCode.tagNameMismatchError.rawValue) }
                end(q)
                continue
            }
            at += 1
            let q = name()
            guard !q.isEmpty else { throw Wrong(code: .nameRequiredError) }
            var had: [String: String] = [:], twice = false
            while true {
                let from = at
                space()
                guard at < text.count else { throw Wrong(code: .greaterThanSymbolRequiredError) }
                if next("/>") || text[at] == 0x3E { break }
                guard at > from else { throw Wrong(code: .spaceRequiredError) }
                let k = name()
                guard !k.isEmpty else { throw Wrong(code: .nameRequiredError) }
                space()
                guard at < text.count, text[at] == 0x3D else { goOn(ErrorCode.attributeHasNoValueError.rawValue); continue }
                at += 1
                space()
                guard at < text.count, text[at] == 0x22 || text[at] == 0x27 else { throw Wrong(code: .attributeNotStartedError) }
                let mark = text[at]
                at += 1
                let v = try value { $0 == mark }
                twice = twice || had[k] != nil
                if had[k] == nil { had[k] = v }
            }
            if twice { goOn(ErrorCode.attributeRedefinedError.rawValue) }
            for (k, v) in usual[q] ?? [] where had[k] == nil { had[k] = v }
            let before = spaces
            var new: [String] = []
            if shouldProcessNamespaces {
                for (k, v) in had where k == "xmlns" || k.hasPrefix("xmlns:") { let p = k == "xmlns" ? "" : String(k.dropFirst(6)); spaces[p] = v; new.append(p); had[k] = nil }
                new.sort()
                if shouldReportNamespacePrefixes { for p in new { heard?.parser(self, didStartMappingPrefix: p, toURI: spaces[p]!) } }
            }
            open.append((q, before, new))
            let t = told(q, spaces)
            heard?.parser(self, didStartElement: t.name, namespaceURI: t.space, qualifiedName: t.whole, attributes: had)
            let closed = text[at] == 0x2F
            at += closed ? 2 : 1
            if closed, !stopped { end(q) }
        } while outer != nil || !open.isEmpty
    }
}
