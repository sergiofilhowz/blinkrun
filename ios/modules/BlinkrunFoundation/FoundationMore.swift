import Foundation
import FoundationNetworking

// The classes of Apple's Foundation that the open one doesn't have.

public typealias NSErrorPointer = UnsafeMutablePointer<NSError?>?

public final class NSFileCoordinator: NSObject {
    public struct ReadingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let withoutChanges = Self(rawValue: 1), resolvesSymbolicLink = Self(rawValue: 2)
    }
    public struct WritingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let forDeleting = Self(rawValue: 1), forMoving = Self(rawValue: 2), forMerging = Self(rawValue: 4), forReplacing = Self(rawValue: 8)
    }
    /// No other process shares the files of an app here: the reading goes ahead at once.
    public func coordinate(readingItemAt url: URL, options: ReadingOptions = [], error: UnsafeMutablePointer<NSError?>?, byAccessor read: (URL) -> Void) { read(url) }
    public func coordinate(writingItemAt url: URL, options: WritingOptions = [], error: UnsafeMutablePointer<NSError?>?, byAccessor write: (URL) -> Void) { write(url) }
}

public final class RelativeDateTimeFormatter: Formatter, @unchecked Sendable {
    public enum DateTimeStyle: Int, Sendable { case numeric, named }
    public enum UnitsStyle: Int, Sendable { case full, spellOut, short, abbreviated }
    public enum Context: Int, Sendable { case unknown, dynamic, standalone, listItem, beginningOfSentence, middleOfSentence }
    public var dateTimeStyle = DateTimeStyle.numeric, unitsStyle = UnitsStyle.full, formattingContext = Context.unknown
    public var calendar: Calendar! = .current, locale: Locale! = .current

    public func localizedString(for date: Date, relativeTo reference: Date) -> String { localizedString(fromTimeInterval: date.timeIntervalSince(reference)) }

    public func localizedString(from c: DateComponents) -> String {
        let all: [(Int?, TimeInterval)] = [(c.year, 31_536_000), (c.month, 2_592_000), (c.weekOfMonth, 604_800), (c.day, 86_400), (c.hour, 3_600), (c.minute, 60), (c.second, 1)]
        let one = all.first { $0.0 ?? 0 != 0 }
        // None of a unit is that unit of now.
        if dateTimeStyle == .named, one == nil, locale.language.languageCode?.identifier ?? "en" == "en", let at = all.firstIndex(where: { $0.0 != nil }) {
            let said = ["this year", "this month", "this week", "today", "this hour", "this minute", "now"][at]
            return formattingContext == .beginningOfSentence ? said.prefix(1).uppercased() + said.dropFirst() : said
        }
        return localizedString(fromTimeInterval: Double(one?.0 ?? 0) * (one?.1 ?? 1))
    }
    /// In English, as the iPhone of a test speaks it.
    public func localizedString(fromTimeInterval seconds: TimeInterval) -> String {
        let said = words(seconds)
        return formattingContext == .beginningOfSentence ? said.prefix(1).uppercased() + said.dropFirst() : said
    }
    private func words(_ seconds: TimeInterval) -> String {
        guard locale.language.languageCode?.identifier ?? "en" == "en" else { unready("RelativeDateTimeFormatter in \(locale.identifier)") }
        let units: [(size: Double, full: String, short: String, letter: String)] = [
            (31_536_000, "year", "yr.", "y"), (2_592_000, "month", "mo.", "mo"), (604_800, "week", "wk.", "w"), (86_400, "day", "day", "d"),
            (3_600, "hour", "hr.", "h"), (60, "minute", "min.", "m"), (1, "second", "sec.", "s"),
        ]
        let size = abs(seconds), unit = units.first { size >= $0.size } ?? units[6], count = Int(size / unit.size), past = seconds < 0
        if dateTimeStyle == .named {
            switch (unit.full, count) {
            case ("second", 0): return "now"
            case ("day", 1): return past ? "yesterday" : "tomorrow"
            case ("week", 1), ("month", 1), ("year", 1): return (past ? "last " : "next ") + (unitsStyle == .full ? unit.full : unit.short)
            default: break
            }
        }
        let said: String
        switch unitsStyle {
        case .full: said = "\(count) \(unit.full)\(count == 1 ? "" : "s")"
        case .short: said = unit.full == "day" ? "\(count) day\(count == 1 ? "" : "s")" : "\(count) \(unit.short)"
        case .abbreviated: said = "\(count)\(unit.letter)"
        case .spellOut: said = "\(NumberFormatter.localizedString(from: NSNumber(value: count), number: .spellOut)) \(unit.full)\(count == 1 ? "" : "s")"
        }
        return past ? "\(said) ago" : "in \(said)"
    }
}

/// What an app offers and takes when it copies, drags or opens.
public class NSItemProvider: NSObject, @unchecked Sendable {
    public var suggestedName: String?
    private var types: [(id: String, load: (@escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?)] = []
    private var files: [String: URL] = [:]
    private var objects: [Any] = []

    public override init() {}
    public convenience init(object: Any) {
        self.init()
        objects = [object]
        switch object {
        case let text as NSString: registerDataRepresentation(forTypeIdentifier: "public.utf8-plain-text") { $0(Data((text as String).utf8), nil); return nil }
        case let url as NSURL: registerDataRepresentation(forTypeIdentifier: url.isFileURL ? "public.file-url" : "public.url") { $0(Data((url as URL).absoluteString.utf8), nil); return nil }
        default: break
        }
    }
    public func registerObject(_ o: Any, visibility: NSItemProviderRepresentationVisibility = .all) { let more = NSItemProvider(object: o); objects += more.objects; types += more.types }
    public convenience init(item: Any?, typeIdentifier: String?) {
        self.init()
        let bytes = item as? Data ?? (item as? String).map { Data($0.utf8) } ?? (item as? URL).map { Data($0.absoluteString.utf8) }
        registerDataRepresentation(forTypeIdentifier: typeIdentifier ?? "public.data") { $0(bytes, nil); return nil }
    }
    public convenience init?(contentsOf url: URL!) {
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return nil }
        self.init()
        suggestedName = url.lastPathComponent
        files[Self.typeOfFile(url)] = url
    }
    /// Set by UniformTypeIdentifiers: which type a file's name says, and which types another one is.
    nonisolated(unsafe) public static var typeOfFile: (URL) -> String = { _ in "public.data" }
    nonisolated(unsafe) public static var conforms: (String, String) -> Bool = { $0 == $1 }

    public func registerDataRepresentation(forTypeIdentifier id: String, visibility: NSItemProviderRepresentationVisibility = .all, loadHandler: @escaping (@escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?) { types.append((id, loadHandler)) }
    public func registerFileRepresentation(forTypeIdentifier id: String, visibility: NSItemProviderRepresentationVisibility = .all, loadHandler: @escaping (@escaping (URL?, Bool, (any Error)?) -> Void) -> Progress?) {
        types.append((id, { done in loadHandler { url, _, error in done(url.flatMap { try? Data(contentsOf: $0) }, error) } }))
    }
    public var registeredTypeIdentifiers: [String] { files.keys + types.map(\.id) }
    public func hasItemConformingToTypeIdentifier(_ id: String) -> Bool { registeredTypeIdentifiers.contains { Self.conforms($0, id) } }
    public func hasRepresentationConforming(toTypeIdentifier id: String, fileOptions: Int = 0) -> Bool { hasItemConformingToTypeIdentifier(id) }

    @discardableResult public func loadDataRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress {
        let progress = Progress(totalUnitCount: 1)
        if let file = files.first(where: { Self.conforms($0.key, id) }) { done(try? Data(contentsOf: file.value), nil) }
        else if let one = types.first(where: { Self.conforms($0.id, id) }) { return one.load(done) ?? progress }
        else { done(nil, CocoaError(.fileNoSuchFile)) }
        return progress
    }
    @discardableResult public func loadFileRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping @Sendable (URL?, (any Error)?) -> Void) -> Progress {
        let name = suggestedName ?? "file"
        return loadDataRepresentation(forTypeIdentifier: id) { data, error in
            guard let data else { return done(nil, error) }
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true), to = folder.appendingPathComponent(name)
            defer { try? FileManager.default.removeItem(at: folder) }
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try data.write(to: to)
                done(to, nil)
            } catch { done(nil, error) }
        }
    }
    @discardableResult public func loadInPlaceFileRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void) -> Progress {
        if let file = files.first(where: { Self.conforms($0.key, id) }) { done(file.value, true, nil); return Progress(totalUnitCount: 1) }
        return loadFileRepresentation(forTypeIdentifier: id) { done($0, false, $1) }
    }
    public func canLoadObject<T>(ofClass: T.Type) -> Bool {
        objects.contains { $0 is T } || (T.self == String.self || T.self == NSString.self) && hasItemConformingToTypeIdentifier("public.text") || (T.self == URL.self || T.self == NSURL.self) && hasItemConformingToTypeIdentifier("public.url")
    }
    @discardableResult public func loadObject<T>(ofClass: T.Type, completionHandler done: @escaping @Sendable (T?, (any Error)?) -> Void) -> Progress {
        if let own = objects.first(where: { $0 is T }) { done((own as! T), nil); return Progress(totalUnitCount: 1) }
        let text = T.self == String.self || T.self == NSString.self
        guard text || T.self == URL.self || T.self == NSURL.self else { unready("NSItemProvider.loadObject(ofClass: \(T.self))") }
        return loadDataRepresentation(forTypeIdentifier: text ? "public.text" : "public.url") { data, error in
            let said = data.map { String(decoding: $0, as: UTF8.self) }
            done(text ? said as Any as? T : said.flatMap(URL.init(string:)) as Any as? T, error)
        }
    }
}
public enum NSItemProviderRepresentationVisibility: Int, Sendable { case all, team = 1, group, ownProcess }

public class NSUserActivity: NSObject, @unchecked Sendable {
    public let activityType: String
    public var title: String?, userInfo: [AnyHashable: Any]?, webpageURL: URL?, targetContentIdentifier: String?
    public init(activityType: String) { self.activityType = activityType }
}
public let NSUserActivityTypeBrowsingWeb = "NSUserActivityTypeBrowsingWeb"

/// The steps an app can take back, in groups.
open class UndoManager: NSObject, @unchecked Sendable {
    private struct Step { let target: AnyObject?; let run: @MainActor () -> Void }
    private var undos: [[Step]] = [], redos: [[Step]] = [], open: [[Step]] = [], names: [String] = []
    private enum Turn { case none, undoing, redoing }
    private var turn = Turn.none
    public var groupsByEvent = true, levelsOfUndo = 0
    public private(set) var isUndoRegistrationEnabled = true
    public var isUndoing: Bool { turn == .undoing }
    public var isRedoing: Bool { turn == .redoing }
    public var canUndo: Bool { !undos.isEmpty || open.contains { !$0.isEmpty } }
    public var canRedo: Bool { !redos.isEmpty }
    public var groupingLevel: Int { open.count }
    public private(set) var undoActionName = ""

    public func disableUndoRegistration() { isUndoRegistrationEnabled = false }
    public func enableUndoRegistration() { isUndoRegistrationEnabled = true }
    public func setActionName(_ name: String) { undoActionName = name }
    public func beginUndoGrouping() { open.append([]) }
    public func endUndoGrouping() {
        guard let group = open.popLast(), !group.isEmpty else { return }
        if open.isEmpty { close(group) } else { open[open.count - 1] += group }
    }
    private func close(_ group: [Step]) {
        switch turn {
        case .undoing: redos.append(group)
        case .redoing: undos.append(group)
        case .none:
            undos.append(group)
            redos = []
            if levelsOfUndo > 0, undos.count > levelsOfUndo { undos.removeFirst(undos.count - levelsOfUndo) }
        }
    }
    public func registerUndo<Target: AnyObject>(withTarget target: Target, handler: @escaping @MainActor (Target) -> Void) {
        guard isUndoRegistrationEnabled else { return }
        let step = Step(target: target) { handler(target) }
        if open.isEmpty { close([step]) } else { open[open.count - 1].append(step) }
    }
    @MainActor private func run(_ group: [Step], _ as: Turn) {
        turn = `as`
        beginUndoGrouping()
        for step in group.reversed() { step.run() }
        endUndoGrouping()
        turn = .none
    }
    @MainActor open func undo() {
        while !open.isEmpty { endUndoGrouping() }
        if let group = undos.popLast() { run(group, .undoing) }
    }
    @MainActor open func redo() { if let group = redos.popLast() { run(group, .redoing) } }
    public func removeAllActions() { (undos, redos, open) = ([], [], []) }
    public func removeAllActions(withTarget target: Any) {
        let on = target as AnyObject
        undos = undos.map { $0.filter { $0.target !== on } }.filter { !$0.isEmpty }
        redos = redos.map { $0.filter { $0.target !== on } }.filter { !$0.isEmpty }
    }
}

extension NSValue {
    public convenience init(cgPoint: CGPoint) { self.init(point: cgPoint) }
    public convenience init(cgSize: CGSize) { self.init(size: cgSize) }
    public convenience init(cgRect: CGRect) { self.init(rect: cgRect) }
    public var cgPointValue: CGPoint { pointValue }
    public var cgSizeValue: CGSize { sizeValue }
    public var cgRectValue: CGRect { rectValue }
}

// MARK: The bytes of an answer as they arrive

extension URLSession {
    public struct AsyncBytes: AsyncSequence, Sendable {
        public typealias Element = UInt8
        fileprivate let chunks: AsyncThrowingStream<Data, any Error>
        public let task: URLSessionDataTask
        public struct AsyncIterator: AsyncIteratorProtocol {
            fileprivate var from: AsyncThrowingStream<Data, any Error>.Iterator
            fileprivate var now = Data(), at = 0
            public mutating func next() async throws -> UInt8? {
                while at == now.count {
                    guard let more = try await from.next() else { return nil }
                    (now, at) = (Data(more), 0)
                }
                defer { at += 1 }
                return now[at]
            }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(from: chunks.makeAsyncIterator()) }
        public var lines: AsyncLines { AsyncLines(bytes: self) }
    }
    public struct AsyncLines: AsyncSequence, Sendable {
        public typealias Element = String
        fileprivate let bytes: AsyncBytes
        public struct AsyncIterator: AsyncIteratorProtocol {
            fileprivate var from: AsyncBytes.AsyncIterator
            public mutating func next() async throws -> String? {
                var line = [UInt8]()
                while let byte = try await from.next() {
                    if byte == 10 || byte == 13 { if line.isEmpty { continue } else { break } }
                    line.append(byte)
                }
                return line.isEmpty ? nil : String(decoding: line, as: UTF8.self)
            }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(from: bytes.makeAsyncIterator()) }
    }
    public func bytes(from url: URL) async throws -> (AsyncBytes, URLResponse) { try await bytes(for: URLRequest(url: url)) }
    public func bytes(for request: URLRequest, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (AsyncBytes, URLResponse) {
        let reader = BytesReader(), session = URLSession(configuration: configuration, delegate: reader, delegateQueue: nil), task = session.dataTask(with: request)
        let (chunks, feed) = AsyncThrowingStream.makeStream(of: Data.self)
        reader.feed = feed
        feed.onTermination = { _ in task.cancel(); session.finishTasksAndInvalidate() }
        let response = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { reader.answered = $0; task.resume() }
        } onCancel: { task.cancel() }
        return (AsyncBytes(chunks: chunks, task: task), response)
    }
}

private final class BytesReader: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    var answered: CheckedContinuation<URLResponse, any Error>?, feed: AsyncThrowingStream<Data, any Error>.Continuation?
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        answered?.resume(returning: response)
        answered = nil
        completionHandler(.allow)
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) { feed?.yield(data) }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        if let answered { answered.resume(throwing: error ?? URLError(.badServerResponse)); self.answered = nil }
        feed?.finish(throwing: error)
    }
}

extension Bundle {
    /// Linux's own asks only the words of the language where there are some.
    public func object(forInfoDictionaryKey k: String) -> Any? { localizedInfoDictionary?[k] ?? infoDictionary?[k] }
    /// Linux's own gives NSURLs.
    public func urls(forResourcesWithExtension ext: String?, subdirectory: String?) -> [URL]? { self.Foundation::urls(forResourcesWithExtension: ext, subdirectory: subdirectory)?.map { $0 as URL } }
}
extension URL {
    private static func place(_ d: FileManager.SearchPathDirectory) -> URL { FileManager.default.urls(for: d, in: .userDomainMask)[0] }
    public static var applicationSupportDirectory: URL { place(.applicationSupportDirectory) }
    public static var cachesDirectory: URL { place(.cachesDirectory) }
    public static var documentsDirectory: URL { place(.documentDirectory) }
    public static var libraryDirectory: URL { place(.libraryDirectory) }
    public static var downloadsDirectory: URL { place(.downloadsDirectory) }
    public static var temporaryDirectory: URL { FileManager.default.temporaryDirectory }
    public static var homeDirectory: URL { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true) }
}
