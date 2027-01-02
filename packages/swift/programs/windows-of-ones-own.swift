// A window that says itself what is to be kept clear, as the tools do that take pictures for another phone.
import UIKit

private final class Framed: UIWindow {
    var clear = UIEdgeInsets.zero
    override var safeAreaInsets: UIEdgeInsets { clear }
}
@MainActor func windowsOfOnesOwn() {
    for clear in [UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0), UIEdgeInsets(top: 44, left: 5, bottom: 34, right: 5)] {
        let w = Framed(frame: CGRect(x: 0, y: 0, width: 320, height: 568)), c = UIViewController(), inner = UIView(frame: CGRect(x: 0, y: 10, width: 100, height: 100)), bare = UIView(frame: w.bounds)
        w.clear = clear
        w.rootViewController = c
        c.view.addSubview(inner)
        w.addSubview(bare)
        w.isHidden = false
        w.layoutIfNeeded()
        print(w.safeAreaInsets, c.view.safeAreaInsets, inner.safeAreaInsets, bare.safeAreaInsets, c.view.safeAreaLayoutGuide.layoutFrame)
        w.isHidden = true
    }
}
await windowsOfOnesOwn()
