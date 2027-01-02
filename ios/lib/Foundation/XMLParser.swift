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
    public init(data: Data) { bytes = [UInt8](data) }
    public convenience init?(contentsOf url: URL) { let d = try? Data(contentsOf: url); if d == nil, url.isFileURL { return nil }; self.init(data: d ?? Data()) }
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
    /// Something was wrong; and that was of the kind after which the rest is still gone through, of which nobody hears.
    private var failed = false, quiet = false, started = false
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
        (text, at, stopped, parserError, failed, quiet, started) = ([], 0, false, nil, false, false, false)
        // The first four bytes say how it is written.
        guard bytes.count > 3 else { parserError = NSError(domain: XMLParser.errorDomain, code: ErrorCode.internalError.rawValue); return false }
        (text, started) = (XMLParser.utf8(bytes), true)
        entities = ["lt": "<", "gt": ">", "amp": "&", "apos": "'", "quot": "\""]
        do { try document() } catch { if let w = error as? Wrong { tell(w.code.rawValue) } }
        if stopped { return false }
        // Whatever it was, in the end it is that somebody made it stop.
        if failed { parserError = NSError(domain: XMLParser.errorDomain, code: 111) }
        return !failed
    }
    private static let others: [String: String.Encoding] = ["iso-8859-1": .isoLatin1, "latin1": .isoLatin1, "windows-1252": .windowsCP1252, "iso-8859-2": .isoLatin2, "macintosh": .macOSRoman]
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
    /// What `&` begins, of which `at` is past.
    private func reference() throws -> String {
        if at < text.count, text[at] == 0x23 {
            at += 1
            let hex = at < text.count && text[at] == 0x78
            if hex { at += 1 }
            var n: UInt32 = 0, any = false
            while at < text.count, let d = Character(UnicodeScalar(text[at])).hexDigitValue, hex || d < 10 { n = min(n &* (hex ? 16 : 10) &+ UInt32(d), 0x110000); any = true; at += 1 }
            guard any, at < text.count, text[at] == 0x3B else { goOn((hex ? ErrorCode.invalidHexCharacterRefError : .invalidDecimalCharacterRefError).rawValue); return "" }
            at += 1
            guard n == 9 || n == 10 || n == 13 || n >= 32, let u = UnicodeScalar(n) else { goOn(ErrorCode.invalidCharacterError.rawValue); return "" }
            return String(Character(u))
        }
        let n = name()
        guard !n.isEmpty else { throw Wrong(code: .nameRequiredError) }
        guard at < text.count, text[at] == 0x3B else { throw Wrong(code: .entityReferenceMissingSemiError) }
        at += 1
        guard let v = entities[n] else { goOn(ErrorCode.undeclaredEntityError.rawValue); return "" }
        return v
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
        heard?.parserDidEndDocument(self)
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
    private func kind() throws {
        at += 9
        space()
        _ = name()
        space()
        if next("PUBLIC") { at += 6; space(); publicID = try quote(); space(); systemID = try quote(); space() } else if next("SYSTEM") { at += 6; space(); systemID = try quote(); space() }
        if at < text.count, text[at] == 0x5B {
            at += 1
            while true {
                space()
                guard at < text.count else { throw Wrong(code: .documentTypeDeclNotFinishedError) }
                if text[at] == 0x5D { at += 1; space(); break }
                if next("<!--") { try comment() } else if next("<?") { try instruction() } else if next("<!ENTITY") {
                    at += 8
                    space()
                    let n = name()
                    space()
                    if at < text.count, text[at] == 0x22 || text[at] == 0x27 {
                        let v = try quote()
                        if entities[n] == nil { entities[n] = v }
                        heard?.parser(self, foundInternalEntityDeclarationWithName: n, value: v)
                    }
                    _ = try until(">", .documentTypeDeclNotFinishedError)
                } else if next("<!") { _ = try until(">", .documentTypeDeclNotFinishedError) } else { throw Wrong(code: .documentTypeDeclNotFinishedError) }
            }
        }
        guard at < text.count, text[at] == 0x3E else { throw Wrong(code: .documentTypeDeclNotFinishedError) }
        at += 1
    }
    private func elements() throws {
        var open: [(name: String, spaces: [String: String], new: [String])] = [], spaces = ["xml": "http://www.w3.org/XML/1998/namespace"]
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
            if stopped { return }
            // (One byte alone is left where it is.)
            guard text.count - at > (open.isEmpty ? 0 : 1) else { throw Wrong(code: .prematureDocumentEndError) }
            if text[at] != 0x3C {
                // Words; what stands for something else comes by itself.
                if text[at] == 0x26 { at += 1; let s = try reference(); heard?.parser(self, foundCharacters: s); continue }
                let from = at
                while at < text.count, text[at] != 0x3C, text[at] != 0x26 {
                    if next("]]>") { goOn(ErrorCode.misplacedCDATAEndStringError.rawValue); missed.append(at) } else if text[at] < 32, !isSpace(text[at]) { goOn(ErrorCode.invalidCharacterError.rawValue) }
                    at += 1
                }
                let s = String(decoding: text[from..<at], as: UTF8.self)
                heard?.parser(self, foundCharacters: s.contains("\r") ? XMLParser.lines(s) : s)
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
                var v: [UInt8] = []
                while true {
                    guard at < text.count, text[at] != 0x3C else {
                        tell((at < text.count ? ErrorCode.lessThanSymbolInAttributeError : .attributeNotFinishedError).rawValue)
                        throw Wrong(code: .spaceRequiredError)
                    }
                    let b = text[at]
                    at += 1
                    if b == mark { break }
                    if b == 0x26 { v += try reference().utf8 } else if b == 13, at < text.count, text[at] == 10 { continue } else { v.append(isSpace(b) ? 32 : b) }
                }
                twice = twice || had[k] != nil
                if had[k] == nil { had[k] = String(decoding: v, as: UTF8.self) }
            }
            if twice { goOn(ErrorCode.attributeRedefinedError.rawValue) }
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
        } while !open.isEmpty
    }
}
