import UIKit

/// What UIKit knows a stack by. Apps look for it from a controller of their own, or say something of all of its kind in an extension of
/// `UINavigationController`, above all who decides whether a finger may draw a screen away. The screens and their bar are SwiftUI's own.
final class StackController: UINavigationController {
    /// `deep`: how many screens lie over the first one. `goes`: so many are to be left. `changed`: its bar comes or goes.
    private let finger: () -> PageFinger?, deep: () -> Int, goes: (Int) -> Void, changed: () -> Void
    private var screens: [UIViewController] = []
    init(finger: @escaping () -> PageFinger?, deep: @escaping () -> Int, goes: @escaping (Int) -> Void, changed: @escaping () -> Void) {
        (self.finger, self.deep, self.goes, self.changed) = (finger, deep, goes, changed)
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { nil }
    override func loadView() { view = UIView() }
    override var interactivePopGestureRecognizer: UIGestureRecognizer? { loadViewIfNeeded(); return finger()?.edge }
    override var interactiveContentPopGestureRecognizer: UIGestureRecognizer? { loadViewIfNeeded(); return finger()?.inside }
    override var viewControllers: [UIViewController] {
        get {
            let n = deep() + 1
            while screens.count < n { screens.append(UIViewController()) }
            screens.removeLast(screens.count - n)
            return screens
        }
        set { setViewControllers(newValue, animated: false) }
    }
    override var topViewController: UIViewController? { viewControllers.last }
    override var visibleViewController: UIViewController? { presentedViewController ?? topViewController }
    /// Fewer of them are fine; one that SwiftUI doesn't know has nowhere to go.
    override func setViewControllers(_ c: [UIViewController], animated: Bool) { if c == Array(viewControllers.prefix(c.count)), !c.isEmpty { goes(c.count - 1) } else { unready("a controller of UIKit's own on a NavigationStack") } }
    override func pushViewController(_ c: UIViewController, animated: Bool) { unready("a controller of UIKit's own on a NavigationStack") }
    private func leaves(_ n: Int) -> [UIViewController]? {
        let all = viewControllers
        guard n < all.count else { return nil }
        goes(n - 1)
        return Array(all[n...])
    }
    override func popViewController(animated: Bool) -> UIViewController? { deep() == 0 ? nil : leaves(deep())?.last }
    override func popToRootViewController(animated: Bool) -> [UIViewController]? { leaves(1) }
    override func popToViewController(_ c: UIViewController, animated: Bool) -> [UIViewController]? { viewControllers.firstIndex(of: c).flatMap { leaves($0 + 1) } }
    private var hides = false
    override var isNavigationBarHidden: Bool { get { hides } set { if newValue != hides { hides = newValue; changed() } } }
}
/// A node that UIKit has such a controller for.
@MainActor protocol Stacked: Node { var controller: UINavigationController? { get } }
