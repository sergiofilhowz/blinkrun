// Who watches where a view is: by its setters, by constraints, by what is around it; and who watches itself until it ends. On the phone the view isn't gone yet where it was let go, as it is here: that isn't asked.
// Still wrong here: after `fit` the phone says `frame (5.0, 0.0, 70.0, 40.0)`, where ours says the bounds.
import UIKit
final class Heard { nonisolated(unsafe) static var all: [String] = []; static func take() -> [String] { defer { all = [] }; return all } }
class WatchedView: UIView {
    static let keys = ["frame", "bounds", "center", "transform", "alpha", "hidden", "backgroundColor"]
    override init(frame: CGRect) { super.init(frame: frame); for k in Self.keys { addObserver(self, forKeyPath: k, options: .new, context: nil) } }
    required init?(coder: NSCoder) { nil }
    deinit { for k in Self.keys { removeObserver(self, forKeyPath: k) }; Heard.all.append("gone") }
    override func observeValue(forKeyPath key: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        Heard.all.append("\(key!)" + (key == "frame" || key == "bounds" ? " \((change![.newKey] as! NSValue).cgRectValue)" : ""))
    }
}
@MainActor func keysOfViews() {
    var v: WatchedView? = WatchedView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
    print(Heard.take())
    v!.frame.size.width = 20; print("frame", Heard.take())
    v!.frame = v!.frame; print("the same frame", Heard.take())
    v!.bounds.size.height = 30; print("bounds", Heard.take())
    v!.center = CGPoint(x: 50, y: 50); print("center", Heard.take())
    v!.transform = CGAffineTransform(scaleX: 2, y: 2); print("transform", Heard.take())
    v!.transform = .identity; v!.alpha = 0.5; v!.isHidden = true; v!.isHidden = true; v!.backgroundColor = .red; print("looks", Heard.take())
    v!.layer.frame = CGRect(x: 1, y: 2, width: 3, height: 4); print("layer", Heard.take())
    let around = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
    v!.frame = CGRect(x: 0, y: 0, width: 50, height: 50); v!.autoresizingMask = [.flexibleWidth, .flexibleHeight]; around.addSubview(v!); _ = Heard.take()
    around.frame.size.width = 200; around.layoutIfNeeded(); print("around", Heard.take())
    v!.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([v!.leadingAnchor.constraint(equalTo: around.leadingAnchor, constant: 5), v!.topAnchor.constraint(equalTo: around.topAnchor), v!.widthAnchor.constraint(equalToConstant: 70), v!.heightAnchor.constraint(equalToConstant: 40)])
    around.layoutIfNeeded(); print("constraints", Heard.take())
    v!.sizeToFit(); print("fit", Heard.take())
    v!.removeFromSuperview(); v = nil
}
await keysOfViews()
