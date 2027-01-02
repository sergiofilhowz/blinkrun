@_exported import Foundation

// Tags that are held to the phone. A simulator has nothing that reads them: nothing is available, and a session ends at once. What a tag says can be put together and read.

public let NFCErrorDomain = "NFCError"
public struct NFCReaderError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NFCErrorDomain }
    @_foreign("NFCReaderErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol {
        public typealias _ErrorType = NFCReaderError
        case readerErrorUnsupportedFeature = 1, readerErrorSecurityViolation, readerErrorInvalidParameter, readerErrorInvalidParameterLength, readerErrorParameterOutOfBound, readerErrorRadioDisabled, readerErrorIneligible, readerErrorAccessNotAccepted
        case readerTransceiveErrorTagConnectionLost = 100, readerTransceiveErrorRetryExceeded, readerTransceiveErrorTagResponseError, readerTransceiveErrorSessionInvalidated, readerTransceiveErrorTagNotConnected, readerTransceiveErrorPacketTooLong
        case readerSessionInvalidationErrorUserCanceled = 200, readerSessionInvalidationErrorSessionTimeout, readerSessionInvalidationErrorSessionTerminatedUnexpectedly, readerSessionInvalidationErrorSystemIsBusy, readerSessionInvalidationErrorFirstNDEFTagRead
        case tagCommandConfigurationErrorInvalidParameters = 300, ndefReaderSessionErrorTagNotWritable = 400, ndefReaderSessionErrorTagUpdateFailure, ndefReaderSessionErrorTagSizeTooSmall, ndefReaderSessionErrorZeroLengthMessage
    }
}
private func cant() -> NSError { NSError(domain: NFCErrorDomain, code: 1, userInfo: [NSLocalizedDescriptionKey: "Feature not supported"]) }

@_foreign public enum NFCTypeNameFormat: UInt8, Sendable { case empty, nfcWellKnown, media, absoluteURI, nfcExternal, unknown, unchanged }
@_foreign public enum NFCNDEFStatus: UInt, Sendable { case notSupported = 1, readWrite, readOnly }
private let starts = ["", "http://www.", "https://www.", "http://", "https://", "tel:", "mailto:", "ftp://anonymous:anonymous@", "ftp://ftp.", "ftps://", "sftp://", "smb://", "nfs://", "ftp://", "dav://", "news:", "telnet://", "imap:", "rtsp://", "urn:", "pop:", "sip:", "sips:", "tftp:", "btspp://", "btl2cap://", "btgoep://", "tcpobex://", "irdaobex://", "file://", "urn:epc:id:", "urn:epc:tag:", "urn:epc:pat:", "urn:epc:raw:", "urn:epc:", "urn:nfc:"]
open class NFCNDEFPayload: NSObject, NSSecureCoding, @unchecked Sendable {
    open var typeNameFormat: NFCTypeNameFormat, type: Data, identifier: Data, payload: Data
    public init(format f: NFCTypeNameFormat, type t: Data, identifier i: Data, payload p: Data) { (typeNameFormat, type, identifier, payload) = (f, t, i, p) }
    public convenience init(format f: NFCTypeNameFormat, type t: Data, identifier i: Data, payload p: Data, chunkSize: Int) { self.init(format: f, type: t, identifier: i, payload: p) }
    /// A link, whose beginning is one byte if it is a usual one
    open class func wellKnownTypeURIPayload(url u: URL) -> Self? { wellKnownTypeURIPayload(string: u.absoluteString) }
    open class func wellKnownTypeURIPayload(string s: String) -> Self? {
        guard URL(string: s) != nil else { return nil }
        let i = starts.indices.dropFirst().filter { s.hasPrefix(starts[$0]) }.max { starts[$0].count < starts[$1].count } ?? 0
        return unsafeDowncast(NFCNDEFPayload(format: .nfcWellKnown, type: Data("U".utf8), identifier: Data(), payload: Data([UInt8(i)]) + Data(s.dropFirst(starts[i].count).utf8)), to: Self.self)
    }
    open class func wellKnownTypeTextPayload(string s: String, locale l: Locale) -> Self? {
        let of = Data((l.language.languageCode?.identifier ?? "en").utf8)
        return unsafeDowncast(NFCNDEFPayload(format: .nfcWellKnown, type: Data("T".utf8), identifier: Data(), payload: Data([UInt8(of.count)]) + of + Data(s.utf8)), to: Self.self)
    }
    open func wellKnownTypeURIPayload() -> URL? {
        guard typeNameFormat == .nfcWellKnown, type == Data("U".utf8), let k = payload.first, Int(k) < starts.count else { return nil }
        return String(data: payload.dropFirst(), encoding: .utf8).flatMap { URL(string: starts[Int(k)] + $0) }
    }
    open func wellKnownTypeTextPayload() -> (String?, Locale?) {
        guard typeNameFormat == .nfcWellKnown, type == Data("T".utf8), let k = payload.first, payload.count > Int(k & 63) else { return (nil, nil) }
        let n = Int(k & 63), rest = payload.dropFirst(1 + n)
        return (String(data: Data(rest), encoding: k & 128 == 0 ? .utf8 : .utf16), String(data: Data(payload.dropFirst().prefix(n)), encoding: .ascii).map { Locale(identifier: $0) })
    }
    var bytes: Data {
        let short = payload.count < 256
        var d = Data([typeNameFormat.rawValue | (short ? 16 : 0) | (identifier.isEmpty ? 0 : 8), UInt8(truncatingIfNeeded: type.count)])
        if short { d.append(UInt8(payload.count)) } else { for k in [24, 16, 8, 0] { d.append(UInt8(truncatingIfNeeded: payload.count >> k)) } }
        if !identifier.isEmpty { d.append(UInt8(truncatingIfNeeded: identifier.count)) }
        return d + type + identifier + payload
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NFCNDEFPayload)?.bytes == bytes }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(bytes, forKey: "bytes") }
    public required init?(coder c: NSCoder) { guard let d = c.decodeObject(forKey: "bytes") as? Data, let p = NFCNDEFMessage(data: d)?.records.first else { return nil }; (typeNameFormat, type, identifier, payload) = (p.typeNameFormat, p.type, p.identifier, p.payload) }
}
open class NFCNDEFMessage: NSObject, NSSecureCoding, @unchecked Sendable {
    open var records: [NFCNDEFPayload]
    public init(records r: [NFCNDEFPayload]) { records = r }
    public convenience init(NDEFRecords r: [NFCNDEFPayload]) { self.init(records: r) }
    /// Records one after the other: what each is, how long its parts are, and the parts
    public init?(data d: Data) {
        let b = [UInt8](d)
        var i = 0, all: [NFCNDEFPayload] = []
        func part(_ n: Int) -> Data? { guard n >= 0, i + n <= b.count else { return nil }; defer { i += n }; return Data(b[i..<i + n]) }
        while i < b.count {
            let k = b[i]; i += 1
            guard let t = part(1)?.first, let n = k & 16 != 0 ? part(1).map({ Int($0[0]) }) : part(4).map({ $0.reduce(0) { $0 << 8 | Int($1) } }), let own = k & 8 != 0 ? part(1).map({ Int($0[0]) }) : 0, let f = NFCTypeNameFormat(rawValue: k & 7), let type = part(Int(t)), let id = part(own), let p = part(n) else { return nil }
            all.append(NFCNDEFPayload(format: f, type: type, identifier: id, payload: p))
            if k & 64 != 0 { break }
        }
        guard !all.isEmpty else { return nil }
        records = all
    }
    open var length: Int { records.reduce(0) { $0 + $1.bytes.count } }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NFCNDEFMessage)?.records == records }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(records, forKey: "records") }
    public required init?(coder c: NSCoder) { records = c.decodeObject(forKey: "records") as? [NFCNDEFPayload] ?? [] }
}

@objc public protocol NFCReaderSessionProtocol: NSObjectProtocol { var isReady: Bool { get }; var alertMessage: String { get set }; func begin(); func invalidate(); func invalidate(errorMessage: String) }
open class NFCReaderSession: NSObject, NFCReaderSessionProtocol, @unchecked Sendable {
    let queue: DispatchQueue
    init(_ q: DispatchQueue?) { queue = q ?? .main }
    /// Who asked is told once that there is nothing that reads.
    private var isOver = false
    func over(_ e: NSError) {}
    open class var readingAvailable: Bool { false }
    public let sessionQueue = DispatchQueue(label: "com.apple.CoreNFC.session")
    open var isReady: Bool { false }
    open var alertMessage = ""
    private func end(_ e: NSError) { if isOver { return }; isOver = true; queue.async { self.over(e) } }
    open func begin() { end(cant()) }
    open func invalidate() { end(NSError(domain: NFCErrorDomain, code: 200, userInfo: [NSLocalizedDescriptionKey: "Session invalidated by user"])) }
    open func invalidate(errorMessage: String) { invalidate() }
}
public protocol NFCNDEFReaderSessionDelegate: NSObjectProtocol {
    func readerSession(_ s: NFCNDEFReaderSession, didInvalidateWithError: any Error)
    func readerSession(_ s: NFCNDEFReaderSession, didDetectNDEFs: [NFCNDEFMessage])
    func readerSession(_ s: NFCNDEFReaderSession, didDetect: [any NFCNDEFTag])
    func readerSessionDidBecomeActive(_ s: NFCNDEFReaderSession)
}
extension NFCNDEFReaderSessionDelegate { public func readerSession(_ s: NFCNDEFReaderSession, didDetect: [any NFCNDEFTag]) {}; public func readerSessionDidBecomeActive(_ s: NFCNDEFReaderSession) {} }
open class NFCNDEFReaderSession: NFCReaderSession, @unchecked Sendable {
    public private(set) weak var delegate: (any NFCNDEFReaderSessionDelegate)?
    public init(delegate d: any NFCNDEFReaderSessionDelegate, queue q: DispatchQueue?, invalidateAfterFirstRead: Bool) { delegate = d; super.init(q) }
    override func over(_ e: NSError) { delegate?.readerSession(self, didInvalidateWithError: NFCReaderError(_nsError: e)) }
    open func restartPolling() {}
    open func connect(to t: any NFCNDEFTag, completionHandler f: @escaping ((any Error)?) -> Void) { f(cant()) }
    open func connect(to t: any NFCNDEFTag) async throws { throw cant() }
}
public protocol NFCNDEFTag: NSObjectProtocol {
    var isAvailable: Bool { get }
    func queryNDEFStatus(completionHandler: @escaping (NFCNDEFStatus, Int, (any Error)?) -> Void)
    func readNDEF(completionHandler: @escaping (NFCNDEFMessage?, (any Error)?) -> Void)
    func writeNDEF(_ m: NFCNDEFMessage, completionHandler: @escaping ((any Error)?) -> Void)
    func writeLock(completionHandler: @escaping ((any Error)?) -> Void)
}
extension NFCNDEFTag {
    public func queryNDEFStatus() async throws -> (NFCNDEFStatus, Int) { try await withCheckedThrowingContinuation { c in queryNDEFStatus { s, n, e in if let e { c.resume(throwing: e) } else { c.resume(returning: (s, n)) } } } }
    public func readNDEF() async throws -> NFCNDEFMessage { try await withCheckedThrowingContinuation { c in readNDEF { m, e in if let m { c.resume(returning: m) } else { c.resume(throwing: e ?? cant()) } } } }
    public func writeNDEF(_ m: NFCNDEFMessage) async throws { try await withCheckedThrowingContinuation { c in writeNDEF(m) { e in if let e { c.resume(throwing: e) } else { c.resume() } } } as Void }
    public func writeLock() async throws { try await withCheckedThrowingContinuation { c in writeLock { e in if let e { c.resume(throwing: e) } else { c.resume() } } } as Void }
}

// MARK: Tags of each kind

@_foreign public enum NFCTagType: UInt, Sendable { case ISO15693 = 1, feliCa, iso7816Compatible, miFare }
public protocol __NFCTag: NSObjectProtocol { var type: NFCTagType { get }; var isAvailable: Bool { get } }
@_foreign public enum NFCMiFareFamily: UInt, Sendable { case unknown = 1, ultralight, plus, desfire }
public typealias NFCISO15693RequestFlag = NFCISO15693RequestFlags
public struct NFCISO15693RequestFlags: OptionSet, Sendable { public let rawValue: UInt8; public init(rawValue: UInt8) { self.rawValue = rawValue }; public static let dualSubCarriers = Self(rawValue: 1), highDataRate = Self(rawValue: 2), protocolExtension = Self(rawValue: 8), select = Self(rawValue: 16), address = Self(rawValue: 32), option = Self(rawValue: 64) }
open class NFCISO7816APDU: NSObject, NSCopying, @unchecked Sendable {
    public let instructionClass: UInt8, instructionCode: UInt8, p1Parameter: UInt8, p2Parameter: UInt8, data: Data?, expectedResponseLength: Int
    public init(instructionClass a: UInt8, instructionCode b: UInt8, p1Parameter c: UInt8, p2Parameter d: UInt8, data e: Data, expectedResponseLength n: Int) { (instructionClass, instructionCode, p1Parameter, p2Parameter, data, expectedResponseLength) = (a, b, c, d, e, n) }
    public init?(data d: Data) {
        let b = [UInt8](d)
        guard b.count >= 4 else { return nil }
        (instructionClass, instructionCode, p1Parameter, p2Parameter) = (b[0], b[1], b[2], b[3])
        if b.count == 4 { (data, expectedResponseLength) = (nil, -1) } else if b.count == 5 { (data, expectedResponseLength) = (nil, b[4] == 0 ? 256 : Int(b[4])) } else {
            let n = Int(b[4])
            guard b.count == 5 + n || b.count == 6 + n else { return nil }
            (data, expectedResponseLength) = (Data(b[5..<5 + n]), b.count == 5 + n ? -1 : b[5 + n] == 0 ? 256 : Int(b[5 + n]))
        }
    }
    open func copy(with z: NSZone? = nil) -> Any { self }
}
public protocol NFCISO7816Tag: NFCNDEFTag { var initialSelectedAID: String { get }; var identifier: Data { get }; var historicalBytes: Data? { get }; var applicationData: Data? { get }; var proprietaryApplicationDataCoding: Bool { get }; func sendCommand(apdu: NFCISO7816APDU, completionHandler: @escaping (Data, UInt8, UInt8, (any Error)?) -> Void) }
extension NFCISO7816Tag { public func sendCommand(apdu: NFCISO7816APDU) async throws -> (Data, UInt8, UInt8) { try await withCheckedThrowingContinuation { c in sendCommand(apdu: apdu) { d, a, b, e in if let e { c.resume(throwing: e) } else { c.resume(returning: (d, a, b)) } } } } }
public protocol NFCMiFareTag: NFCNDEFTag { var mifareFamily: NFCMiFareFamily { get }; var identifier: Data { get }; var historicalBytes: Data? { get }; func sendMiFareCommand(commandPacket: Data, completionHandler: @escaping (Data, (any Error)?) -> Void); func sendMiFareISO7816Command(_ a: NFCISO7816APDU, completionHandler: @escaping (Data, UInt8, UInt8, (any Error)?) -> Void) }
extension NFCMiFareTag { public func sendMiFareCommand(commandPacket p: Data) async throws -> Data { try await withCheckedThrowingContinuation { c in sendMiFareCommand(commandPacket: p) { d, e in if let e { c.resume(throwing: e) } else { c.resume(returning: d) } } } } }
public protocol NFCFeliCaTag: NFCNDEFTag { var currentSystemCode: Data { get }; var currentIDm: Data { get }; func sendFeliCaCommand(commandPacket: Data, completionHandler: @escaping (Data, (any Error)?) -> Void) }
public protocol NFCISO15693Tag: NFCNDEFTag { var identifier: Data { get }; var icManufacturerCode: Int { get }; var icSerialNumber: Data { get } }
public enum NFCTag: @unchecked Sendable {
    case feliCa(any NFCFeliCaTag), iso7816(any NFCISO7816Tag), iso15693(any NFCISO15693Tag), miFare(any NFCMiFareTag)
    public var isAvailable: Bool { switch self { case .feliCa(let t): t.isAvailable; case .iso7816(let t): t.isAvailable; case .iso15693(let t): t.isAvailable; case .miFare(let t): t.isAvailable } }
}
public protocol NFCTagReaderSessionDelegate: NSObjectProtocol { func tagReaderSession(_ s: NFCTagReaderSession, didInvalidateWithError: any Error); func tagReaderSessionDidBecomeActive(_ s: NFCTagReaderSession); func tagReaderSession(_ s: NFCTagReaderSession, didDetect: [NFCTag]) }
extension NFCTagReaderSessionDelegate { public func tagReaderSession(_ s: NFCTagReaderSession, didDetect: [NFCTag]) {} }
open class NFCTagReaderSession: NFCReaderSession, @unchecked Sendable {
    @_foreign("NFCPollingOption") public struct PollingOption: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let iso14443 = Self(rawValue: 1), iso15693 = Self(rawValue: 2), iso18092 = Self(rawValue: 4), pace = Self(rawValue: 8) }
    public private(set) weak var delegate: (any NFCTagReaderSessionDelegate)?
    public init?(pollingOption p: PollingOption, delegate d: any NFCTagReaderSessionDelegate, queue q: DispatchQueue? = nil) { delegate = d; super.init(q) }
    override func over(_ e: NSError) { delegate?.tagReaderSession(self, didInvalidateWithError: NFCReaderError(_nsError: e)) }
    open var connectedTag: NFCTag? { nil }
    open func restartPolling() {}
    open func connect(to t: NFCTag, completionHandler f: @escaping ((any Error)?) -> Void) { f(cant()) }
    open func connect(to t: NFCTag) async throws { throw cant() }
}
/// What a phone that is held to a reader opens an app for
public enum NFCWindowSceneEvent: Hashable, Sendable { case readerDetected, presentation }
