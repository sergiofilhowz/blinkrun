@_spi(Modules) @_exported import SwiftUI
import UniformTypeIdentifiers
@MainActor @preconcurrency public protocol QLPreviewItem: NSObjectProtocol { var previewItemURL: URL? { get }; var previewItemTitle: String? { get } }
extension QLPreviewItem { public var previewItemTitle: String? { nil } }
extension NSURL: @preconcurrency QLPreviewItem { public var previewItemURL: URL? { self as URL } }
@MainActor @preconcurrency public protocol QLPreviewControllerDataSource: AnyObject { func numberOfPreviewItems(in: QLPreviewController) -> Int; func previewController(_ c: QLPreviewController, previewItemAt: Int) -> any QLPreviewItem }
@MainActor @preconcurrency public protocol QLPreviewControllerDelegate: NSObjectProtocol { func previewControllerWillDismiss(_ c: QLPreviewController); func previewControllerDidDismiss(_ c: QLPreviewController) }
extension QLPreviewControllerDelegate { public func previewControllerWillDismiss(_ c: QLPreviewController) {}; public func previewControllerDidDismiss(_ c: QLPreviewController) {} }
@MainActor @preconcurrency open class QLPreviewController: UIViewController {
    open weak var dataSource: (any QLPreviewControllerDataSource)?
    open weak var delegate: (any QLPreviewControllerDelegate)?
    open var currentPreviewItemIndex = 0
    open func reloadData() {}
    open func refreshCurrentPreviewItem() {}
    /// The kinds that a phone shows.
    public class func canPreview(_ i: any QLPreviewItem) -> Bool { guard let u = i.previewItemURL, let t = UTType(filenameExtension: u.pathExtension) else { return false }; return [UTType.image, .pdf, .text, .audiovisualContent, .rtf].contains { t.conforms(to: $0) } || ["doc", "docx", "xls", "xlsx", "ppt", "pptx", "pages", "numbers", "key", "usdz", "zip"].contains(u.pathExtension.lowercased()) }
}

extension View {
    public nonisolated func quickLookPreview(_ item: Binding<URL?>) -> some View { kept("quickLookPreview", item) }
    public nonisolated func quickLookPreview<C: RandomAccessCollection>(_ item: Binding<C.Element?>, in all: C) -> some View where C.Element == URL { kept("quickLookPreview", item, all) }
}
