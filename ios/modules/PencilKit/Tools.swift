import Foundation
import UIKit

// What is drawn with, and the palette it is picked from

public protocol PKTool {}
public struct PKInkingTool: PKTool, Equatable, @unchecked Sendable {
    public typealias InkType = PKInk.InkType
    public var inkType: InkType, color: UIColor, width: CGFloat, azimuth: CGFloat
    public init(_ t: InkType, color: UIColor = .black, width: CGFloat? = nil) { self.init(t, color: color, width: width, azimuth: 0) }
    public init(_ t: InkType, color: UIColor = .black, width: CGFloat? = nil, azimuth: CGFloat) { let r = t.validWidthRange; (inkType, self.color, self.width, self.azimuth) = (t, color, width.map { t.clamps ? min(max($0, r.lowerBound), r.upperBound) : $0 } ?? t.defaultWidth, azimuth) }
    public init(ink: PKInk, width: CGFloat) { self.init(ink.inkType, color: ink.color, width: width) }
    public var ink: PKInk { get { PKInk(inkType, color: color) } set { (inkType, color) = (newValue.inkType, newValue.color) } }
    public var requiredContentVersion: PKContentVersion { inkType.requiredContentVersion }
    /// As light in the dark as it was dark in the light, of the same hue.
    public static func convertColor(_ c: UIColor, from a: UIUserInterfaceStyle, to b: UIUserInterfaceStyle) -> UIColor {
        guard (a == .dark) != (b == .dark) else { return c }
        var (r, g, bl, al): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        guard c.getRed(&r, green: &g, blue: &bl, alpha: &al) else { return c }
        let move = 1 - max(r, g, bl) - min(r, g, bl)
        return UIColor(red: r + move, green: g + move, blue: bl + move, alpha: al)
    }
}
extension PKInkingTool: CustomStringConvertible {
    public var description: String {
        var (r, g, b, a) = (CGFloat.zero, CGFloat.zero, CGFloat.zero, CGFloat.zero)
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return "PKInkingTool(tool: <PKInkingTool: 0x\(String(UInt32(truncatingIfNeeded: inkType.hashValue), radix: 16)) \(inkType.rawValue) color=\(UIColor(red: r, green: g, blue: b, alpha: a)) width=\(String(format: "%.6f", width))>)"
    }
}
public struct PKEraserTool: PKTool, Equatable, Sendable {
    public enum EraserType: Hashable, Sendable {
        case vector, bitmap, fixedWidthBitmap
        public var defaultWidth: CGFloat { self == .fixedWidthBitmap ? 16.4 : 0 }
        public var validWidthRange: ClosedRange<CGFloat> { self == .fixedWidthBitmap ? 16.4...80.4 : 0...0 }
    }
    public var eraserType: EraserType, width: CGFloat
    public init(_ t: EraserType, width: CGFloat? = nil) { (eraserType, self.width) = (t, t == .vector ? 0 : width ?? 0) }
    /// Half of what a finger takes away. Without a width of its own, as wide as Apple's did.
    var reach: CGFloat { width > 0 ? width / 2 : eraserType == .fixedWidthBitmap ? 8.2 : 20.3 }
}
public struct PKLassoTool: PKTool, Equatable, Sendable { public init() {} }

open class PKToolPickerItem: NSObject, @unchecked Sendable { public let identifier: String; fileprivate init(own: String) { identifier = own } }
open class PKToolPickerInkingItem: PKToolPickerItem, @unchecked Sendable {
    open fileprivate(set) var inkingTool: PKInkingTool
    open var allowsColorSelection = true
    public init(type: PKInk.InkType, color: UIColor = .black, width: CGFloat? = nil, azimuth: CGFloat? = nil, identifier: String? = nil) { inkingTool = PKInkingTool(type, color: color, width: width); super.init(own: identifier ?? type.rawValue) }
}
open class PKToolPickerEraserItem: PKToolPickerItem, @unchecked Sendable { open fileprivate(set) var eraserTool: PKEraserTool; public init(type: PKEraserTool.EraserType, width: CGFloat? = nil) { eraserTool = PKEraserTool(type, width: width); super.init(own: "com.apple.tool.eraser") } }
open class PKToolPickerLassoItem: PKToolPickerItem, @unchecked Sendable { public let lassoTool = PKLassoTool(); public init() { super.init(own: "com.apple.tool.lasso") } }
open class PKToolPickerRulerItem: PKToolPickerItem, @unchecked Sendable { public init() { super.init(own: "com.apple.tool.ruler") } }
open class PKToolPickerScribbleItem: PKToolPickerItem, @unchecked Sendable { public init() { super.init(own: "com.apple.PencilKit.scribble") } }
open class PKToolPickerCustomItem: PKToolPickerItem, @unchecked Sendable {
    public struct Configuration: @unchecked Sendable {
        public var identifier: String, name: String, defaultWidth: CGFloat = 0, widthVariants: [CGFloat: UIImage] = [:], defaultColor = UIColor.black, allowsColorSelection = false, toolAttributeControls: ToolAttributeControls = []
        public var imageProvider: ((PKToolPickerCustomItem) -> UIImage)?, viewControllerProvider: ((PKToolPickerCustomItem) -> UIViewController)?
        public init(identifier: String, name: String) { (self.identifier, self.name) = (identifier, name) }
        public struct ToolAttributeControls: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let width = Self(rawValue: 1), opacity = Self(rawValue: 2) }
    }
    public let configuration: Configuration
    open var color: UIColor, width: CGFloat, allowsColorSelection: Bool
    public init(configuration c: Configuration) { (configuration, color, width, allowsColorSelection) = (c, c.defaultColor, c.defaultWidth, c.allowsColorSelection); super.init(own: c.identifier) }
    open func reloadImage() {}
}

@MainActor @objc public protocol PKToolPickerObserver: NSObjectProtocol {
    @objc optional func toolPickerSelectedToolDidChange(_ p: PKToolPicker)
    @objc optional func toolPickerSelectedToolItemDidChange(_ p: PKToolPicker)
    @objc optional func toolPickerIsRulerActiveDidChange(_ p: PKToolPicker)
    @objc optional func toolPickerVisibilityDidChange(_ p: PKToolPicker)
    @objc optional func toolPickerFramesObscuredDidChange(_ p: PKToolPicker)
}
/// It knows what is picked and for whom it would be shown, but there is no palette to be seen.
@MainActor open class PKToolPicker: NSObject {
    private struct Ear { weak var one: (any PKToolPickerObserver)? }
    private final class Shown { weak var who: UIResponder?; init(_ r: UIResponder) { who = r } }
    private var ears: [Ear] = [], shown: [Shown] = []
    private static let one = PKToolPicker()
    open class func shared(for w: UIWindow) -> PKToolPicker? { one }
    public override init() { toolItems = [PKToolPickerInkingItem(type: .pen), PKToolPickerInkingItem(type: .monoline), PKToolPickerInkingItem(type: .marker), PKToolPickerEraserItem(type: .vector), PKToolPickerLassoItem(), PKToolPickerRulerItem(), PKToolPickerInkingItem(type: .pencil), PKToolPickerInkingItem(type: .crayon), PKToolPickerInkingItem(type: .fountainPen), PKToolPickerInkingItem(type: .reed), PKToolPickerInkingItem(type: .watercolor)]; super.init() }
    public init(toolItems i: [PKToolPickerItem]) { toolItems = i; super.init(); if let first = i.first { selectedToolItem = first } }
    public let toolItems: [PKToolPickerItem]
    open var selectedTool: any PKTool = PKInkingTool(.pen) { didSet { for e in ears { e.one?.toolPickerSelectedToolDidChange?(self) } } }
    open lazy var selectedToolItem: PKToolPickerItem = toolItems[0] {
        didSet {
            if let i = selectedToolItem as? PKToolPickerInkingItem { selectedTool = i.inkingTool } else if let i = selectedToolItem as? PKToolPickerEraserItem { selectedTool = i.eraserTool } else if selectedToolItem is PKToolPickerLassoItem { selectedTool = PKLassoTool() }
            for e in ears { e.one?.toolPickerSelectedToolItemDidChange?(self) }
        }
    }
    open var selectedToolItemIdentifier: String { get { selectedToolItem.identifier } set { if let i = toolItems.first(where: { $0.identifier == newValue }) { selectedToolItem = i } } }
    open var accessoryItem: UIBarButtonItem?, showsDrawingPolicyControls = true, stateAutosaveName: String?, overrideUserInterfaceStyle = UIUserInterfaceStyle.unspecified, colorUserInterfaceStyle = UIUserInterfaceStyle.unspecified, maximumSupportedContentVersion = PKContentVersion.latest, prefersDismissControlVisible = false
    open var isRulerActive = false { didSet { if isRulerActive != oldValue { for e in ears { e.one?.toolPickerIsRulerActiveDidChange?(self) } } } }
    open var isVisible: Bool { shown.contains { $0.who?.isFirstResponder == true } }
    open func addObserver(_ o: any PKToolPickerObserver) { if !ears.contains(where: { $0.one === o }) { ears.append(Ear(one: o)) }; if let c = o as? PKCanvasView { c.tool = selectedTool } }
    open func removeObserver(_ o: any PKToolPickerObserver) { ears.removeAll { $0.one == nil || $0.one === o } }
    open func setVisible(_ v: Bool, forFirstResponder r: UIResponder) {
        let was = isVisible
        shown.removeAll { $0.who == nil || $0.who === r }
        if v { shown.append(Shown(r)); _noted("PencilKit: the palette of tools isn't drawn; an app's own choice of a tool counts") }
        if was != isVisible { for e in ears { e.one?.toolPickerVisibilityDidChange?(self) } }
    }
    open func frameObscured(in v: UIView) -> CGRect { .null }
}
