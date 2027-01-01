import CoreTransferable
import UIKit
import UniformTypeIdentifiers

// Files that an app opens, gives away and moves by Apple's picker.

public struct FileDocumentReadConfiguration { public let contentType: UTType, file: FileWrapper }
public struct FileDocumentWriteConfiguration { public let contentType: UTType, existingFile: FileWrapper? }
public protocol FileDocument {
    typealias ReadConfiguration = FileDocumentReadConfiguration
    typealias WriteConfiguration = FileDocumentWriteConfiguration
    static var readableContentTypes: [UTType] { get }
    static var writableContentTypes: [UTType] { get }
    init(configuration: ReadConfiguration) throws
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper
}
extension FileDocument { public static var writableContentTypes: [UTType] { readableContentTypes } }
/// A document that is an object: what is written is a picture of it, taken first.
public protocol ReferenceFileDocument: ObservableObject {
    associatedtype Snapshot
    typealias ReadConfiguration = FileDocumentReadConfiguration
    typealias WriteConfiguration = FileDocumentWriteConfiguration
    static var readableContentTypes: [UTType] { get }
    static var writableContentTypes: [UTType] { get }
    init(configuration: ReadConfiguration) throws
    func snapshot(contentType: UTType) throws -> Snapshot
    func fileWrapper(snapshot: Snapshot, configuration: WriteConfiguration) throws -> FileWrapper
}
extension ReferenceFileDocument { public static var writableContentTypes: [UTType] { readableContentTypes } }

public struct FileDialogBrowserOptions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let enumeratePackages = Self(rawValue: 1), includeHiddenFiles = Self(rawValue: 2), displayFileExtensions = Self(rawValue: 4)
}

/// What is to be written, as files of their own in a new folder, which the picker then takes where one says.
private func written(_ all: [(FileWrapper, UTType)], _ name: String?) throws -> [URL] {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return try all.enumerated().map { i, one in
        let (w, type) = one, ending = type.preferredFilenameExtension.map { ".\($0)" } ?? "", plain = name ?? w.preferredFilename ?? w.filename ?? "Document"
        var said = plain.hasSuffix(ending) ? plain : plain + ending
        if i > 0, FileManager.default.fileExists(atPath: folder.appendingPathComponent(said).path) { said = "\(plain) \(i + 1)\(ending)" }
        let at = folder.appendingPathComponent(said)
        try w.write(to: at, options: [], originalContentsURL: nil)
        return at
    }
}
private func wrapped<D: FileDocument>(_ d: D, _ types: [UTType]) throws -> (FileWrapper, UTType) { let t = types.first ?? D.writableContentTypes.first ?? .data; return (try d.fileWrapper(configuration: .init(contentType: t, existingFile: nil)), t) }
private func wrapped<D: ReferenceFileDocument>(_ d: D, _ types: [UTType]) throws -> (FileWrapper, UTType) { let t = types.first ?? D.writableContentTypes.first ?? .data; return (try d.fileWrapper(snapshot: d.snapshot(contentType: t), configuration: .init(contentType: t, existingFile: nil)), t) }

extension View {
    // MARK: In

    public nonisolated func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View { fileImporter(isPresented: isPresented, allowedContentTypes: allowedContentTypes, allowsMultipleSelection: false) { if let all = try? $0.get(), let one = all.first { onCompletion(.success(one)) } } }
    public nonisolated func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], allowsMultipleSelection: Bool, onCompletion: @escaping (Result<[URL], any Error>) -> Void) -> some View { fileImporter(isPresented: isPresented, allowedContentTypes: allowedContentTypes, allowsMultipleSelection: allowsMultipleSelection, onCompletion: onCompletion, onCancellation: {}) }
    public nonisolated func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], allowsMultipleSelection: Bool, onCompletion: @escaping (Result<[URL], any Error>) -> Void, onCancellation: @escaping () -> Void) -> some View {
        kept("fileImporter", PicksFiles(isPresented, { let c = UIDocumentPickerViewController(forOpeningContentTypes: allowedContentTypes); c.allowsMultipleSelection = allowsMultipleSelection; return c }, onCancellation) { onCompletion(.success($0)) })
    }

    // MARK: Out

    /// Gives what there is, one file or several, and hears where they are then.
    private nonisolated func exports(_ on: Binding<Bool>, _ name: String?, _ make: @escaping () throws -> [(FileWrapper, UTType)], _ done: @escaping (Result<[URL], any Error>) -> Void, _ cancelled: @escaping () -> Void) -> some View {
        kept("fileExporter", PicksFiles(on, {
            do { let all = try written(make(), name); return all.isEmpty ? nil : UIDocumentPickerViewController(forExporting: all) } catch { done(.failure(error)); return nil }
        }, cancelled) { done(.success($0)) })
    }
    public nonisolated func fileExporter<D: FileDocument>(isPresented: Binding<Bool>, document: D?, contentType: UTType, defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View { exports(isPresented, defaultFilename, { try document.map { [try wrapped($0, [contentType])] } ?? [] }, { onCompletion($0.one) }, {}) }
    public nonisolated func fileExporter<D: FileDocument>(isPresented: Binding<Bool>, document: D?, contentTypes: [UTType] = [], defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void, onCancellation: @escaping () -> Void = {}) -> some View { exports(isPresented, defaultFilename, { try document.map { [try wrapped($0, contentTypes)] } ?? [] }, { onCompletion($0.one) }, onCancellation) }
    public nonisolated func fileExporter<C: Collection>(isPresented: Binding<Bool>, documents: C, contentType: UTType, onCompletion: @escaping (Result<[URL], any Error>) -> Void) -> some View where C.Element: FileDocument { exports(isPresented, nil, { try documents.map { try wrapped($0, [contentType]) } }, onCompletion, {}) }
    public nonisolated func fileExporter<C: Collection>(isPresented: Binding<Bool>, documents: C, contentTypes: [UTType] = [], onCompletion: @escaping (Result<[URL], any Error>) -> Void, onCancellation: @escaping () -> Void = {}) -> some View where C.Element: FileDocument { exports(isPresented, nil, { try documents.map { try wrapped($0, contentTypes) } }, onCompletion, onCancellation) }
    public nonisolated func fileExporter<D: ReferenceFileDocument>(isPresented: Binding<Bool>, document: D?, contentType: UTType, defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View { exports(isPresented, defaultFilename, { try document.map { [try wrapped($0, [contentType])] } ?? [] }, { onCompletion($0.one) }, {}) }
    public nonisolated func fileExporter<D: ReferenceFileDocument>(isPresented: Binding<Bool>, document: D?, contentTypes: [UTType] = [], defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void, onCancellation: @escaping () -> Void = {}) -> some View { exports(isPresented, defaultFilename, { try document.map { [try wrapped($0, contentTypes)] } ?? [] }, { onCompletion($0.one) }, onCancellation) }
    public nonisolated func fileExporter<C: Collection>(isPresented: Binding<Bool>, documents: C, contentType: UTType, onCompletion: @escaping (Result<[URL], any Error>) -> Void) -> some View where C.Element: ReferenceFileDocument { exports(isPresented, nil, { try documents.map { try wrapped($0, [contentType]) } }, onCompletion, {}) }
    public nonisolated func fileExporter<C: Collection>(isPresented: Binding<Bool>, documents: C, contentTypes: [UTType] = [], onCompletion: @escaping (Result<[URL], any Error>) -> Void, onCancellation: @escaping () -> Void = {}) -> some View where C.Element: ReferenceFileDocument { exports(isPresented, nil, { try documents.map { try wrapped($0, contentTypes) } }, onCompletion, onCancellation) }
    public nonisolated func fileExporter<T: Transferable>(isPresented: Binding<Bool>, item: T?, contentTypes: [UTType] = [], defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void, onCancellation: @escaping () -> Void = {}) -> some View { kept("fileExporter", PicksFiles(later: isPresented, { try await given(item.map { [$0] } ?? [], contentTypes, defaultFilename) }, { onCompletion(.failure($0)) }, onCancellation) { onCompletion(Result<[URL], any Error>.success($0).one) }) }
    public nonisolated func fileExporter<C: Collection>(isPresented: Binding<Bool>, items: C, contentTypes: [UTType] = [], onCompletion: @escaping (Result<[URL], any Error>) -> Void, onCancellation: @escaping () -> Void = {}) -> some View where C.Element: Transferable { kept("fileExporter", PicksFiles(later: isPresented, { try await given(Array(items), contentTypes, nil) }, { onCompletion(.failure($0)) }, onCancellation) { onCompletion(.success($0)) }) }

    // MARK: Elsewhere

    public nonisolated func fileMover(isPresented: Binding<Bool>, file: URL?, onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View { fileMover(isPresented: isPresented, file: file, onCompletion: onCompletion, onCancellation: {}) }
    public nonisolated func fileMover(isPresented: Binding<Bool>, file: URL?, onCompletion: @escaping (Result<URL, any Error>) -> Void, onCancellation: @escaping () -> Void) -> some View { fileMover(isPresented: isPresented, files: file.map { [$0] } ?? [], onCompletion: { onCompletion($0.one) }, onCancellation: onCancellation) }
    public nonisolated func fileMover<C: Collection>(isPresented: Binding<Bool>, files: C, onCompletion: @escaping (Result<[URL], any Error>) -> Void) -> some View where C.Element == URL { fileMover(isPresented: isPresented, files: files, onCompletion: onCompletion, onCancellation: {}) }
    public nonisolated func fileMover<C: Collection>(isPresented: Binding<Bool>, files: C, onCompletion: @escaping (Result<[URL], any Error>) -> Void, onCancellation: @escaping () -> Void) -> some View where C.Element == URL { kept("fileMover", PicksFiles(isPresented, { files.isEmpty ? nil : UIDocumentPickerViewController(forExporting: Array(files)) }, onCancellation) { onCompletion(.success($0)) }) }

    // MARK: How the picker looks

    public nonisolated func fileDialogDefaultDirectory(_ u: URL?) -> some View { kept("fileDialogDefaultDirectory", u as Any) }
    public nonisolated func fileDialogBrowserOptions(_ o: FileDialogBrowserOptions) -> some View { kept("fileDialogBrowserOptions", o) }
    public nonisolated func fileDialogURLEnabled(_ p: Predicate<URL>) -> some View { kept("fileDialogURLEnabled", p) }
    /// These are for a Mac alone: an iPhone's picker has no such words, and always follows a link.
    public nonisolated func fileDialogMessage(_ t: Text?) -> some View { self }
    public nonisolated func fileDialogMessage(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func fileDialogMessage<S: StringProtocol>(_ s: S) -> some View { self }
    public nonisolated func fileDialogConfirmationLabel(_ t: Text?) -> some View { self }
    public nonisolated func fileDialogConfirmationLabel(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func fileDialogConfirmationLabel<S: StringProtocol>(_ s: S) -> some View { self }
    public nonisolated func fileExporterFilenameLabel(_ t: Text?) -> some View { self }
    public nonisolated func fileExporterFilenameLabel(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func fileExporterFilenameLabel<S: StringProtocol>(_ s: S) -> some View { self }
    public nonisolated func fileDialogCustomizationID(_ id: String) -> some View { self }
    public nonisolated func fileDialogImportsUnresolvedAliases(_ on: Bool) -> some View { self }
}
extension Result where Success == [URL], Failure == any Error { fileprivate var one: Result<URL, any Error> { flatMap { $0.first.map { .success($0) } ?? .failure(CocoaError(.fileNoSuchFile)) } } }
/// Each as the file that it makes of itself, by the name that it has or that the app says.
private func given<T: Transferable>(_ all: [T], _ types: [UTType], _ name: String?) async throws -> [URL] {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    var out: [URL] = []
    for (i, one) in all.enumerated() {
        let own = folder.appendingPathComponent("\(i)"), type = types.first { t in one.exportedContentTypes().contains { $0.conforms(to: t) } }
        try FileManager.default.createDirectory(at: own, withIntermediateDirectories: true)
        var at = try await one.export(to: own, contentType: type ?? types.first)
        if let name {
            let ending = at.pathExtension, to = own.appendingPathComponent(ending.isEmpty || name.hasSuffix("." + ending) ? name : name + "." + ending)
            if to != at { try FileManager.default.moveItem(at: at, to: to); at = to }
        }
        out.append(at)
    }
    return out
}

/// The system's own screen for files. A test chooses by its delegate, as a person would by a tap.
final class PicksFiles: Doing {
    /// What the picker is made of may take its time, and may fail then.
    private enum Made { case now(() -> UIDocumentPickerViewController?), later(() async throws -> [URL], (any Error) -> Void) }
    private let on: Binding<Bool>, make: Made, cancelled: () -> Void, picked: ([URL]) -> Void
    private var picker: UIDocumentPickerViewController?, asked = false, wait = Wait()
    /// Goes on from one to the next, as the view is made again while the files are written.
    private final class Wait { var isOn = false; weak var who: PicksFiles? }
    private final class Ear: NSObject, UIDocumentPickerDelegate {
        var done: ([URL]?) -> Void = { _ in }
        func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt all: [URL]) { done(all) }
        func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) { done(nil) }
    }
    private var ear: Ear?
    nonisolated init(_ on: Binding<Bool>, _ make: @escaping () -> UIDocumentPickerViewController?, _ cancelled: @escaping () -> Void, _ picked: @escaping ([URL]) -> Void) { (self.on, self.make, self.cancelled, self.picked) = (on, .now(make), cancelled, picked) }
    nonisolated init(later on: Binding<Bool>, _ make: @escaping () async throws -> [URL], _ failed: @escaping (any Error) -> Void, _ cancelled: @escaping () -> Void, _ picked: @escaping ([URL]) -> Void) { (self.on, self.make, self.cancelled, self.picked) = (on, .later(make, failed), cancelled, picked) }
    override func began(after old: Doing?) { if let old = old as? PicksFiles { (picker, ear, wait) = (old.picker, old.ear, old.wait) }; (asked, wait.who) = (false, self); ear?.done = { [weak self] in self?.done($0) } }
    private func done(_ all: [URL]?) { let c = picker; picker = nil; on.wrappedValue = false; c?.presentingViewController?.dismiss(animated: true); if let all { picked(all) } else { cancelled() } }
    override func again() { asked = false; if let node, let h = node.host { settle(h) } }
    override func settle(_ h: Host) {
        guard let node, !asked, h.view.window != nil else { return }
        asked = true
        let shown = reading { on.wrappedValue }
        if !shown { if let picker { self.picker = nil; picker.presentingViewController?.dismiss(animated: true) }; return }
        guard picker == nil, !wait.isOn else { return }
        guard let from = h.free() else { asked = false; return }
        switch make {
        case .now(let make): guard let c = make() else { on.wrappedValue = false; return }; show(c, node, from)
        case .later(let make, let failed):
            wait.isOn = true
            Task { @MainActor [wait, weak from] in
                var all: [URL] = []
                do { all = try await make() } catch { failed(error) }
                wait.isOn = false
                guard let now = wait.who, let from, let node = now.node else { return }
                if all.isEmpty { now.on.wrappedValue = false } else if now.on.wrappedValue { now.show(UIDocumentPickerViewController(forExporting: all), node, from) }
            }
        }
    }
    private func show(_ c: UIDocumentPickerViewController, _ node: Node, _ from: UIViewController) {
        if node.env.told["fileDialogURLEnabled"] != nil { unready("a picker of files that an app shuts some of") as Void }
        if let u: URL = node.env.told("fileDialogDefaultDirectory") { c.directoryURL = u }
        if let o: FileDialogBrowserOptions = node.env.told("fileDialogBrowserOptions") { c.shouldShowFileExtensions = o.contains(.displayFileExtensions) }
        let e = Ear()
        e.done = { [weak self] in self?.done($0) }
        (ear, c.delegate, picker) = (e, e, c)
        from.present(c, animated: true)
    }
}
