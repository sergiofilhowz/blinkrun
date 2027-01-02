import CoreGraphics

// What the newest systems let an app say of its bars and their buttons.

@_foreign public nonisolated enum UIBarMinimizationBehavior: Int, Sendable { case automatic, never, onScrollDown, onScrollUp }
@_foreign public nonisolated enum UIBarMinimizationRestorationBehavior: Int, Sendable { case automatic, atScrollEdge }
@_foreign public nonisolated enum UIBarMinimizationSafeAreaAdjustment: Int, Sendable { case automatic, enabled, disabled }
/// Whether a bar grows small while what is under it is scrolled, and when it comes back
public nonisolated struct UIBarMinimization: Hashable, Sendable {
    public var minimizationBehavior = UIBarMinimizationBehavior.automatic, restorationBehavior = UIBarMinimizationRestorationBehavior.automatic, safeAreaAdjustment = UIBarMinimizationSafeAreaAdjustment.automatic
    public init() {}
}

/// Which buttons stay where a bar has no room for all: the higher, the longer
public nonisolated struct UIBarButtonItemVisibilityPriority: RawRepresentable, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public init(_ rawValue: Int) { self.rawValue = rawValue }
    public init(higherThan p: Self) { rawValue = p.rawValue + 1 }
    public init(lowerThan p: Self) { rawValue = p.rawValue - 1 }
    public static let low = Self(-250), standard = Self(0), high = Self(250)
}
extension UINavigationItem {
    @_foreign("UINavigationItemTitleAlignment") public nonisolated enum TitleAlignment: Int, Sendable { case automatic, leading, center }
    /// In the middle is where a phone has it anyway.
    public var titleAlignment: TitleAlignment { get { more?.stands ?? .automatic } set { if newValue == .leading { unready("a title at the start of its bar") }; says(\.stands, newValue) } }
    public var navigationBarMinimization: UIBarMinimization { get { more?.shrinks ?? UIBarMinimization() } set { if [.onScrollDown, .onScrollUp].contains(newValue.minimizationBehavior) { unready("a bar at the top that grows small while one scrolls") as Void }; says(\.shrinks, newValue) } }
    /// Only a phone that folds has such a bar.
    public var verticalBarCompressionBehavior: UIVerticalBarCompressionBehavior { get { more?.squeezes ?? .automatic } set { says(\.squeezes, newValue) } }
}
extension UIBarButtonItem {
    @_foreign("UIBarButtonItemAxisBehavior") public nonisolated enum AxisBehavior: Int, Sendable { case automatic, horizontalOnly, verticalPreferred }
    /// None, which still is where one piece of glass ends and the next begins
    public class func fixedSpace() -> Self { fixedSpace(0) as! Self }
    public var visibilityPriority: UIBarButtonItemVisibilityPriority { get { more?.priority ?? .standard } set { says(\.priority, newValue) } }
    /// Only a bar that stands on its side goes by it, and only a phone that folds has one.
    public var axisBehavior: AxisBehavior { get { more?.axis ?? .automatic } set { says(\.axis, newValue) } }
    public var isPaddingRemoved: Bool { get { false } set { if newValue { unready("a button of a bar without the room around it") } } }
    public convenience init(title: String?, image: UIImage?, target: AnyObject?, action: Selector?, menu: UIMenu? = nil) { self.init(title: title, image: image, menu: menu); (self.target, self.action) = (target, action) }
    public convenience init(image: UIImage?, landscapeImagePhone: UIImage?, style: Style, target: Any?, action: Selector?) { self.init(image: image, style: style, target: target, action: action); self.landscapeImagePhone = landscapeImagePhone }
}
extension UIBarButtonItemGroup { public class func fixedSpace() -> UIBarButtonItemGroup { UIBarButtonItemGroup(barButtonItems: [.fixedSpace()], representativeItem: nil) } }
