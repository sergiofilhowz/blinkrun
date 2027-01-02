@_spi(Modules) import UIKit
import UniformTypeIdentifiers

// What a link leads to: its title and picture, read from the page itself, and a card that shows them. How the card looks wasn't compared
// with Apple's yet.

public let LPErrorDomain = "LPErrorDomain"
public struct LPError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("LPErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = LPError; case unknown = 1, metadataFetchFailed, metadataFetchCancelled, metadataFetchTimedOut, metadataFetchNotAllowed }
    public static var errorDomain: String { LPErrorDomain }
    public static let unknown = Code.unknown, metadataFetchFailed = Code.metadataFetchFailed, metadataFetchCancelled = Code.metadataFetchCancelled, metadataFetchTimedOut = Code.metadataFetchTimedOut, metadataFetchNotAllowed = Code.metadataFetchNotAllowed
}
open class LPLinkMetadata: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open var originalURL: URL?, url: URL?, title: String?, iconProvider: NSItemProvider?, imageProvider: NSItemProvider?, videoProvider: NSItemProvider?, remoteVideoURL: URL?
    public override init() { super.init() }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(originalURL as NSURL?, forKey: "originalURL"); c.encode(url as NSURL?, forKey: "URL"); c.encode(title as NSString?, forKey: "title"); c.encode(remoteVideoURL as NSURL?, forKey: "remoteVideoURL") }
    public required init?(coder c: NSCoder) {
        super.init()
        (originalURL, url, remoteVideoURL) = (c.decodeObject(of: NSURL.self, forKey: "originalURL") as URL?, c.decodeObject(of: NSURL.self, forKey: "URL") as URL?, c.decodeObject(of: NSURL.self, forKey: "remoteVideoURL") as URL?)
        title = c.decodeObject(of: NSString.self, forKey: "title") as String?
    }
    public func copy(with: NSZone? = nil) -> Any { let m = LPLinkMetadata(); (m.originalURL, m.url, m.title, m.iconProvider, m.imageProvider, m.videoProvider, m.remoteVideoURL) = (originalURL, url, title, iconProvider, imageProvider, videoProvider, remoteVideoURL); return m }
}
extension LPLinkMetadata: Introduces { @_spi(Modules) public var introduced: (title: String?, from: URL?, icon: NSItemProvider?, picture: NSItemProvider?) { (title, originalURL ?? url, iconProvider, imageProvider) } }
extension UIDocumentProperties {
    /// Those of a file begin with where it is and what it is called.
    public var metadata: LPLinkMetadata {
        get { if let m = said as? LPLinkMetadata { return m }; let m = LPLinkMetadata(); (m.originalURL, m.url, m.title) = (url, url, url?.deletingPathExtension().lastPathComponent); return m }
        set { said = newValue.copy() as AnyObject }
    }
    /// Of a document that is in no file
    public convenience init(metadata m: LPLinkMetadata) { self.init(said: m) }
}
/// Good for one page.
open class LPMetadataProvider: NSObject, @unchecked Sendable {
    open var shouldFetchSubresources = true, timeout: TimeInterval = 30
    private var task: Task<Void, Never>?, isUsed = false
    public override init() { super.init() }
    open func cancel() { task?.cancel() }
    open func startFetchingMetadata(for u: URL, completionHandler f: @escaping @Sendable (LPLinkMetadata?, (any Error)?) -> Void) { startFetchingMetadata(for: URLRequest(url: u), completionHandler: f) }
    open func startFetchingMetadata(for r: URLRequest, completionHandler f: @escaping @Sendable (LPLinkMetadata?, (any Error)?) -> Void) {
        task = Task { do { f(try await startFetchingMetadata(for: r), nil) } catch { f(nil, error) } }
    }
    open func startFetchingMetadata(for u: URL) async throws -> LPLinkMetadata { try await startFetchingMetadata(for: URLRequest(url: u)) }
    open func startFetchingMetadata(for given: URLRequest) async throws -> LPLinkMetadata {
        precondition(!isUsed, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Trying to start fetching on an LPMetadataProvider that has already started. LPMetadataProvider is a one-shot object.'")
        isUsed = true
        var r = given
        r.timeoutInterval = timeout
        do {
            let (d, answer) = try await URLSession.shared.data(for: r)
            let m = LPLinkMetadata(), at = answer.url ?? given.url
            (m.originalURL, m.url) = (given.url, at)
            if answer.mimeType?.hasPrefix("image/") == true { m.imageProvider = Self.picture(at); return m }
            let page = Head(String(decoding: d.prefix(1 << 20), as: UTF8.self))
            m.title = page.meta["og:title"] ?? page.meta["twitter:title"] ?? page.title
            m.remoteVideoURL = (page.meta["og:video:url"] ?? page.meta["og:video"]).flatMap { URL(string: $0, relativeTo: at)?.absoluteURL }
            if let i = page.meta["og:image"] ?? page.meta["twitter:image"] { m.imageProvider = Self.picture(URL(string: i, relativeTo: at)?.absoluteURL) }
            m.iconProvider = Self.picture(URL(string: page.icon ?? "/favicon.ico", relativeTo: at)?.absoluteURL)
            return m
        } catch { throw LPError(Task.isCancelled ? .metadataFetchCancelled : (error as? URLError)?.code == .timedOut ? .metadataFetchTimedOut : .metadataFetchFailed, userInfo: [NSUnderlyingErrorKey: error]) }
    }
    /// Loaded once somebody wants it.
    private static func picture(_ u: URL?) -> NSItemProvider? {
        guard let u else { return nil }
        let p = NSItemProvider()
        p.registerDataRepresentation(forTypeIdentifier: UTType.image.identifier, visibility: .all) { done in Task { do { done(try await URLSession.shared.data(from: u).0, nil) } catch { done(nil, error) } }; return nil }
        return p
    }
}
/// What the head of a page says of it
private struct Head {
    var title: String?, icon: String?, meta: [String: String] = [:]
    init(_ s: String) {
        for m in s.matches(of: /<(title|meta|link)\b([^>]*)>/.ignoresCase()) {
            let kind = m.1.lowercased()
            if kind == "title" { if title == nil, let end = s[m.range.upperBound...].range(of: "</title", options: .caseInsensitive) { title = Self.plain(s[m.range.upperBound..<end.lowerBound]) }; continue }
            var at: [String: String] = [:]
            for a in m.2.matches(of: /([a-zA-Z:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))/) { at[a.1.lowercased()] = Self.plain(a.2 ?? a.3 ?? a.4 ?? "") }
            if kind == "meta" { if let n = at["property"] ?? at["name"], let c = at["content"], meta[n.lowercased()] == nil { meta[n.lowercased()] = c } }
            else if let rel = at["rel"]?.lowercased(), rel.contains("icon"), icon == nil || rel.contains("apple-touch") { icon = at["href"] }
        }
    }
    private static func plain(_ s: Substring) -> String {
        var s = String(s)
        for (a, b) in [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&#x27;", "'"), ("&nbsp;", " "), ("&amp;", "&")] { s = s.replacingOccurrences(of: a, with: b) }
        return s.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

/// A card: the picture, the title and whose page it is.
open class LPLinkView: UIView {
    open var metadata: LPLinkMetadata { didSet { fill() } }
    private let picture = UIImageView(), title = UILabel(), host = UILabel(), symbol = UIImageView(image: UIImage(systemName: "safari"))
    public init(url: URL) { metadata = LPLinkMetadata(); (metadata.originalURL, metadata.url) = (url, url); super.init(frame: .zero); begin() }
    public init(metadata: LPLinkMetadata) { self.metadata = metadata; super.init(frame: .zero); begin() }
    public override init(frame: CGRect) { metadata = LPLinkMetadata(); super.init(frame: frame); begin() }
    public required init?(coder: NSCoder) { nil }
    private func begin() {
        (backgroundColor, clipsToBounds) = (.secondarySystemFill, true)
        layer.cornerRadius = 16
        layer.cornerCurve = .continuous
        (title.font, title.numberOfLines) = (.preferredFont(forTextStyle: .subheadline).bold, 2)
        (host.font, host.textColor) = (.preferredFont(forTextStyle: .footnote), .secondaryLabel)
        (picture.contentMode, picture.clipsToBounds) = (.scaleAspectFill, true)
        symbol.tintColor = .secondaryLabel
        for v in [picture, title, host, symbol] { addSubview(v) }
        isAccessibilityElement = true
        accessibilityTraits = .link
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
        fill()
    }
    @objc private func tapped() { if let u = metadata.originalURL ?? metadata.url { UIApplication.shared.open(u) } }
    private func fill() {
        let u = metadata.originalURL ?? metadata.url, name = u?.host.map { $0.hasPrefix("www.") ? String($0.dropFirst(4)) : $0 } ?? ""
        title.text = metadata.title ?? name
        host.text = metadata.title == nil ? nil : name
        accessibilityLabel = [metadata.title, name].compactMap { $0 }.joined(separator: ", ")
        picture.image = nil
        if let p = metadata.imageProvider { let m = metadata; p.loadObject(ofClass: UIImage.self) { [weak self] i, _ in DispatchQueue.main.async { MainActor.assumeIsolated { if let self, self.metadata === m, let i = i as? UIImage { self.picture.image = i; self.setNeedsLayout(); self.invalidateIntrinsicContentSize() } } } } }
        setNeedsLayout()
        invalidateIntrinsicContentSize()
    }
    private func height(_ w: CGFloat) -> (picture: CGFloat, words: CGFloat) { (picture.image.map { min($0.size.height / max(1, $0.size.width), 1.25) * w } ?? 0, 24 + title.sizeThatFits(CGSize(width: w - (symbol.isHidden ? 32 : 68), height: .infinity)).height + (host.text == nil ? 0 : 2 + host.sizeThatFits(CGSize(width: w - 32, height: .infinity)).height)) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { let w = min(s.width > 0 ? s.width : 300, 300), h = height(w); return CGSize(width: w, height: h.picture + h.words) }
    open override var intrinsicContentSize: CGSize { sizeThatFits(.zero) }
    open override func layoutSubviews() {
        super.layoutSubviews()
        symbol.isHidden = picture.image != nil
        let b = bounds, words = height(b.width).words
        picture.frame = CGRect(x: 0, y: 0, width: b.width, height: max(0, b.height - words))
        let y = b.height - words + 12, w = b.width - (symbol.isHidden ? 32 : 68), t = title.sizeThatFits(CGSize(width: w, height: .infinity)).height
        title.frame = CGRect(x: 16, y: y, width: w, height: t)
        host.frame = CGRect(x: 16, y: y + t + 2, width: w, height: host.text == nil ? 0 : host.sizeThatFits(CGSize(width: w, height: .infinity)).height)
        symbol.frame = CGRect(x: b.width - 40, y: b.height - words / 2 - 12, width: 24, height: 24)
    }
}
extension UIFont { fileprivate var bold: UIFont { fontDescriptor.withSymbolicTraits(.traitBold).map { UIFont(descriptor: $0, size: 0) } ?? self } }
