/// A file, a folder of others or a link, held in memory.
open class FileWrapper: NSObject, NSSecureCoding, @unchecked Sendable {
    public struct ReadingOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let immediate = Self(rawValue: 1), withoutMapping = Self(rawValue: 2) }
    public struct WritingOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let atomic = Self(rawValue: 1), withNameUpdating = Self(rawValue: 2) }
    private enum Inside { case file(Data), folder([String: FileWrapper]), link(URL) }
    private var inside: Inside, at: URL?
    open var preferredFilename: String?, filename: String?, fileAttributes: [String: Any] = [:]
    public init(regularFileWithContents d: Data) { inside = .file(d) }
    public init(directoryWithFileWrappers all: [String: FileWrapper]) { inside = .folder(all); super.init(); for (k, f) in all where f.preferredFilename == nil { f.preferredFilename = k } }
    public init(symbolicLinkWithDestinationURL u: URL) { inside = .link(u) }
    public init(url u: URL, options: ReadingOptions = []) throws { inside = .file(Data()); super.init(); try read(from: u, options: options); (filename, preferredFilename) = (u.lastPathComponent, u.lastPathComponent) }
    public init?(serializedRepresentation d: Data) {
        guard let w = (try? NSKeyedUnarchiver.unarchivedObject(ofClass: FileWrapper.self, from: d)) ?? nil else { return nil }
        inside = w.inside
        super.init()
        (preferredFilename, filename, fileAttributes) = (w.preferredFilename, w.filename, w.fileAttributes)
    }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) {
        if let d = c.decodeObject(of: NSData.self, forKey: "contents") { inside = .file(d as Data) }
        else if let s = c.decodeObject(of: NSString.self, forKey: "link") { inside = .link(URL(fileURLWithPath: s as String)) }
        else { inside = .folder(c.decodeObject(of: [NSDictionary.self, NSString.self, FileWrapper.self], forKey: "files") as? [String: FileWrapper] ?? [:]) }
        super.init()
        (preferredFilename, filename) = (c.decodeObject(of: NSString.self, forKey: "preferred") as String?, c.decodeObject(of: NSString.self, forKey: "name") as String?)
    }
    open func encode(with c: NSCoder) {
        switch inside { case .file(let d): c.encode(d, forKey: "contents"); case .link(let u): c.encode(u.path, forKey: "link"); case .folder(let all): c.encode(all as NSDictionary, forKey: "files") }
        if let preferredFilename { c.encode(preferredFilename, forKey: "preferred") }
        if let filename { c.encode(filename, forKey: "name") }
    }
    open var serializedRepresentation: Data? { try? NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: true) }
    open var isDirectory: Bool { if case .folder = inside { return true }; return false }
    open var isRegularFile: Bool { if case .file = inside { return true }; return false }
    open var isSymbolicLink: Bool { if case .link = inside { return true }; return false }
    open var regularFileContents: Data? { if case .file(let d) = inside { return d }; return nil }
    open var symbolicLinkDestinationURL: URL? { if case .link(let u) = inside { return u }; return nil }
    open var fileWrappers: [String: FileWrapper]? { if case .folder(let all) = inside { return all }; return nil }
    open func read(from u: URL, options: ReadingOptions = []) throws {
        let m = FileManager.default, a = try m.attributesOfItem(atPath: u.path)
        if a[.type] as? FileAttributeType == .typeSymbolicLink { inside = .link(URL(fileURLWithPath: try m.destinationOfSymbolicLink(atPath: u.path), relativeTo: u.deletingLastPathComponent())) }
        else if a[.type] as? FileAttributeType == .typeDirectory {
            var all: [String: FileWrapper] = [:]
            for name in try m.contentsOfDirectory(atPath: u.path) { all[name] = try FileWrapper(url: u.appendingPathComponent(name), options: options) }
            inside = .folder(all)
        } else { inside = .file(try Data(contentsOf: u)) }
        fileAttributes = Dictionary(uniqueKeysWithValues: a.map { ($0.key.rawValue, $0.value) })
        at = u
    }
    /// Whether nothing was written to the file since it was read.
    open func matchesContents(of u: URL) -> Bool {
        guard let a = try? FileManager.default.attributesOfItem(atPath: u.path), (a[.modificationDate] as? Date) == fileAttributes[FileAttributeKey.modificationDate.rawValue] as? Date else { return false }
        guard case .folder(let all) = inside else { return true }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: u.path)) ?? []
        return Set(names) == Set(all.keys) && all.allSatisfy { $0.value.matchesContents(of: u.appendingPathComponent($0.key)) }
    }
    open func write(to u: URL, options: WritingOptions = [], originalContentsURL: URL?) throws {
        let m = FileManager.default
        switch inside {
        case .file(let d): try d.write(to: u, options: options.contains(.atomic) ? .atomic : [])
        case .link(let to): try? m.removeItem(at: u); try m.createSymbolicLink(at: u, withDestinationURL: to)
        case .folder(let all):
            let to = options.contains(.atomic) ? u.deletingLastPathComponent().appendingPathComponent("." + UUID().uuidString) : u
            try m.createDirectory(at: to, withIntermediateDirectories: false)
            for (k, f) in all { try f.write(to: to.appendingPathComponent(k), options: options.subtracting(.atomic), originalContentsURL: nil) }
            if to != u { try? m.removeItem(at: u); try m.moveItem(at: to, to: u) }
        }
        if options.contains(.withNameUpdating) { filename = u.lastPathComponent }
    }
    /// Puts a file into the folder, by another name if its own is taken.
    @discardableResult open func addFileWrapper(_ f: FileWrapper) -> String {
        guard case .folder(var all) = inside else { fatalError("-[NSFileWrapper addFileWrapper:] the receiver is not a directory") }
        let name = f.preferredFilename ?? f.filename ?? "", key = all[name] == nil ? name : "__#$!@%!#__" + String(all.count) + name
        all[key] = f
        inside = .folder(all)
        return key
    }
    @discardableResult open func addRegularFile(withContents d: Data, preferredFilename n: String) -> String { let f = FileWrapper(regularFileWithContents: d); f.preferredFilename = n; return addFileWrapper(f) }
    open func removeFileWrapper(_ f: FileWrapper) { if case .folder(let all) = inside { inside = .folder(all.filter { $0.value !== f }) } }
    open func keyForFileWrapper(_ f: FileWrapper) -> String? { fileWrappers?.first { $0.value === f }?.key }
}
