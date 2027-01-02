@_exported import Foundation
@_exported import UIKit

// What an app shows inside of Messages. Nobody opens that here; what is sent can be put together, and a test can show the pages.

public let MSMessagesErrorDomain = "com.apple.messages.extensions.error", MSStickersErrorDomain = "com.apple.messages.stickers.error"
@_foreign public enum MSMessageErrorCode: Int, Sendable { case unknown = -1, fileNotFound = 1, fileUnreadable, improperFileType, improperFileURL, stickerFileImproperFileAttributes, stickerFileImproperFileSize, stickerFileImproperFileFormat, urlExceedsMaxSize, sendWithoutRecentInteraction, sendWhileNotVisible, apiUnavailableInPresentationContext }
@_foreign public enum MSMessagesAppPresentationStyle: UInt, Sendable { case compact, expanded, transcript }
@_foreign public enum MSMessagesAppPresentationContext: UInt, Sendable { case messages, media }
open class MSSession: NSObject, NSSecureCoding, @unchecked Sendable { public override init() {}; public static var supportsSecureCoding: Bool { true }; open func encode(with c: NSCoder) {}; public required init?(coder c: NSCoder) {} }
open class MSMessageLayout: NSObject, NSCopying, @unchecked Sendable { override init() {}; open func copy(with z: NSZone? = nil) -> Any { self } }
open class MSMessageTemplateLayout: MSMessageLayout, @unchecked Sendable {
    public override init() { super.init() }
    open var caption: String?, subcaption: String?, trailingCaption: String?, trailingSubcaption: String?, image: UIImage?, mediaFileURL: URL?, imageTitle: String?, imageSubtitle: String?
    open override func copy(with z: NSZone? = nil) -> Any { let o = MSMessageTemplateLayout(); (o.caption, o.subcaption, o.trailingCaption, o.trailingSubcaption, o.image, o.mediaFileURL, o.imageTitle, o.imageSubtitle) = (caption, subcaption, trailingCaption, trailingSubcaption, image, mediaFileURL, imageTitle, imageSubtitle); return o }
}
open class MSMessageLiveLayout: MSMessageLayout, @unchecked Sendable { public let alternateLayout: MSMessageTemplateLayout; public init(alternateLayout a: MSMessageTemplateLayout) { alternateLayout = a; super.init() } }
open class MSMessage: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let session: MSSession?
    open var isPending: Bool { false }
    open var senderParticipantIdentifier: UUID { UUID() }
    open var layout: MSMessageLayout?, url: URL?, shouldExpire = false, accessibilityLabelText: String?, summaryText: String?
    public override init() { session = nil }
    public init(session s: MSSession) { session = s }
    open func copy(with z: NSZone? = nil) -> Any { let m = session.map { MSMessage(session: $0) } ?? MSMessage(); (m.layout, m.url, m.shouldExpire, m.summaryText) = (layout, url, shouldExpire, summaryText); return m }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(url, forKey: "url"); c.encode(summaryText, forKey: "summaryText") }
    public required init?(coder c: NSCoder) { session = nil; url = c.decodeObject(forKey: "url") as? URL; summaryText = c.decodeObject(forKey: "summaryText") as? String }
}
open class MSSticker: NSObject, @unchecked Sendable { public let imageFileURL: URL, localizedDescription: String; public init(contentsOfFileURL u: URL, localizedDescription d: String) throws { guard FileManager.default.fileExists(atPath: u.path) else { throw NSError(domain: MSStickersErrorDomain, code: MSMessageErrorCode.fileNotFound.rawValue) }; (imageFileURL, localizedDescription) = (u, d) } }
open class MSConversation: NSObject, @unchecked Sendable {
    public let localParticipantIdentifier = UUID(), remoteParticipantIdentifiers: [UUID] = []
    open var selectedMessage: MSMessage? { nil }
    override init() {}
    private func no(_ f: (((any Error)?) -> Void)?) { DispatchQueue.main.async { f?(NSError(domain: MSMessagesErrorDomain, code: MSMessageErrorCode.sendWhileNotVisible.rawValue)) } }
    open func insert(_ m: MSMessage, completionHandler f: (((any Error)?) -> Void)? = nil) { no(f) }
    open func insert(_ s: MSSticker, completionHandler f: (((any Error)?) -> Void)? = nil) { no(f) }
    open func insertText(_ t: String, completionHandler f: (((any Error)?) -> Void)? = nil) { no(f) }
    open func insertAttachment(_ u: URL, withAlternateFilename n: String?, completionHandler f: (((any Error)?) -> Void)? = nil) { no(f) }
    open func send(_ m: MSMessage, completionHandler f: (((any Error)?) -> Void)? = nil) { no(f) }
    open func send(_ s: MSSticker, completionHandler f: (((any Error)?) -> Void)? = nil) { no(f) }
    open func sendText(_ t: String, completionHandler f: (((any Error)?) -> Void)? = nil) { no(f) }
}
open class MSMessagesAppViewController: UIViewController {
    open var activeConversation: MSConversation? { nil }
    open private(set) var presentationStyle = MSMessagesAppPresentationStyle.compact
    open var presentationContext: MSMessagesAppPresentationContext { .messages }
    open func willBecomeActive(with c: MSConversation) {}
    open func didBecomeActive(with c: MSConversation) {}
    open func willResignActive(with c: MSConversation) {}
    open func didResignActive(with c: MSConversation) {}
    open func willSelect(_ m: MSMessage, conversation c: MSConversation) {}
    open func didSelect(_ m: MSMessage, conversation c: MSConversation) {}
    open func didReceive(_ m: MSMessage, conversation c: MSConversation) {}
    open func didStartSending(_ m: MSMessage, conversation c: MSConversation) {}
    open func didCancelSending(_ m: MSMessage, conversation c: MSConversation) {}
    open func willTransition(to s: MSMessagesAppPresentationStyle) {}
    open func didTransition(to s: MSMessagesAppPresentationStyle) {}
    open func requestPresentationStyle(_ s: MSMessagesAppPresentationStyle) { willTransition(to: s); presentationStyle = s; didTransition(to: s) }
    open func dismiss() {}
}
@MainActor public protocol MSMessagesAppTranscriptPresentation: NSObjectProtocol { func contentSizeThatFits(_ s: CGSize) -> CGSize }
@_foreign public enum MSStickerSize: Int, Sendable { case small, regular, large }
open class MSStickerView: UIView {
    open var sticker: MSSticker? { didSet { show() } }
    private let image = UIImageView()
    public init(frame f: CGRect, sticker s: MSSticker?) { super.init(frame: f); sticker = s; set() }
    public override init(frame f: CGRect) { super.init(frame: f); set() }
    public required init?(coder c: NSCoder) { super.init(coder: c); set() }
    private func set() { image.frame = bounds; image.autoresizingMask = [.flexibleWidth, .flexibleHeight]; image.contentMode = .scaleAspectFit; addSubview(image); show() }
    private func show() { image.image = sticker.flatMap { UIImage(contentsOfFile: $0.imageFileURL.path) } }
    open var animationDuration: TimeInterval { 0 }
    open func startAnimating() {}
    open func stopAnimating() {}
    open var isAnimating: Bool { false }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { image.image?.size ?? .zero }
}
@MainActor public protocol MSStickerBrowserViewDataSource: NSObjectProtocol { func numberOfStickers(in v: MSStickerBrowserView) -> Int; func stickerBrowserView(_ v: MSStickerBrowserView, stickerAt: Int) -> MSSticker }
open class MSStickerBrowserView: UIView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    public let stickerSize: MSStickerSize
    open weak var dataSource: (any MSStickerBrowserViewDataSource)?
    private let all = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())
    public init(frame f: CGRect, stickerSize s: MSStickerSize) { stickerSize = s; super.init(frame: f); set() }
    public override init(frame f: CGRect) { stickerSize = .regular; super.init(frame: f); set() }
    public required init?(coder c: NSCoder) { stickerSize = .regular; super.init(coder: c); set() }
    private func set() { all.frame = bounds; all.autoresizingMask = [.flexibleWidth, .flexibleHeight]; all.dataSource = self; all.delegate = self; all.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "sticker"); addSubview(all) }
    open var contentOffset: CGPoint { get { all.contentOffset } set { all.contentOffset = newValue } }
    open var contentInset: UIEdgeInsets { get { all.contentInset } set { all.contentInset = newValue } }
    open func setContentOffset(_ p: CGPoint, animated a: Bool) { all.setContentOffset(p, animated: a) }
    open func reloadData() { all.reloadData() }
    public func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { dataSource?.numberOfStickers(in: self) ?? 0 }
    public func collectionView(_ c: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { let cell = c.dequeueReusableCell(withReuseIdentifier: "sticker", for: i); cell.contentView.subviews.forEach { $0.removeFromSuperview() }; if let s = dataSource?.stickerBrowserView(self, stickerAt: i.item) { let v = MSStickerView(frame: cell.contentView.bounds, sticker: s); v.autoresizingMask = [.flexibleWidth, .flexibleHeight]; cell.contentView.addSubview(v) }; return cell }
    public func collectionView(_ c: UICollectionView, layout l: UICollectionViewLayout, sizeForItemAt i: IndexPath) -> CGSize { let n: CGFloat = stickerSize == .small ? 4 : stickerSize == .regular ? 3 : 2, w = (c.bounds.width - 10 * (n - 1)) / n; return CGSize(width: w, height: w) }
}
open class MSStickerBrowserViewController: UIViewController, MSStickerBrowserViewDataSource {
    public let stickerSize: MSStickerSize
    public private(set) lazy var stickerBrowserView = MSStickerBrowserView(frame: .zero, stickerSize: stickerSize)
    public init(stickerSize s: MSStickerSize) { stickerSize = s; super.init(nibName: nil, bundle: nil) }
    public required init?(coder c: NSCoder) { stickerSize = .regular; super.init(coder: c) }
    open override func viewDidLoad() { super.viewDidLoad(); stickerBrowserView.frame = view.bounds; stickerBrowserView.autoresizingMask = [.flexibleWidth, .flexibleHeight]; stickerBrowserView.dataSource = self; view.addSubview(stickerBrowserView) }
    open func numberOfStickers(in v: MSStickerBrowserView) -> Int { 0 }
    open func stickerBrowserView(_ v: MSStickerBrowserView, stickerAt i: Int) -> MSSticker { fatalError("stickerBrowserView(_:stickerAt:) has not been implemented") }
}
