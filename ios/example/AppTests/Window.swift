import UIKit

extension UIWindow {
    /// The whole screen of the phone, with what it keeps clear at its edges: 62 points above and 34 below on an iPhone 17.
    /// A window that is made of a frame alone has no scene. It never has the keys, and the view of its controller keeps 54 points
    /// clear at the top and none below, whatever its size.
    static func ofThePhone() -> UIWindow { UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene) }
}
/// Who comes is told that it is there when it has been laid out, and after the main queue had its turn.
/// However long that layout takes: what has been put into the queue at its end comes before what is put there now.
@MainActor func arrives() async {
    try? await Task.sleep(for: .milliseconds(20))
    await withCheckedContinuation { c in DispatchQueue.main.async { c.resume() } }
}
