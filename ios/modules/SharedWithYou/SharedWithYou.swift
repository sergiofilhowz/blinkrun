@_exported import Foundation
@_exported import UIKit

// What friends sent in Messages that this app can open. Nobody sent anything.

@_foreign public enum SWHighlightCenterErrorCode: Int, Sendable { case noError, internalError, invalidURL, accessDenied }
open class SWHighlight: NSObject, @unchecked Sendable { public let identifier: any NSCopying & NSSecureCoding = UUID().uuidString as NSString, url: URL; init(_ u: URL) { url = u } }
open class SWCollaborationHighlight: SWHighlight, @unchecked Sendable { public let collaborationIdentifier = "", title: String? = nil, creationDate = Date() }
@MainActor public protocol SWHighlightCenterDelegate: NSObjectProtocol { func highlightCenterHighlightsDidChange(_ c: SWHighlightCenter) }
open class SWHighlightCenter: NSObject, @unchecked Sendable {
    public override init() {}
    open weak var delegate: (any SWHighlightCenterDelegate)?
    open var highlights: [SWHighlight] { [] }
    open class var highlightCollectionTitle: String { "Shared with You" }
    open class var isSystemCollaborationSupportAvailable: Bool { false }
    private var none: NSError { NSError(domain: "SWHighlightCenterErrorDomain", code: SWHighlightCenterErrorCode.accessDenied.rawValue) }
    open func getHighlight(for u: URL, completionHandler f: @escaping (SWHighlight?, (any Error)?) -> Void) { f(nil, none) }
    open func highlight(for u: URL) async throws -> SWHighlight { throw none }
}
open class SWAttributionView: UIView {
    @_foreign("SWAttributionViewDisplayContext") public enum DisplayContext: Int, Sendable { case summary, detail }
    @_foreign("SWAttributionViewHorizontalAlignment") public enum HorizontalAlignment: Int, Sendable { case `default`, leading, center, trailing }
    @_foreign("SWAttributionViewBackgroundStyle") public enum BackgroundStyle: Int, Sendable { case `default`, color, material }
    open var highlight: SWHighlight?, displayContext = DisplayContext.summary, horizontalAlignment = HorizontalAlignment.default, backgroundStyle = BackgroundStyle.default, preferredMaxLayoutWidth: CGFloat = 0, menuTitleForHideAction: String?, supplementalMenu: UIMenu?
}
