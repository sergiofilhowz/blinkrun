@_spi(Modules) import QuartzCore
import UIKit

extension UIWindow {
    /// The whole screen of the phone, with what it keeps clear at its edges: 62 points above and 34 below on an iPhone 17.
    /// A window that is made of a frame alone has no scene. It never has the keys, and the view of its controller keeps 54 points
    /// clear at the top and none below, whatever its size.
    static func ofThePhone() -> UIWindow { UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene) }
    /// A part of it. Without a scene nothing of a window is drawn, and nothing in it moves.
    static func ofThePhone(_ r: CGRect) -> UIWindow { let w = ofThePhone(); w.frame = r; return w }
}
/// Who comes is told that it is there when it has been laid out, and after the main queue had its turn.
/// However long that layout takes, and however many more it asks for: what has been put into the queue at its end comes before what is
/// put there now. Where something moves there is always one more, and that isn't waited for.
@MainActor func arrives() async {
    try? await Task.sleep(for: .milliseconds(20))
    for _ in 0..<50 where !Frame.isIdle { try? await Task.sleep(for: .milliseconds(4)) }
    await withCheckedContinuation { c in DispatchQueue.main.async { c.resume() } }
}
/// Until it is so, however slow the machine is. Who waits in vain goes on after five seconds, and the test says what is missing.
@MainActor func until(_ isSo: () -> Bool) async {
    for _ in 0..<1000 where !isSo() { try? await Task.sleep(for: .milliseconds(5)) }
}
