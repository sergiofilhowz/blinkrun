import CoreGraphics
@_spi(Modules) import Foundation

// A pencil, an app's measured clicks, pictures read by a reader, and a screen for a word. A phone has no pencil, so nothing ever hears of one.

@_foreign public nonisolated enum UIPencilPreferredAction: Int, Sendable { case ignore, switchEraser, switchPrevious, showColorPalette, showInkAttributes, showContextualPalette, runSystemShortcut }
@MainActor @preconcurrency public protocol UIPencilInteractionDelegate: NSObjectProtocol {
    func pencilInteractionDidTap(_ i: UIPencilInteraction)
    func pencilInteraction(_ i: UIPencilInteraction, didReceiveTap: UIPencilInteraction.Tap)
    func pencilInteraction(_ i: UIPencilInteraction, didReceiveSqueeze: UIPencilInteraction.Squeeze)
}
extension UIPencilInteractionDelegate {
    public func pencilInteractionDidTap(_ i: UIPencilInteraction) {}
    public func pencilInteraction(_ i: UIPencilInteraction, didReceiveTap: UIPencilInteraction.Tap) {}
    public func pencilInteraction(_ i: UIPencilInteraction, didReceiveSqueeze: UIPencilInteraction.Squeeze) {}
}
/// No pencil touches or hovers over this phone, and so nobody gets one of these three.
@MainActor @preconcurrency public final class UIPencilHoverPose: NSObject { public let location = CGPoint.zero, zOffset: CGFloat = 0, azimuthAngle: CGFloat = 0, altitudeAngle: CGFloat = 0, rollAngle: CGFloat = 0; override init() { super.init() }; public var azimuthUnitVector: CGVector { CGVector(dx: cos(azimuthAngle), dy: sin(azimuthAngle)) } }
@MainActor @preconcurrency public final class UIPencilInteraction: Interaction {
    @_foreign public nonisolated enum Phase: UInt, Sendable { case began, changed, ended, cancelled }
    @MainActor @preconcurrency public final class Tap: NSObject { public let timestamp: TimeInterval = 0, hoverPose: UIPencilHoverPose? = nil; override init() { super.init() } }
    @MainActor @preconcurrency public final class Squeeze: NSObject { public let phase = Phase.ended, timestamp: TimeInterval = 0, hoverPose: UIPencilHoverPose? = nil; override init() { super.init() } }
    public class var preferredTapAction: UIPencilPreferredAction { .switchEraser }
    public class var preferredSqueezeAction: UIPencilPreferredAction { .showContextualPalette }
    public class var prefersPencilOnlyDrawing: Bool { false }
    public class var prefersHoverToolPreview: Bool { false }
    public weak var delegate: (any UIPencilInteractionDelegate)?
    public var isEnabled = true
    public override init() { super.init() }
    public init(delegate d: any UIPencilInteractionDelegate) { delegate = d; super.init() }
}
@MainActor @preconcurrency open class UICanvasFeedbackGenerator: UIFeedbackGenerator { open func alignmentOccurred(at p: CGPoint) {}; open func pathCompleted(at p: CGPoint) {} }

/// Who sold what an advertisement led to, without saying who bought it
@MainActor @preconcurrency open class UIEventAttribution: NSObject, NSCopying {
    public let sourceIdentifier: UInt8, destinationURL: URL, reportEndpoint: URL? = nil, sourceDescription: String, purchaser: String
    public init(sourceIdentifier i: UInt8, destinationURL u: URL, sourceDescription s: String, purchaser p: String) { (sourceIdentifier, destinationURL, sourceDescription, purchaser) = (i, u, s, p); super.init() }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
/// Lies over an advertisement, and lets fingers through.
@MainActor @preconcurrency open class UIEventAttributionView: UIView { open override func hitTest(_ p: CGPoint, with e: UIEvent?) -> UIView? { nil } }

/// Reads pictures, off the main thread too.
@MainActor @preconcurrency public final class UIImageReader: NSObject {
    public nonisolated struct Configuration: Sendable { public var prefersHighDynamicRange = false, preparesImagesForDisplay = false, pixelsPerInch: CGFloat = 0, preferredThumbnailSize = CGSize.zero; public init() {} }
    public nonisolated let configuration: Configuration
    public nonisolated static let `default` = UIImageReader(configuration: Configuration())
    public nonisolated init(configuration c: Configuration) { configuration = c; super.init() }
    private nonisolated func sized(_ i: UIImage?) -> UIImage? { guard let i, configuration.preferredThumbnailSize != .zero else { return i }; return i.preparingThumbnail(of: configuration.preferredThumbnailSize) ?? i }
    public nonisolated func image(contentsOf u: URL) -> UIImage? { (try? Data(contentsOf: u)).flatMap(image(data:)) }
    public nonisolated func image(data d: Data) -> UIImage? { sized(UIImage(data: d)) }
    public nonisolated func image(contentsOf u: URL) async -> UIImage? { let d = try? Data(contentsOf: u); return d.flatMap { sized(UIImage(data: $0)) } }
    public nonisolated func image(data d: Data) async -> UIImage? { sized(UIImage(data: d)) }
}

/// What a word means. This phone has no dictionary, as Apple's simulator has none until somebody loads one.
@MainActor @preconcurrency open class UIReferenceLibraryViewController: UIViewController {
    private let term: String
    public class func dictionaryHasDefinition(forTerm: String) -> Bool { false }
    public init(term t: String) { term = t; super.init(nibName: nil, bundle: nil) }
    public required init(coder: NSCoder) { term = ""; super.init(coder: coder)! }
    open override func viewDidLoad() {
        super.viewDidLoad()
        let c = UIViewController(), n = UINavigationController(rootViewController: c)
        c.title = term
        c.view.backgroundColor = .systemBackground
        let x = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [unowned self] _ in dismiss(animated: true) })
        (x.accessibilityIdentifier, x.accessibilityLabel) = ("DDUIDone", "close")
        c.navigationItem.rightBarButtonItem = x
        var none = UIContentUnavailableConfiguration.empty()
        none.text = String(system: "No Content Found")
        none.textProperties.font = .systemFont(ofSize: 22, weight: .bold)
        (none.textToButtonPadding, none.buttonToSecondaryButtonPadding, c.additionalSafeAreaInsets.top) = (13, 1, 20 / 3)
        none.button.title = String(system: "Search Web")
        none.buttonProperties.primaryAction = UIAction { [term] _ in
            var u = URLComponents(string: "x-web-search://")!
            u.query = term
            u.url.map { UIApplication.shared.open($0) }
        }
        none.secondaryButton.title = String(system: "Manage Dictionaries")
        none.secondaryButtonProperties.primaryAction = UIAction { _ in unready("the settings of dictionaries") }
        c.contentUnavailableConfiguration = none
        addChild(n)
        (n.view.frame, n.view.autoresizingMask) = (view.bounds, [.flexibleWidth, .flexibleHeight])
        view.addSubview(n.view)
        n.didMove(toParent: self)
    }
}
/// A controller that only holds the field of a search
@MainActor @preconcurrency open class UISearchContainerViewController: UIViewController {
    public let searchController: UISearchController
    public init(searchController c: UISearchController) { searchController = c; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { nil }
    open override func viewDidLoad() { super.viewDidLoad(); addChild(searchController); searchController.view.frame = view.bounds; view.addSubview(searchController.view); searchController.didMove(toParent: self) }
}

// MARK: Places by name

/// What a table or a collection shows, by a name that stays when the app is opened again
@MainActor @preconcurrency public protocol UIDataSourceModelAssociation { func modelIdentifierForElement(at: IndexPath, in: UIView) -> String?; func indexPathForElement(withModelIdentifier: String, in: UIView) -> IndexPath? }
/// The places that the app knows, where a table shows something else between them
@MainActor @preconcurrency public protocol UIDataSourceTranslating: NSObjectProtocol {
    func presentationSectionIndex(forDataSourceSectionIndex: Int) -> Int
    func dataSourceSectionIndex(forPresentationSectionIndex: Int) -> Int
    func presentationIndexPath(forDataSourceIndexPath: IndexPath?) -> IndexPath?
    func dataSourceIndexPath(forPresentationIndexPath: IndexPath?) -> IndexPath?
    func performUsingPresentationValues(_ f: () -> Void)
}
