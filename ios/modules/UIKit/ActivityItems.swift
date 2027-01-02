import CoreGraphics
import Foundation

// What a view or a screen has to share, asked for only once somebody wants to.

@_foreign public nonisolated struct UIActivityItemsConfigurationInteraction: Hashable, Sendable, RawRepresentable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ raw: String) { rawValue = raw }; public static let share = Self(rawValue: "UIActivityItemsConfigurationInteractionShare"), copy = Self(rawValue: "UIActivityItemsConfigurationInteractionCopy") }
@_foreign public nonisolated struct UIActivityItemsConfigurationMetadataKey: Hashable, Sendable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ raw: String) { rawValue = raw }
    public static let title = Self(rawValue: "UIActivityItemsConfigurationMetadataKeyTitle"), messageBody = Self(rawValue: "UIActivityItemsConfigurationMetadataKeyMessageBody"), linkPresentationMetadata = Self(rawValue: "UIActivityItemsConfigurationMetadataKeyLinkPresentationMetadata")
    public static let collaborationModeRestrictions = Self(rawValue: "UIActivityItemsConfigurationMetadataKeyCollaborationModeRestrictions"), shareRecipients = Self(rawValue: "UIActivityItemsConfigurationMetadataKeyShareRecipients")
}
@_foreign public nonisolated struct UIActivityItemsConfigurationPreviewIntent: Hashable, Sendable, RawRepresentable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ raw: String) { rawValue = raw }; public static let fullSize = Self(rawValue: "UIActivityItemsConfigurationPreviewIntentFullSize"), thumbnail = Self(rawValue: "UIActivityItemsConfigurationPreviewIntentThumbnail") }

@MainActor @preconcurrency public protocol UIActivityItemsConfigurationReading: NSObjectProtocol {
    var itemProvidersForActivityItemsConfiguration: [NSItemProvider] { get }
    func activityItemsConfigurationSupports(interaction: UIActivityItemsConfigurationInteraction) -> Bool
    func activityItemsConfigurationMetadata(key: UIActivityItemsConfigurationMetadataKey) -> Any?
    func activityItemsConfigurationMetadataForItem(at: Int, key: UIActivityItemsConfigurationMetadataKey) -> Any?
    func activityItemsConfigurationPreviewForItem(at: Int, intent: UIActivityItemsConfigurationPreviewIntent, suggestedSize: CGSize) -> NSItemProvider?
    var applicationActivitiesForActivityItemsConfiguration: [UIActivity]? { get }
}
extension UIActivityItemsConfigurationReading {
    public func activityItemsConfigurationSupports(interaction: UIActivityItemsConfigurationInteraction) -> Bool { interaction == .share }
    public func activityItemsConfigurationMetadata(key: UIActivityItemsConfigurationMetadataKey) -> Any? { nil }
    public func activityItemsConfigurationMetadataForItem(at: Int, key: UIActivityItemsConfigurationMetadataKey) -> Any? { nil }
    public func activityItemsConfigurationPreviewForItem(at: Int, intent: UIActivityItemsConfigurationPreviewIntent, suggestedSize: CGSize) -> NSItemProvider? { nil }
    public var applicationActivitiesForActivityItemsConfiguration: [UIActivity]? { nil }
}
@MainActor @preconcurrency open class UIActivityItemsConfiguration: NSObject, UIActivityItemsConfigurationReading {
    open weak var localObject: AnyObject?
    open var supportedInteractions = [UIActivityItemsConfigurationInteraction.share]
    open var metadataProvider: ((UIActivityItemsConfigurationMetadataKey) -> Any?)?, perItemMetadataProvider: ((Int, UIActivityItemsConfigurationMetadataKey) -> Any?)?
    open var previewProvider: ((Int, UIActivityItemsConfigurationPreviewIntent, CGSize) -> NSItemProvider?)?, applicationActivitiesProvider: (() -> [UIActivity]?)?
    public let itemProvidersForActivityItemsConfiguration: [NSItemProvider]
    public init(itemProviders: [NSItemProvider]) { itemProvidersForActivityItemsConfiguration = itemProviders; super.init() }
    public convenience init(objects: [any NSItemProviderWriting]) { self.init(itemProviders: objects.map { NSItemProvider(object: $0) }) }
    open func activityItemsConfigurationSupports(interaction: UIActivityItemsConfigurationInteraction) -> Bool { supportedInteractions.contains(interaction) }
    open func activityItemsConfigurationMetadata(key: UIActivityItemsConfigurationMetadataKey) -> Any? { metadataProvider?(key) }
    open func activityItemsConfigurationMetadataForItem(at i: Int, key: UIActivityItemsConfigurationMetadataKey) -> Any? { perItemMetadataProvider?(i, key) }
    open func activityItemsConfigurationPreviewForItem(at i: Int, intent: UIActivityItemsConfigurationPreviewIntent, suggestedSize: CGSize) -> NSItemProvider? { previewProvider?(i, intent, suggestedSize) }
    open var applicationActivitiesForActivityItemsConfiguration: [UIActivity]? { applicationActivitiesProvider?() }
}
extension UIActivityViewController {
    /// What the providers bring comes by and by, and the sheet has what can be done with it once it is there.
    public convenience init(activityItemsConfiguration c: any UIActivityItemsConfigurationReading) {
        self.init(activityItems: [], applicationActivities: c.applicationActivitiesForActivityItemsConfiguration)
        name = c.activityItemsConfigurationMetadata(key: .title) as? String
        let all = c.itemProvidersForActivityItemsConfiguration
        for (i, p) in all.enumerated() {
            if name == nil, all.count == 1 { name = c.activityItemsConfigurationMetadataForItem(at: i, key: .title) as? String }
            func put(_ o: Any?) { if let o { nonisolated(unsafe) let o = o; DispatchQueue.main.async { MainActor.assumeIsolated { self.brings(o, at: i) } } } }
            if p.canLoadObject(ofClass: UIImage.self) { p.loadObject(ofClass: UIImage.self) { o, _ in put(o) } }
            else if p.canLoadObject(ofClass: NSURL.self) { p.loadObject(ofClass: NSURL.self) { o, _ in put((o as? NSURL).map { $0 as URL }) } }
            else if p.canLoadObject(ofClass: NSString.self) { p.loadObject(ofClass: NSString.self) { o, _ in put((o as? NSString).map { $0 as String }) } }
            else if let type = p.registeredTypeIdentifiers.first {
                // Anything else is a file of that kind.
                p.loadFileRepresentation(forTypeIdentifier: type) { u, _ in
                    guard let u else { return }
                    let to = Filed.free(u.lastPathComponent, in: FileManager.default.temporaryDirectory)
                    if (try? FileManager.default.copyItem(at: u, to: to)) != nil { put(to) }
                }
            }
        }
        guard !all.isEmpty else { return }
        c.activityItemsConfigurationPreviewForItem(at: 0, intent: .thumbnail, suggestedSize: CGSize(width: 48, height: 48))?.loadObject(ofClass: UIImage.self) { i, _ in
            nonisolated(unsafe) let i = i as? UIImage
            DispatchQueue.main.async { MainActor.assumeIsolated { self.face = i } }
        }
    }
}
