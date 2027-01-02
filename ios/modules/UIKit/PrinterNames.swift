import Foundation

// What an app says of printers by itself. There is none on this phone, as there is none at Apple's simulator.

public let UIPrintingNotAvailableError = 1, UIPrintNoContentError = 2, UIPrintUnknownImageFormatError = 3, UIPrintJobFailedError = 4
@_foreign public struct UIPrintError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("UIPrintErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = UIPrintError; case notAvailable = 1, noContent, unknownImageFormat, jobFailed }
    public static var _nsErrorDomain: String { UIPrintErrorDomain }
    public static var errorDomain: String { UIPrintErrorDomain }
    public static var notAvailable: Code { .notAvailable }
    public static var noContent: Code { .noContent }
    public static var unknownImageFormat: Code { .unknownImageFormat }
    public static var jobFailed: Code { .jobFailed }
}
@_foreign public nonisolated enum UIPrintRenderingQuality: Int, Sendable { case best, responsive }

@MainActor @preconcurrency public protocol UIPrinterPickerControllerDelegate: NSObjectProtocol {
    func printerPickerControllerParentViewController(_ c: UIPrinterPickerController) -> UIViewController?
    func printerPickerController(_ c: UIPrinterPickerController, shouldShow: UIPrinter) -> Bool
    func printerPickerControllerWillPresent(_ c: UIPrinterPickerController)
    func printerPickerControllerDidPresent(_ c: UIPrinterPickerController)
    func printerPickerControllerWillDismiss(_ c: UIPrinterPickerController)
    func printerPickerControllerDidDismiss(_ c: UIPrinterPickerController)
    func printerPickerControllerDidSelectPrinter(_ c: UIPrinterPickerController)
}
extension UIPrinterPickerControllerDelegate {
    public func printerPickerControllerParentViewController(_ c: UIPrinterPickerController) -> UIViewController? { nil }
    public func printerPickerController(_ c: UIPrinterPickerController, shouldShow: UIPrinter) -> Bool { true }
    public func printerPickerControllerWillPresent(_ c: UIPrinterPickerController) {}
    public func printerPickerControllerDidPresent(_ c: UIPrinterPickerController) {}
    public func printerPickerControllerWillDismiss(_ c: UIPrinterPickerController) {}
    public func printerPickerControllerDidDismiss(_ c: UIPrinterPickerController) {}
    public func printerPickerControllerDidSelectPrinter(_ c: UIPrinterPickerController) {}
}
@MainActor @preconcurrency public final class UIPrinterPickerController: NSObject {
    public typealias CompletionHandler = (UIPrinterPickerController, Bool, (any Error)?) -> Void
    public private(set) var selectedPrinter: UIPrinter?
    public weak var delegate: (any UIPrinterPickerControllerDelegate)?
    public init(initiallySelectedPrinter p: UIPrinter?) { selectedPrinter = p; super.init() }
    @discardableResult public func present(animated: Bool, completionHandler: CompletionHandler? = nil) -> Bool { unready("the screen that looks for printers: UIPrinterPickerController") }
    @discardableResult public func present(from r: CGRect, in v: UIView, animated: Bool, completionHandler: CompletionHandler? = nil) -> Bool { present(animated: animated, completionHandler: completionHandler) }
    @discardableResult public func present(from i: UIBarButtonItem, animated: Bool, completionHandler: CompletionHandler? = nil) -> Bool { present(animated: animated, completionHandler: completionHandler) }
    public func dismiss(animated: Bool) {}
}
/// An extension that finds printers for the phone. No phone that has none of its own asks it.
@MainActor @preconcurrency open class UIPrintServiceExtension: NSObject { public override init() { super.init() }; open func printerDestinations(for i: UIPrintInfo) -> [UIPrinterDestination] { [] } }
@MainActor @preconcurrency open class UIPrinterDestination: NSObject {
    open var url: URL, displayName: String?, txtRecord: Data?
    public init(url: URL) { self.url = url; super.init() }
    public convenience init(URL u: URL) { self.init(url: u) }
    public required init?(coder: NSCoder) { unready("a printer's address out of an archive") }
}
