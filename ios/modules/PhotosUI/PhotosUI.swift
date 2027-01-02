@_exported import AVFoundation
@_exported import Photos
@_spi(Modules) import CoreTransferable
@_spi(Modules) import SwiftUI
@_exported import UIKit
public struct PHPickerFilter: Hashable, Sendable {
    indirect enum Own: Hashable, Sendable { case images, videos, looks(PHAsset.PlaybackStyle), unsaid(String), any([Own]), all([Own]), not(Own) }
    let own: Own
    public static let images = Self(own: .images), videos = Self(own: .videos)
    /// What the phone knows of its pictures and no file says
    public static let livePhotos = Self(own: .unsaid("live")), screenshots = Self(own: .unsaid("screen")), bursts = Self(own: .unsaid("burst")), cinematicVideos = Self(own: .unsaid("cinema")), depthEffectPhotos = Self(own: .unsaid("depth")), panoramas = Self(own: .unsaid("panorama")), screenRecordings = Self(own: .unsaid("recording")), slomoVideos = Self(own: .unsaid("slow")), timelapseVideos = Self(own: .unsaid("lapse")), spatialMedia = Self(own: .unsaid("space"))
    public static func playbackStyle(_ s: PHAsset.PlaybackStyle) -> Self { Self(own: .looks(s)) }
    public static func any(of f: [Self]) -> Self { Self(own: .any(f.map(\.own))) }
    public static func all(of f: [Self]) -> Self { Self(own: .all(f.map(\.own))) }
    public static func not(_ f: Self) -> Self { Self(own: .not(f.own)) }
}
@_foreign("PHPickerConfigurationSelection") public enum PHPickerConfigurationSelection: Int, Sendable { case `default`, ordered, continuous, continuousAndOrdered }
public struct PHPickerMode: Hashable, Sendable { let own: Int; public static let `default` = Self(own: 0), compact = Self(own: 1) }
public struct PHPickerCapabilities: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let search = Self(rawValue: 1), stagingArea = Self(rawValue: 2), collectionNavigation = Self(rawValue: 4), selectionActions = Self(rawValue: 8), sensitivityAnalysisIntervention = Self(rawValue: 16) }
public struct PHPickerMetadataOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let removeLocation = Self(rawValue: 1), removeCaptions = Self(rawValue: 2), removeKeywords = Self(rawValue: 4) }
public struct PHPickerSearchText: Hashable, Sendable { let own: String; public init(_ s: String) { own = s } }
public struct PHPickerConfiguration: Hashable, Sendable {
    public enum Selection: Int, Sendable { case `default`, ordered, continuous, continuousAndOrdered }
    public enum AssetRepresentationMode: Int, Sendable { case automatic, current, compatible }
    public var filter: PHPickerFilter?, selectionLimit = 1, selection = Selection.default, preferredAssetRepresentationMode = AssetRepresentationMode.automatic, preselectedAssetIdentifiers: [String] = []
    public var mode = PHPickerMode.default, disabledCapabilities: PHPickerCapabilities = []
    private var edges: UInt = 0
    public var edgesWithoutContentMargins: NSDirectionalRectEdge { get { NSDirectionalRectEdge(rawValue: edges) } set { edges = newValue.rawValue } }
    public var metadataOptions: PHPickerMetadataOptions = [] { didSet { if metadataOptions != oldValue { unready("a picked picture without what its file says of the place, its words or its keywords") } } }
    public var searchText: PHPickerSearchText? { didSet { if searchText != nil { unready("the search in the picker of pictures") } } }
    var named = false
    public init() {}
    public init(photoLibrary: PHPhotoLibrary) { named = true }
    /// What changes in a picker that is open. What is nil stays.
    public struct Update: Hashable, Sendable {
        public var selectionLimit: Int?
        private var edges: UInt?
        public var edgesWithoutContentMargins: NSDirectionalRectEdge? { get { edges.map { NSDirectionalRectEdge(rawValue: $0) } } set { edges = newValue?.rawValue } }
        public var searchText: PHPickerSearchText? { didSet { if searchText != nil { unready("the search in the picker of pictures") } } }
        public init() {}
    }
}
public struct PHPickerResult: Hashable { public let itemProvider: NSItemProvider, assetIdentifier: String? }
@MainActor @preconcurrency public protocol PHPickerViewControllerDelegate: AnyObject { func picker(_ p: PHPickerViewController, didFinishPicking: [PHPickerResult]) }
/// The pictures of the phone to choose from, over the app or in a part of it. One that is closed without any tells its delegate so, too.
@MainActor @preconcurrency public final class PHPickerViewController: UIViewController {
    public let configuration: PHPickerConfiguration
    public weak var delegate: (any PHPickerViewControllerDelegate)?
    private let choice: Choice
    /// SwiftUI says more of how it stands.
    var bare = false, stands = false
    public init(configuration: PHPickerConfiguration) { (self.configuration, choice) = (configuration, Choice(configuration)); super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { unready("a controller out of a nib") }
    public override func viewDidLoad() {
        super.viewDidLoad()
        choice.told = { [weak self] all, _ in
            guard let self else { return }
            let c = self.configuration
            self.delegate?.picker(self, didFinishPicking: all.map { o in
                let i = c.named ? PHAsset._identifier(of: o.url) : nil
                // What was chosen before, the app has already.
                return PHPickerResult(itemProvider: i.map(c.preselectedAssetIdentifiers.contains) == true ? NSItemProvider() : o.given, assetIdentifier: i)
            })
        }
        let shelf = UIHostingController(rootView: Shelf(choice: choice, mode: configuration.mode, without: configuration.disabledCapabilities, bare: bare, stands: stands))
        addChild(shelf)
        shelf.view.frame = view.bounds
        shelf.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(shelf.view)
        shelf.didMove(toParent: self)
    }
    private func one(_ i: String) -> Int? { configuration.named ? choice.chosen.firstIndex { PHAsset._identifier(of: $0.url) == i } : nil }
    public func deselectAssets(withIdentifiers all: [String]) { for i in all { if let k = one(i) { choice.chosen.remove(at: k) } } }
    public func moveAsset(withIdentifier i: String, afterAssetWithIdentifier after: String?) {
        guard let k = one(i), after.map({ $0 != i && one($0) != nil }) ?? true else { return }
        let moved = choice.chosen.remove(at: k)
        choice.chosen.insert(moved, at: after.flatMap(one).map { $0 + 1 } ?? 0)
    }
    public func updatePicker(using u: PHPickerConfiguration.Update) { if let n = u.selectionLimit { choice.most = n } }
    public func scrollToInitialPosition() { choice.home += 1 }
    /// As many beside each other as Photos has, from one on
    public func zoomIn() { choice.columns = switch choice.columns { case 7: 5; case 5: 3; default: 1 } }
    public func zoomOut() { choice.columns = switch choice.columns { case 1: 3; case 3: 5; default: 7 } }
}

/// A picture that who uses the phone picked, before it is read.
public struct PhotosPickerItem: Hashable, @unchecked Sendable {
    let given: NSItemProvider
    /// Said only where the app has asked of its photo library
    public let itemIdentifier: String?
    init(given: NSItemProvider, itemIdentifier: String?) { (self.given, self.itemIdentifier) = (given, itemIdentifier) }
    /// One that the app has by its name alone, to be chosen already when the picker opens
    public init(itemIdentifier: String) { self.init(given: NSItemProvider(), itemIdentifier: itemIdentifier) }
    public static func == (a: Self, b: Self) -> Bool { a.itemIdentifier != nil || b.itemIdentifier != nil ? a.itemIdentifier == b.itemIdentifier : a.given == b.given }
    public func hash(into h: inout Hasher) { if let itemIdentifier { h.combine(itemIdentifier) } else { h.combine(given) } }
    public struct EncodingDisambiguationPolicy: Hashable, Sendable { let own: PHPickerConfiguration.AssetRepresentationMode; public static let automatic = Self(own: .automatic), current = Self(own: .current), compatible = Self(own: .compatible) }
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
@MainActor @preconcurrency public protocol PHLivePhotoViewDelegate: NSObjectProtocol { func livePhotoView(_ v: PHLivePhotoView, canBeginPlaybackWith s: PHLivePhotoViewPlaybackStyle) -> Bool; func livePhotoView(_ v: PHLivePhotoView, extraMinimumTouchDurationFor t: UITouch, with s: PHLivePhotoViewPlaybackStyle) -> TimeInterval; func livePhotoView(_ v: PHLivePhotoView, willBeginPlaybackWith s: PHLivePhotoViewPlaybackStyle); func livePhotoView(_ v: PHLivePhotoView, didEndPlaybackWith s: PHLivePhotoViewPlaybackStyle) }
extension PHLivePhotoViewDelegate { public func livePhotoView(_ v: PHLivePhotoView, canBeginPlaybackWith s: PHLivePhotoViewPlaybackStyle) -> Bool { true }; public func livePhotoView(_ v: PHLivePhotoView, extraMinimumTouchDurationFor t: UITouch, with s: PHLivePhotoViewPlaybackStyle) -> TimeInterval { 0 }; public func livePhotoView(_ v: PHLivePhotoView, willBeginPlaybackWith s: PHLivePhotoViewPlaybackStyle) {}; public func livePhotoView(_ v: PHLivePhotoView, didEndPlaybackWith s: PHLivePhotoViewPlaybackStyle) {} }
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
    @Environment(\.pickerStands) private var stands
    public var body: some View {
        if stands.style == .presentation { Button { open = true } label: { label }.modifier(Opens(open: $open, asks: asks)) }
        else { Chooser(asks: asks, stands: stands) {} }
    }
    public nonisolated init(selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, @ViewBuilder label: () -> Label) {
        (asks, self.label) = (Asks(one: selection, many: nil, most: 1, how: .default, matching: matching, mode: preferredItemEncoding), label())
    }
    public nonisolated init(selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, @ViewBuilder label: () -> Label) {
        (asks, self.label) = (Asks(one: nil, many: selection, most: maxSelectionCount ?? 0, how: selectionBehavior, matching: matching, mode: preferredItemEncoding), label())
    }
    public nonisolated init(selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary, @ViewBuilder label: () -> Label) {
        (asks, self.label) = (Asks(one: selection, many: nil, most: 1, how: .default, matching: matching, mode: preferredItemEncoding, named: true), label())
    }
    public nonisolated init(selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary, @ViewBuilder label: () -> Label) {
        (asks, self.label) = (Asks(one: nil, many: selection, most: maxSelectionCount ?? 0, how: selectionBehavior, matching: matching, mode: preferredItemEncoding, named: true), label())
    }
}
extension PhotosPicker where Label == Text {
    public nonisolated init(_ title: LocalizedStringKey, selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) {
        self.init(selection: selection, matching: matching, preferredItemEncoding: preferredItemEncoding) { Text(title) }
    }
    public nonisolated init(_ title: LocalizedStringKey, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) {
        self.init(selection: selection, maxSelectionCount: maxSelectionCount, selectionBehavior: selectionBehavior, matching: matching, preferredItemEncoding: preferredItemEncoding) { Text(title) }
    }
    public nonisolated init(_ title: LocalizedStringKey, selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary) {
        self.init(selection: selection, matching: matching, preferredItemEncoding: preferredItemEncoding, photoLibrary: photoLibrary) { Text(title) }
    }
    public nonisolated init(_ title: LocalizedStringKey, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary) {
        self.init(selection: selection, maxSelectionCount: maxSelectionCount, selectionBehavior: selectionBehavior, matching: matching, preferredItemEncoding: preferredItemEncoding, photoLibrary: photoLibrary) { Text(title) }
    }
}
extension View {
    public nonisolated func photosPicker(isPresented: Binding<Bool>, selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary) -> some View {
        modifier(Opens(open: isPresented, asks: Asks(one: selection, many: nil, most: 1, how: .default, matching: matching, mode: preferredItemEncoding, named: true)))
    }
    public nonisolated func photosPicker(isPresented: Binding<Bool>, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary) -> some View {
        modifier(Opens(open: isPresented, asks: Asks(one: nil, many: selection, most: maxSelectionCount ?? 0, how: selectionBehavior, matching: matching, mode: preferredItemEncoding, named: true)))
    }
    public nonisolated func photosPicker(isPresented: Binding<Bool>, selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) -> some View {
        modifier(Opens(open: isPresented, asks: Asks(one: selection, many: nil, most: 1, how: .default, matching: matching, mode: preferredItemEncoding)))
    }
    public nonisolated func photosPicker(isPresented: Binding<Bool>, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) -> some View {
        modifier(Opens(open: isPresented, asks: Asks(one: nil, many: selection, most: maxSelectionCount ?? 0, how: selectionBehavior, matching: matching, mode: preferredItemEncoding)))
    }
}

/// How the pictures to choose from stand: over the page, in it, or in it in one line.
public struct PhotosPickerStyle: Hashable, Sendable { let own: Int; public static let presentation = Self(own: 0), inline = Self(own: 1), compact = Self(own: 2) }
struct Stands { var style = PhotosPickerStyle.presentation, without: PHPickerCapabilities = [], bare: Edge.Set = [] }
extension EnvironmentValues { @Entry var pickerStands = Stands() }
extension View {
    public nonisolated func photosPickerStyle(_ s: PhotosPickerStyle) -> some View { transformEnvironment(\.pickerStands) { $0.style = s } }
    public nonisolated func photosPickerDisabledCapabilities(_ c: PHPickerCapabilities) -> some View { transformEnvironment(\.pickerStands) { $0.without = c } }
    public nonisolated func photosPickerAccessoryVisibility(_ v: Visibility, edges: Edge.Set = .all) -> some View { transformEnvironment(\.pickerStands) { if v == .hidden { $0.bare.formUnion(edges) } else { $0.bare.subtract(edges) } } }
}
extension PHPhotoLibrary {
    @MainActor public func presentLimitedLibraryPicker(from c: UIViewController) { unready("the page on which an app is given more pictures") }
    @MainActor public func presentLimitedLibraryPicker(from c: UIViewController, completionHandler f: @escaping ([String]) -> Void) { unready("the page on which an app is given more pictures") }
}

/// What a view of SwiftUI's wants of the picker, and where the answer goes.
struct Asks {
    let one: Binding<PhotosPickerItem?>?, many: Binding<[PhotosPickerItem]>?, most: Int, how: PhotosPickerSelectionBehavior, matching: PHPickerFilter?, mode: PhotosPickerItem.EncodingDisambiguationPolicy
    var named = false
    var chosen: [PhotosPickerItem] { one.map { [$0.wrappedValue].compactMap { $0 } } ?? many?.wrappedValue ?? [] }
    func configuration(_ s: Stands) -> PHPickerConfiguration {
        var c = PHPickerConfiguration()
        (c.named, c.selectionLimit, c.filter, c.preferredAssetRepresentationMode) = (named, most, matching, mode.own)
        c.selection = switch how { case .ordered: .ordered; case .continuous: .continuous; case .continuousAndOrdered: .continuousAndOrdered; default: .default }
        (c.preselectedAssetIdentifiers, c.disabledCapabilities, c.mode) = (chosen.compactMap(\.itemIdentifier), s.without, s.style == .compact ? .compact : .default)
        return c
    }
}
struct Opens: ViewModifier {
    @Binding var open: Bool
    let asks: Asks
    @Environment(\.pickerStands) private var stands
    func body(content: Content) -> some View { content.sheet(isPresented: $open) { Chooser(asks: asks, stands: stands) { open = false }.ignoresSafeArea() } }
}
struct Chooser: UIViewControllerRepresentable {
    let asks: Asks, stands: Stands, close: () -> Void
    final class Ear: PHPickerViewControllerDelegate {
        var own: Chooser
        init(_ c: Chooser) { own = c }
        func picker(_ p: PHPickerViewController, didFinishPicking all: [PHPickerResult]) {
            let live = own.asks.how == .continuous || own.asks.how == .continuousAndOrdered, before = own.asks.chosen
            // Closed without any, what was chosen before stays.
            if !all.isEmpty || live {
                let items = all.map { r in before.first { r.assetIdentifier != nil && $0.itemIdentifier == r.assetIdentifier } ?? PhotosPickerItem(given: r.itemProvider, itemIdentifier: r.assetIdentifier) }
                own.asks.one?.wrappedValue = items.first
                own.asks.many?.wrappedValue = items
            }
            if !live { own.close() }
        }
    }
    func makeCoordinator() -> Ear { Ear(self) }
    func makeUIViewController(context: Context) -> PHPickerViewController {
        let c = PHPickerViewController(configuration: asks.configuration(stands))
        (c.delegate, c.bare, c.stands) = (context.coordinator, stands.bare.isSuperset(of: .vertical), stands.style != .presentation)
        return c
    }
    func updateUIViewController(_ c: PHPickerViewController, context: Context) { context.coordinator.own = self }
}
