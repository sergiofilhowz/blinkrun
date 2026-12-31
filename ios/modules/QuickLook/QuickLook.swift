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
    public nonisolated func quickLookPreview(_ item: Binding<URL?>) -> some View { MainActor.assumeIsolated { modifier(Previewed(item: item, all: [])) } }
    public nonisolated func quickLookPreview<C: RandomAccessCollection>(_ item: Binding<C.Element?>, in all: C) -> some View where C.Element == URL { MainActor.assumeIsolated { modifier(Previewed(item: item, all: Array(all))) } }
}
/// The file over the whole screen, until it is closed.
private struct Previewed: ViewModifier {
    @Binding var item: URL?
    let all: [URL]
    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: Binding(get: { item != nil }, set: { if !$0 { item = nil } })) { Preview(item: $item, all: all) }
    }
}
private struct Preview: UIViewControllerRepresentable {
    @Binding var item: URL?
    let all: [URL]
    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        var urls: [URL] = []
        func numberOfPreviewItems(in: QLPreviewController) -> Int { urls.count }
        func previewController(_ c: QLPreviewController, previewItemAt i: Int) -> any QLPreviewItem { urls[i] as NSURL }
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIViewController(context: Context) -> QLPreviewController { let c = QLPreviewController(); c.dataSource = context.coordinator; updateUIViewController(c, context: context); return c }
    func updateUIViewController(_ c: QLPreviewController, context: Context) {
        guard let item else { return }
        context.coordinator.urls = all.contains(item) ? all : [item]
        c.currentPreviewItemIndex = all.firstIndex(of: item) ?? 0
        c.reloadData()
    }
}
