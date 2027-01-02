@_exported import AVFoundation
@_exported import Photos
@_spi(Modules) import CoreTransferable
@_spi(Modules) import SwiftUI
@_exported import UIKit
public struct PHPickerFilter: Hashable, Sendable { indirect enum Own: Hashable, Sendable { case images, videos, livePhotos, screenshots, any([Own]), not(Own) }; let own: Own; public static let images = Self(own: .images), videos = Self(own: .videos), livePhotos = Self(own: .livePhotos), screenshots = Self(own: .screenshots); public static func any(of f: [Self]) -> Self { Self(own: .any(f.map(\.own))) }; public static func not(_ f: Self) -> Self { Self(own: .not(f.own)) } }
public struct PHPickerConfiguration: Sendable { public enum Selection: Int, Sendable { case `default`, ordered, people, continuous }; public enum Mode: Int, Sendable { case `default`, compact }; public struct Capabilities: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let search = Self(rawValue: 1), stagingArea = Self(rawValue: 2), collectionNavigation = Self(rawValue: 4), selectionActions = Self(rawValue: 8), sensitivityAnalysisIntervention = Self(rawValue: 16) }; public var mode = Mode.default, disabledCapabilities: Capabilities = [], edgesWithoutContentMargins: NSDirectionalRectEdge = []; public enum AssetRepresentationMode: Int, Sendable { case automatic, current, compatible }; public var filter: PHPickerFilter?, selectionLimit = 1, selection = Selection.default, preferredAssetRepresentationMode = AssetRepresentationMode.automatic, preselectedAssetIdentifiers: [String] = []; var named = false; public init() {}; public init(photoLibrary: PHPhotoLibrary) { named = true } }
public struct PHPickerResult: Hashable { public let itemProvider: NSItemProvider, assetIdentifier: String? }
@MainActor @preconcurrency public protocol PHPickerViewControllerDelegate: AnyObject { func picker(_ p: PHPickerViewController, didFinishPicking: [PHPickerResult]) }
/// The pictures of the phone to choose from, over the app. One that closes it without any tells its delegate so, too.
@MainActor @preconcurrency public final class PHPickerViewController: UIViewController {
    public let configuration: PHPickerConfiguration
    public weak var delegate: (any PHPickerViewControllerDelegate)?
    public init(configuration: PHPickerConfiguration) { self.configuration = configuration; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { unready("a controller out of a nib") }
    public override func viewDidLoad() {
        super.viewDidLoad()
        if configuration.mode == .compact { unready("a picker of pictures in one line") }
        let shelf = UIHostingController(rootView: Shelf(all: Library.all(configuration.filter), most: configuration.selectionLimit, ordered: configuration.selection == .ordered) { [weak self] all in
            guard let self else { return }
            self.delegate?.picker(self, didFinishPicking: all.map { PHPickerResult(itemProvider: $0.given, assetIdentifier: self.configuration.named ? PHAsset._identifier(of: $0.url) : nil) })
        })
        addChild(shelf)
        shelf.view.frame = view.bounds
        shelf.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(shelf.view)
        shelf.didMove(toParent: self)
    }
}

/// A picture that who uses the phone picked, before it is read.
public struct PhotosPickerItem: Hashable, @unchecked Sendable {
    let given: NSItemProvider
    /// Said only where the app has asked of its photo library
    public let itemIdentifier: String?
    public var supportedContentTypes: [UTType] { given.registeredContentTypes }
    public func loadTransferable<T: Transferable>(type: T.Type) async throws -> T? {
        try await withCheckedThrowingContinuation { c in loadTransferable(type: type) { c.resume(with: $0) } }
    }
    @discardableResult public func loadTransferable<T: Transferable>(type: T.Type, completionHandler done: @escaping @Sendable (Result<T?, any Error>) -> Void) -> Progress {
        guard T.self == Data.self || T.self == Image.self else {
            // One of the app's own, made of what there is.
            guard given.carries(type) else { unready("a picked picture as \(T.self)") }
            return given.loadTransferable(type: type) { done($0.map { $0 }) }
        }
        let kind = supportedContentTypes.first { $0.conforms(to: .image) || $0.conforms(to: .movie) } ?? .image
        return given.loadDataRepresentation(for: kind) { d, e in
            if let e { return done(.failure(e)) }
            if T.self == Image.self { return done(.success(d.flatMap { UIImage(data: $0) }.map { Image(uiImage: $0) } as! T?)) }
            done(.success(d as! T?))
        }
    }
}
public struct PhotosPickerSelectionBehavior: Hashable, Sendable {
    let own: Int
    public static let `default` = Self(own: 0), ordered = Self(own: 1), continuous = Self(own: 2), continuousAndOrdered = Self(own: 3)
}

/// Those of a picture that moves. No file here is one, so none is ever shown.
@MainActor @preconcurrency public protocol PHLivePhotoViewDelegate: NSObjectProtocol { func livePhotoView(_ v: PHLivePhotoView, willBeginPlaybackWith s: PHLivePhotoViewPlaybackStyle); func livePhotoView(_ v: PHLivePhotoView, didEndPlaybackWith s: PHLivePhotoViewPlaybackStyle) }
extension PHLivePhotoViewDelegate { public func livePhotoView(_ v: PHLivePhotoView, willBeginPlaybackWith s: PHLivePhotoViewPlaybackStyle) {}; public func livePhotoView(_ v: PHLivePhotoView, didEndPlaybackWith s: PHLivePhotoViewPlaybackStyle) {} }
@_foreign("PHLivePhotoViewPlaybackStyle") public enum PHLivePhotoViewPlaybackStyle: Int, Sendable { case undefined, full, hint }
@_foreign("PHLivePhotoBadgeOptions") public struct PHLivePhotoBadgeOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let overContent = Self(rawValue: 1), liveOff = Self(rawValue: 2) }
@MainActor @preconcurrency open class PHLivePhotoView: UIView {
    open var livePhoto: PHLivePhoto?, contentsRect = CGRect(x: 0, y: 0, width: 1, height: 1), isMuted = false
    open weak var delegate: (any PHLivePhotoViewDelegate)?
    public let playbackGestureRecognizer: UIGestureRecognizer = UILongPressGestureRecognizer()
    open class func livePhotoBadgeImage(options: PHLivePhotoBadgeOptions = []) -> UIImage { UIImage(systemName: options.contains(.liveOff) ? "livephoto.slash" : "livephoto")! }
    open func startPlayback(with s: PHLivePhotoViewPlaybackStyle) {}
    open func stopPlayback() {}
}

/// A button that opens the phone's pictures.
@MainActor @preconcurrency public struct PhotosPicker<Label: View>: View {
    private let asks: Asks, label: Label
    @State private var open = false
    public var body: some View { Button { open = true } label: { label }.modifier(Opens(open: $open, asks: asks)) }
    public nonisolated init(selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic, @ViewBuilder label: () -> Label) {
        (asks, self.label) = (Asks(one: selection, many: nil, most: 1, how: .default, matching: matching, mode: preferredItemEncoding), label())
    }
    public nonisolated init(selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic, @ViewBuilder label: () -> Label) {
        (asks, self.label) = (Asks(one: nil, many: selection, most: maxSelectionCount ?? 0, how: selectionBehavior, matching: matching, mode: preferredItemEncoding), label())
    }
    public nonisolated init(selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic, photoLibrary: PHPhotoLibrary, @ViewBuilder label: () -> Label) {
        (asks, self.label) = (Asks(one: selection, many: nil, most: 1, how: .default, matching: matching, mode: preferredItemEncoding, named: true), label())
    }
    public nonisolated init(selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic, photoLibrary: PHPhotoLibrary, @ViewBuilder label: () -> Label) {
        (asks, self.label) = (Asks(one: nil, many: selection, most: maxSelectionCount ?? 0, how: selectionBehavior, matching: matching, mode: preferredItemEncoding, named: true), label())
    }
}
extension PhotosPicker where Label == Text {
    public nonisolated init(_ title: LocalizedStringKey, selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic) {
        self.init(selection: selection, matching: matching, preferredItemEncoding: preferredItemEncoding) { Text(title) }
    }
    public nonisolated init(_ title: LocalizedStringKey, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic) {
        self.init(selection: selection, maxSelectionCount: maxSelectionCount, selectionBehavior: selectionBehavior, matching: matching, preferredItemEncoding: preferredItemEncoding) { Text(title) }
    }
    public nonisolated init(_ title: LocalizedStringKey, selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic, photoLibrary: PHPhotoLibrary) {
        self.init(selection: selection, matching: matching, preferredItemEncoding: preferredItemEncoding, photoLibrary: photoLibrary) { Text(title) }
    }
    public nonisolated init(_ title: LocalizedStringKey, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic, photoLibrary: PHPhotoLibrary) {
        self.init(selection: selection, maxSelectionCount: maxSelectionCount, selectionBehavior: selectionBehavior, matching: matching, preferredItemEncoding: preferredItemEncoding, photoLibrary: photoLibrary) { Text(title) }
    }
}
extension View {
    public nonisolated func photosPicker(isPresented: Binding<Bool>, selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic, photoLibrary: PHPhotoLibrary) -> some View {
        modifier(Opens(open: isPresented, asks: Asks(one: selection, many: nil, most: 1, how: .default, matching: matching, mode: preferredItemEncoding, named: true)))
    }
    public nonisolated func photosPicker(isPresented: Binding<Bool>, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic, photoLibrary: PHPhotoLibrary) -> some View {
        modifier(Opens(open: isPresented, asks: Asks(one: nil, many: selection, most: maxSelectionCount ?? 0, how: selectionBehavior, matching: matching, mode: preferredItemEncoding, named: true)))
    }
    public nonisolated func photosPicker(isPresented: Binding<Bool>, selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic) -> some View {
        modifier(Opens(open: isPresented, asks: Asks(one: selection, many: nil, most: 1, how: .default, matching: matching, mode: preferredItemEncoding)))
    }
    public nonisolated func photosPicker(isPresented: Binding<Bool>, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic) -> some View {
        modifier(Opens(open: isPresented, asks: Asks(one: nil, many: selection, most: maxSelectionCount ?? 0, how: selectionBehavior, matching: matching, mode: preferredItemEncoding)))
    }
}

/// How the pictures to choose from stand in a page. Only the one over the page is drawn.
public struct PhotosPickerStyle: Hashable, Sendable { let own: Int; public static let presentation = Self(own: 0), inline = Self(own: 1), compact = Self(own: 2) }
extension View {
    public nonisolated func photosPickerStyle(_ s: PhotosPickerStyle) -> some View { if s != .presentation { unready("pictures to choose from that stand in the page") }; return self }
    public nonisolated func photosPickerDisabledCapabilities(_ c: PHPickerConfiguration.Capabilities) -> some View { self }
    public nonisolated func photosPickerAccessoryVisibility(_ v: Visibility, edges: Edge.Set = .all) -> some View { self }
}
extension PHPhotoLibrary {
    @MainActor public func presentLimitedLibraryPicker(from c: UIViewController) { unready("the page on which an app is given more pictures") }
    @MainActor public func presentLimitedLibraryPicker(from c: UIViewController, completionHandler f: @escaping ([String]) -> Void) { unready("the page on which an app is given more pictures") }
}

/// What a view of SwiftUI's wants of the picker, and where the answer goes.
struct Asks {
    let one: Binding<PhotosPickerItem?>?, many: Binding<[PhotosPickerItem]>?, most: Int, how: PhotosPickerSelectionBehavior, matching: PHPickerFilter?, mode: PHPickerConfiguration.AssetRepresentationMode
    var named = false
    var configuration: PHPickerConfiguration {
        if how == .continuous || how == .continuousAndOrdered { unready("pictures that are chosen while the picker is open") }
        var c = PHPickerConfiguration()
        c.named = named
        (c.selectionLimit, c.filter, c.preferredAssetRepresentationMode, c.selection) = (most, matching, mode, how == .ordered ? .ordered : .default)
        return c
    }
}
struct Opens: ViewModifier {
    @Binding var open: Bool
    let asks: Asks
    func body(content: Content) -> some View { content.sheet(isPresented: $open) { Chooser(asks: asks) { open = false }.ignoresSafeArea() } }
}
private struct Chooser: UIViewControllerRepresentable {
    let asks: Asks, close: () -> Void
    final class Ear: PHPickerViewControllerDelegate {
        var own: Chooser
        init(_ c: Chooser) { own = c }
        func picker(_ p: PHPickerViewController, didFinishPicking all: [PHPickerResult]) {
            // Closed without any, what was chosen before stays.
            if !all.isEmpty { own.asks.one?.wrappedValue = PhotosPickerItem(given: all[0].itemProvider, itemIdentifier: all[0].assetIdentifier); own.asks.many?.wrappedValue = all.map { PhotosPickerItem(given: $0.itemProvider, itemIdentifier: $0.assetIdentifier) } }
            own.close()
        }
    }
    func makeCoordinator() -> Ear { Ear(self) }
    func makeUIViewController(context: Context) -> PHPickerViewController { let c = PHPickerViewController(configuration: asks.configuration); c.delegate = context.coordinator; return c }
    func updateUIViewController(_ c: PHPickerViewController, context: Context) { context.coordinator.own = self }
}
