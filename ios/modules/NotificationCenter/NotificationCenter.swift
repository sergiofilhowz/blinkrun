@_exported import UIKit

// The widgets of before WidgetKit, which no phone shows any more: what a controller of one says is taken, and nothing comes of it.

@_foreign("NCUpdateResult") public enum NCUpdateResult: UInt, Sendable { case newData, noData, failed }
@_foreign("NCWidgetDisplayMode") public enum NCWidgetDisplayMode: Int, Sendable { case compact, expanded }
@MainActor @preconcurrency public protocol NCWidgetProviding: NSObjectProtocol { func widgetPerformUpdate(completionHandler: @escaping (NCUpdateResult) -> Void); func widgetActiveDisplayModeDidChange(_ m: NCWidgetDisplayMode, withMaximumSize: CGSize) }
extension NCWidgetProviding { public func widgetPerformUpdate(completionHandler f: @escaping (NCUpdateResult) -> Void) { f(.noData) }; public func widgetActiveDisplayModeDidChange(_ m: NCWidgetDisplayMode, withMaximumSize: CGSize) {} }
@MainActor @preconcurrency open class NCWidgetController: NSObject { public override init() {}; open func setHasContent(_ has: Bool, forWidgetWithBundleIdentifier: String) {} }
extension NSExtensionContext {
    @MainActor public var widgetLargestAvailableDisplayMode: NCWidgetDisplayMode { get { .compact } set {} }
    @MainActor public var widgetActiveDisplayMode: NCWidgetDisplayMode { .compact }
    @MainActor public func widgetMaximumSize(for m: NCWidgetDisplayMode) -> CGSize { CGSize(width: 359, height: 110) }
}
