import CoreGraphics

// What a screen may say that few say: where the phone stays as it is held, what becomes of a second column, and properties that want its view.

extension UIViewController {
    /// A property that is there once the view is: whoever asks for it has the view loaded.
    @propertyWrapper public struct ViewLoading<Value> {
        private var value: Value?
        public init() {}
        public init(wrappedValue: Value) { value = wrappedValue }
        @available(*, unavailable, message: "only a class of view controllers has such a property") public var wrappedValue: Value { get { value! } set { value = newValue } }
        public static subscript<Own: UIViewController>(_enclosingInstance c: Own, wrapped w: ReferenceWritableKeyPath<Own, Value>, storage s: ReferenceWritableKeyPath<Own, Self>) -> Value {
            get {
                if c[keyPath: s].value == nil { MainActor.assumeIsolated { c.loadViewIfNeeded() } }
                guard let v = c[keyPath: s].value else { fatalError("A property of \(Own.self) that is there once its view is was asked for, and the view was loaded without it") }
                return v
            }
            set { c[keyPath: s].value = newValue }
        }
    }
    /// Somebody else has to say what its view keeps free at the edges.
    @objc open func viewLayoutMarginsDidChange() {}
    @objc open var childForInterfaceOrientationLock: UIViewController? { nil }
    /// Whether what a screen over it leaves comes to it. An app may say of all of them that it doesn't.
    @objc open var performsActionsWhilePresentingModally: Bool { Self.takesMore }
    private static let takesMore = Bundle.main.object(forInfoDictionaryKey: "UIViewControllerPerformsActionsWhilePresentingModally") as? Bool ?? true
    /// The second column goes where there is only room for one: a stack has it on top, and nobody else does anything.
    @objc open func collapseSecondaryViewController(_ second: UIViewController, for split: UISplitViewController) { if let n = self as? UINavigationController { split.goes(second, onto: n) } }
    @objc open func separateSecondaryViewController(for split: UISplitViewController) -> UIViewController? { nil }
    public class var hierarchyInconsistencyException: NSExceptionName { NSExceptionName("UIViewControllerHierarchyInconsistency") }
    var staysTurned: Bool { var c = self; while let k = c.childForInterfaceOrientationLock { c = k }; return c.prefersInterfaceOrientationLocked }
}
extension UIViewController.Transition {
    /// Out of a button of a bar, as it is then
    public class func zoom(options: ZoomOptions? = nil, sourceBarButtonItemProvider f: @escaping (ZoomSourceViewProviderContext) -> UIBarButtonItem?) -> UIViewController.Transition { Self.zoom(options: options, sourceViewProvider: { f($0)?.stand }) }
}
extension UIViewController.Transition.ZoomOptions {
    public typealias AlignmentRectContext = UIViewController.Transition.ZoomAlignmentRectContext
    public typealias InteractionContext = UIViewController.Transition.ZoomInteractionContext
}
extension UIBarButtonItem {
    /// The view that stands for it in a bar that is seen
    var stand: UIView? {
        func find(_ v: UIView) -> UIView? { if let b = v as? BarButton, b.item === self { return b }; for k in v.subviews { if let f = find(k) { return f } }; return nil }
        if let customView { return customView }
        for w in UIWindow.seen { if let v = find(w) { return v } }
        return nil
    }
}
extension UITabBarItem {
    var stand: UIView? {
        func find(_ v: UIView) -> UIView? { if v.standsFor === self { return v }; for k in v.subviews { if let f = find(k) { return f } }; return nil }
        for w in UIWindow.seen { if let v = find(w) { return v } }
        return nil
    }
}
