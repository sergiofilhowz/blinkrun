import AVFoundation
import AVKit
@_spi(Modules) @_exported import SwiftUI
@_spi(Modules) import UIKit
import UniformTypeIdentifiers
@MainActor @preconcurrency public protocol QLPreviewItem: NSObjectProtocol { var previewItemURL: URL? { get }; var previewItemTitle: String? { get } }
extension QLPreviewItem { public var previewItemTitle: String? { nil } }
extension NSURL: @preconcurrency QLPreviewItem { public var previewItemURL: URL? { self as URL } }
@MainActor @preconcurrency public protocol QLPreviewControllerDataSource: AnyObject { func numberOfPreviewItems(in: QLPreviewController) -> Int; func previewController(_ c: QLPreviewController, previewItemAt: Int) -> any QLPreviewItem }
@_foreign public enum QLPreviewItemEditingMode: Int, Sendable { case disabled, updateContents, createCopy }
@MainActor @preconcurrency public protocol QLPreviewControllerDelegate: NSObjectProtocol {
    func previewControllerWillDismiss(_ c: QLPreviewController)
    func previewControllerDidDismiss(_ c: QLPreviewController)
    func previewController(_ c: QLPreviewController, shouldOpen: URL, for: any QLPreviewItem) -> Bool
    func previewController(_ c: QLPreviewController, frameFor: any QLPreviewItem, inSourceView: AutoreleasingUnsafeMutablePointer<UIView?>) -> CGRect
    func previewController(_ c: QLPreviewController, transitionImageFor: any QLPreviewItem, contentRect: UnsafeMutablePointer<CGRect>) -> UIImage?
    func previewController(_ c: QLPreviewController, transitionViewFor: any QLPreviewItem) -> UIView?
    func previewController(_ c: QLPreviewController, editingModeFor: any QLPreviewItem) -> QLPreviewItemEditingMode
    func previewController(_ c: QLPreviewController, didUpdateContentsOf: any QLPreviewItem)
    func previewController(_ c: QLPreviewController, didSaveEditedCopyOf: any QLPreviewItem, at: URL)
}
extension QLPreviewControllerDelegate {
    public func previewControllerWillDismiss(_ c: QLPreviewController) {}
    public func previewControllerDidDismiss(_ c: QLPreviewController) {}
    public func previewController(_ c: QLPreviewController, shouldOpen: URL, for: any QLPreviewItem) -> Bool { true }
    public func previewController(_ c: QLPreviewController, frameFor: any QLPreviewItem, inSourceView: AutoreleasingUnsafeMutablePointer<UIView?>) -> CGRect { .zero }
    public func previewController(_ c: QLPreviewController, transitionImageFor: any QLPreviewItem, contentRect: UnsafeMutablePointer<CGRect>) -> UIImage? { nil }
    public func previewController(_ c: QLPreviewController, transitionViewFor: any QLPreviewItem) -> UIView? { nil }
    public func previewController(_ c: QLPreviewController, editingModeFor: any QLPreviewItem) -> QLPreviewItemEditingMode { .disabled }
    public func previewController(_ c: QLPreviewController, didUpdateContentsOf: any QLPreviewItem) {}
    public func previewController(_ c: QLPreviewController, didSaveEditedCopyOf: any QLPreviewItem, at: URL) {}
}
/// Files beside each other, as UIKit shows them. Nobody can write on them here: an app that wants that is told of no change. Films and sounds play.
@MainActor @preconcurrency open class QLPreviewController: UIViewController {
    open weak var dataSource: (any QLPreviewControllerDataSource)? { didSet { reloadData() } }
    open weak var delegate: (any QLPreviewControllerDelegate)?
    fileprivate let screen = FileScreen()
    private var all: [Int: any QLPreviewItem] = [:], wanted: Int?, asked = false
    public override init(nibName n: String?, bundle b: Bundle?) { super.init(nibName: n, bundle: b); modalPresentationStyle = .fullScreen }
    public required init?(coder: NSCoder) { super.init(coder: coder); modalPresentationStyle = .fullScreen }
    /// None before it knows what there is: measured.
    open var currentPreviewItemIndex: Int { get { isViewLoaded && screen.count > 0 ? screen.index : wanted ?? NSNotFound } set { wanted = newValue; if isViewLoaded, screen.count > 0 { screen.index = newValue; screen.show() } } }
    open var currentPreviewItem: (any QLPreviewItem)? { let i = currentPreviewItemIndex; return isViewLoaded && i >= 0 && i < screen.count ? item(i) : nil }
    open override var prefersStatusBarHidden: Bool { screen.isBare }
    open override func viewDidLoad() {
        super.viewDidLoad()
        screen.other = { u in
            guard let t = UTType(filenameExtension: u.pathExtension), t.conforms(to: .audiovisualContent) else { return nil }
            let c = AVPlayerViewController()
            c.player = AVPlayer(url: u)
            return c
        }
        screen.closes = { [unowned self] in
            delegate?.previewControllerWillDismiss(self)
            dismiss(animated: true) { [self] in delegate?.previewControllerDidDismiss(self) }
        }
        screen.item = { [unowned self] i in let p = item(i); return p.map { FileScreen.Item($0.previewItemURL, $0.previewItemTitle) } ?? FileScreen.Item(nil, nil) }
        reads()
        screen.goes(into: self)
    }
    /// Each is asked for when it, or the one before it, is to be seen.
    private func item(_ i: Int) -> (any QLPreviewItem)? {
        if let p = all[i] { return p }
        guard let p = dataSource?.previewController(self, previewItemAt: i) else { return nil }
        all[i] = p
        // Nobody can write on it, whatever the app says.
        _ = delegate?.previewController(self, editingModeFor: p)
        return p
    }
    private func reads() { all = [:]; (screen.count, screen.index) = (max(0, dataSource?.numberOfPreviewItems(in: self) ?? 0), wanted ?? 0) }
    /// Out of which view it comes, if the app says so
    private var source: UIView? { asked = true; return currentPreviewItem.flatMap { delegate?.previewController(self, transitionViewFor: $0) } }
    @_spi(Modules) open override func grower(goes: Bool, over near: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { loadViewIfNeeded(); grows(from: source); return super.grower(goes: goes, over: near) }
    open override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); if !asked { _ = source } }
    open func reloadData() { guard isViewLoaded else { return }; wanted = screen.count > 0 ? screen.index : wanted; reads(); screen.show() }
    open func refreshCurrentPreviewItem() { all[currentPreviewItemIndex] = nil; if isViewLoaded { screen.show() } }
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
    final class Coordinator: NSObject, QLPreviewControllerDataSource, QLPreviewControllerDelegate {
        var urls: [URL] = [], closes: () -> Void = {}
        func previewControllerDidDismiss(_ c: QLPreviewController) { closes() }
        func numberOfPreviewItems(in: QLPreviewController) -> Int { urls.count }
        func previewController(_ c: QLPreviewController, previewItemAt i: Int) -> any QLPreviewItem { urls[i] as NSURL }
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIViewController(context: Context) -> QLPreviewController { let c = QLPreviewController(); (c.dataSource, c.delegate) = (context.coordinator, context.coordinator); updateUIViewController(c, context: context); return c }
    func updateUIViewController(_ c: QLPreviewController, context: Context) {
        context.coordinator.closes = { self.item = nil }
        guard let item else { return }
        let urls = all.contains(item) ? all : [item]
        // Who turns the page chooses another.
        c.screen.turned = { self.item = urls[$0] }
        guard urls != context.coordinator.urls || c.screen.count == 0 || urls[c.currentPreviewItemIndex] != item else { return }
        context.coordinator.urls = urls
        c.currentPreviewItemIndex = urls.firstIndex(of: item) ?? 0
        c.reloadData()
    }
}
