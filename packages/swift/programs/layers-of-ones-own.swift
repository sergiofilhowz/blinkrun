// Values that a layer keeps by their names, and those that an animation moves.
import UIKit

final class Dial: CALayer {
    @NSManaged var turn: CGFloat
    @NSManaged var label: String?
    @NSManaged var spot: CGPoint
    @objc dynamic var width: CGFloat = 2
    var copies = 0, drawn: [CGFloat] = [], shown: [CGFloat] = []
    override init() { super.init() }
    override init(layer: Any) {
        super.init(layer: layer)
        if let d = layer as? Dial { copies = d.copies + 1; width = d.width }
    }
    required init?(coder: NSCoder) { nil }
    override class func needsDisplay(forKey key: String) -> Bool { key == "turn" || key == "width" || super.needsDisplay(forKey: key) }
    override class func defaultValue(forKey key: String) -> Any? { key == "spot" ? CGPoint(x: 3, y: 4) : super.defaultValue(forKey: key) }
    override func action(forKey event: String) -> (any CAAction)? { event == "turn" || event == "width" ? nil : super.action(forKey: event) }
}

@MainActor func layersOfOnesOwn() {
    let d = Dial()
    print(d.turn, d.label as Any, d.spot, d.width)
    d.turn = 1.5
    d.label = "a"
    d.spot.x = 9
    print(d.turn, d.label as Any, d.spot, d.value(forKey: "turn") as Any, d.value(forKey: "label") as Any)
    d.setValue(7, forKey: "turn")
    d.setValue("of none", forKey: "somethingElse")
    print(d.turn, d.value(forKey: "somethingElse") as Any, d.value(forKey: "neverSaid") as Any, d.value(forKeyPath: "spot") as Any)
    let other = Dial(layer: d)
    print(other.turn, other.label as Any, other.spot, other.copies, other.width)
    d.displayIfNeeded()
    print(d.needsDisplay())
    d.turn = 8
    print(d.needsDisplay())
    d.displayIfNeeded()
    d.label = "b"
    print(d.needsDisplay())
    d.width = 4
    print(d.needsDisplay())
    let plain = CALayer()
    plain.setValue(3, forKey: "count")
    print(plain.value(forKey: "count") as Any, plain.value(forKey: "nothing") as Any, CALayer.defaultValue(forKey: "opacity") as Any, CALayer.defaultValue(forKey: "nothing") as Any, CALayer.needsDisplay(forKey: "opacity"))
}
MainActor.assumeIsolated { layersOfOnesOwn() }
