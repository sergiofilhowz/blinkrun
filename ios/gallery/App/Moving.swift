import SwiftUI
import UIKit

/// Animations of Core Animation that stand still in their middle: each has no speed and a time of its own, so that a picture of them is always the same one.
final class FrozenView: UIView {
    private func box(_ i: Int) -> CGRect { CGRect(x: 20 + CGFloat(i % 4) * 92, y: 20 + CGFloat(i / 4) * 92, width: 60, height: 60) }
    private func square(_ i: Int, _ c: UIColor = .systemBlue) -> CALayer {
        let ground = CALayer(), l = CALayer(), r = box(i)
        ground.frame = r; ground.backgroundColor = UIColor.systemGray5.cgColor
        l.frame = CGRect(x: 0, y: 0, width: 30, height: 30); l.backgroundColor = c.cgColor
        ground.addSublayer(l)
        layer.addSublayer(ground)
        return l
    }
    private func still(_ a: CAAnimation, _ at: Double = 0.35, _ d: Double = 1) -> CAAnimation { a.duration = d; a.speed = 0; a.timeOffset = at; return a }
    private func basic(_ key: String, _ from: Any?, _ to: Any?, _ f: CAMediaTimingFunctionName? = nil) -> CABasicAnimation {
        let a = CABasicAnimation(keyPath: key)
        (a.fromValue, a.toValue) = (from, to)
        if let f { a.timingFunction = CAMediaTimingFunction(name: f) }
        return a
    }
    private func keys(_ key: String, _ v: [Any], _ mode: CAAnimationCalculationMode = .linear) -> CAKeyframeAnimation { let a = CAKeyframeAnimation(keyPath: key); (a.values, a.calculationMode) = (v, mode); return a }

    override init(frame: CGRect) {
        super.init(frame: frame)
        var i = 0
        func next() -> Int { defer { i += 1 }; return i }
        square(next()).add(still(basic("position.x", 15, 45)), forKey: nil)
        square(next()).add(still(basic("position.x", 15, 45, .easeInEaseOut)), forKey: nil)
        square(next()).add(still(basic("position.x", 15, 45, .easeIn)), forKey: nil)
        square(next()).add(still(basic("position", CGPoint(x: 15, y: 15), CGPoint(x: 45, y: 45), .easeOut)), forKey: nil)
        square(next()).add(still(basic("opacity", 0, 1, .default)), forKey: nil)
        square(next()).add(still(basic("transform.rotation.z", 0, CGFloat.pi)), forKey: nil)
        square(next()).add(still(basic("transform.scale", 0.2, 2)), forKey: nil)
        square(next()).add(still(basic("transform", CATransform3DIdentity, CATransform3DRotate(CATransform3DMakeTranslation(30, 30, 0), 2, 0, 0, 1))), forKey: nil)
        square(next()).add(still(basic("backgroundColor", UIColor.red.cgColor, UIColor.green.cgColor)), forKey: nil)
        square(next()).add(still(basic("cornerRadius", 0, 15)), forKey: nil)
        square(next()).add(still(basic("bounds.size.width", 10, 60)), forKey: nil)
        square(next()).add(still(basic("bounds", CGRect(x: 0, y: 0, width: 10, height: 10), CGRect(x: 0, y: 0, width: 60, height: 60))), forKey: nil)

        let spring = CASpringAnimation(keyPath: "position.x")
        (spring.fromValue, spring.toValue, spring.damping, spring.stiffness) = (15, 45, 8, 100)
        square(next()).add(still(spring, 0.35, 2), forKey: nil)
        let slow = CASpringAnimation(keyPath: "position.x")
        (slow.fromValue, slow.toValue, slow.damping, slow.stiffness, slow.mass) = (15, 45, 60, 100, 2)
        square(next()).add(still(slow, 0.35, 2), forKey: nil)
        square(next()).add(still(keys("position.x", [15, 45, 30, 60])), forKey: nil)
        square(next()).add(still(keys("position.x", [15, 45, 30, 60], .discrete), 0.6), forKey: nil)
        square(next()).add(still(keys("position.x", [15, 45, 30, 60], .cubic), 0.5), forKey: nil)
        let timed = keys("position.x", [15, 45, 30])
        (timed.keyTimes, timed.timingFunctions) = ([0, 0.8, 1], [CAMediaTimingFunction(name: .easeIn), CAMediaTimingFunction(name: .easeOut)])
        square(next()).add(still(timed), forKey: nil)
        square(next()).add(still(keys("position.x", [15, 45, 30, 60], .paced), 0.35), forKey: nil)
        let way = CAKeyframeAnimation(keyPath: "position"), p = CGMutablePath()
        p.move(to: CGPoint(x: 10, y: 50)); p.addCurve(to: CGPoint(x: 50, y: 50), control1: CGPoint(x: 10, y: -10), control2: CGPoint(x: 50, y: -10))
        (way.path, way.rotationMode) = (p, .rotateAuto)
        square(next()).add(still(way, 0.3), forKey: nil)

        let by = CABasicAnimation(keyPath: "position.x")
        by.byValue = 30
        square(next()).add(still(by, 0.5), forKey: nil)
        let more = basic("position.y", 0, 30)
        more.isAdditive = true
        let l = square(next())
        l.add(still(more, 0.5), forKey: "a"); l.add(still(basic("opacity", 1, 0.2), 0.5), forKey: "b")
        let group = CAAnimationGroup(), turn = basic("transform.rotation.z", 0, CGFloat.pi / 2), go = basic("position.x", 15, 45)
        turn.beginTime = 0.2; turn.duration = 0.4; go.duration = 0.5; go.autoreverses = true
        group.animations = [turn, go]
        square(next()).add(still(group, 0.7), forKey: nil)
        let often = basic("position.x", 15, 45)
        (often.repeatCount, often.autoreverses) = (3, true)
        square(next()).add(still(often, 1.3), forKey: nil)

        let ring = CAShapeLayer(), way2 = UIBezierPath(ovalIn: CGRect(x: 5, y: 5, width: 50, height: 50)).cgPath
        ring.frame = box(next()); (ring.path, ring.fillColor, ring.strokeColor, ring.lineWidth) = (way2, nil, UIColor.systemRed.cgColor, 6)
        layer.addSublayer(ring)
        ring.add(still(basic("strokeEnd", 0, 1)), forKey: nil)
        let blob = CAShapeLayer()
        blob.frame = box(next()); blob.fillColor = UIColor.systemOrange.cgColor
        layer.addSublayer(blob)
        blob.add(still(basic("path", UIBezierPath(rect: CGRect(x: 0, y: 0, width: 20, height: 20)).cgPath, UIBezierPath(rect: CGRect(x: 10, y: 20, width: 50, height: 40)).cgPath)), forKey: nil)
        let blend = CAGradientLayer()
        blend.frame = box(next()); (blend.colors, blend.startPoint, blend.endPoint) = ([UIColor.red.cgColor, UIColor.blue.cgColor], CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0))
        layer.addSublayer(blend)
        blend.add(still(basic("colors", [UIColor.red.cgColor, UIColor.blue.cgColor], [UIColor.yellow.cgColor, UIColor.green.cgColor])), forKey: nil)
        let slide = CAGradientLayer()
        slide.frame = box(next()); (slide.colors, slide.locations) = ([UIColor.red.cgColor, UIColor.blue.cgColor, UIColor.white.cgColor], [0, 0.5, 1])
        layer.addSublayer(slide)
        slide.add(still(basic("locations", [0, 0.1, 0.2], [0.8, 0.9, 1])), forKey: nil)
        let dark = square(next(), .white)
        (dark.shadowRadius, dark.shadowOffset) = (4, .zero)
        dark.add(still(basic("shadowOpacity", 0, 1), 0.5), forKey: nil)
        let edge = square(next(), .white)
        edge.borderColor = UIColor.black.cgColor
        edge.add(still(basic("borderWidth", 0, 10), 0.5), forKey: nil)
        // Over before it is looked at, and one that stays as it ended, or as it will start.
        let held = basic("position.x", 15, 60)
        held.fillMode = .forwards
        square(next()).add(still(held, 1.5), forKey: nil)
        let soon = basic("position.x", 60, 15)
        (soon.fillMode, soon.beginTime) = (.backwards, CACurrentMediaTime() + 1000)
        soon.duration = 1
        square(next()).add(soon, forKey: nil)
    }
    required init?(coder: NSCoder) { fatalError() }
}

struct CalendarScreen: View {
    let both: Bool
    @State private var day: Date
    /// `from`: so many days from now, or a day that is always the same.
    init(both: Bool, from: Int? = nil) { self.both = both; _day = State(initialValue: from.map { Date().addingTimeInterval(Double($0) * 86_400) } ?? Date(timeIntervalSince1970: 1_800_000_000)) }
    var body: some View {
        VStack(spacing: 10) {
            DatePicker("Day", selection: $day, displayedComponents: both ? [.date, .hourAndMinute] : .date).datePickerStyle(.graphical)
            Text("Under it")
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .environment(\.timeZone, TimeZone(identifier: "UTC")!)
    }
}
