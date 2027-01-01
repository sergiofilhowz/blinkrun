import UIKit

/// Particles of which every one is where it has to be, since nothing of them is left to chance, at a moment that stands still.
final class EmittersView: UIView {
    let loose: Bool
    private func tile(_ n: Int, _ time: Double = 5.5, _ how: (CAEmitterLayer, CAEmitterCell) -> Void) {
        let r = CGRect(x: 16 + CGFloat(n % 4) * 93, y: 10 + CGFloat(n / 4) * 100, width: 88, height: 95), l = CAEmitterLayer(), c = CAEmitterCell()
        l.frame = r
        l.backgroundColor = UIColor(white: 0.9, alpha: 1).cgColor
        l.masksToBounds = true
        (l.speed, l.timeOffset) = (0, time)
        l.emitterPosition = CGPoint(x: 10, y: 48)
        (c.contents, c.contentsScale, c.birthRate, c.lifetime) = (Self.square, 3, 1, 20)
        how(l, c)
        l.emitterCells = [c]
        layer.addSublayer(l)
    }
    private static let square = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { c in UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 8, height: 8)); UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 4, height: 4)) }.cgImage!
    private static let dot = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { c in UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }.cgImage!
    init(loose: Bool) {
        self.loose = loose
        super.init(frame: .zero)
        backgroundColor = .white
        if loose { many() } else { sure() }
    }
    required init?(coder: NSCoder) { nil }
    private func sure() {
        tile(0) { _, c in c.velocity = 12 }
        tile(1) { l, c in l.emitterPosition.y = 80; (c.velocity, c.emissionLongitude, c.yAcceleration, c.xAcceleration) = (30, -.pi / 2, 8, 2) }
        tile(2) { _, c in (c.velocity, c.scaleSpeed, c.spin) = (12, 0.2, 0.5) }
        tile(3) { _, c in (c.velocity, c.scale, c.scaleSpeed) = (12, 1.5, -0.3) }
        tile(4) { _, c in (c.velocity, c.alphaSpeed) = (12, -0.25) }
        tile(5) { _, c in (c.velocity, c.color, c.redSpeed, c.blueSpeed) = (12, UIColor(red: 1, green: 0.5, blue: 0, alpha: 1).cgColor, -0.2, 0.2) }
        tile(6) { _, c in (c.velocity, c.lifetime) = (12, 3) }
        tile(7) { l, c in c.velocity = 12; (l.birthRate, l.velocity, l.scale, l.lifetime) = (2, 0.5, 0.5, 0.2) }
        tile(8) { _, c in (c.velocity, c.beginTime) = (12, 2) }
        tile(9) { _, c in (c.velocity, c.birthRate, c.duration) = (12, 2, 3) }
        tile(10) { l, c in (c.velocity, l.renderMode) = (4, .oldestFirst) }
        tile(11) { l, c in (c.velocity, l.renderMode) = (4, .oldestLast) }
        tile(12) { l, c in (c.velocity, l.renderMode, c.color) = (4, .additive, UIColor(red: 0.3, green: 0.2, blue: 0.1, alpha: 1).cgColor); l.backgroundColor = UIColor.black.cgColor }
        tile(13) { _, c in (c.velocity, c.emissionLatitude) = (12, .pi / 3) }
        tile(14) { _, c in (c.velocity, c.contentsRect) = (12, CGRect(x: 0, y: 0, width: 0.5, height: 1)) }
        tile(15) { _, c in
            let trail = CAEmitterCell()
            (trail.contents, trail.contentsScale, trail.birthRate, trail.lifetime, trail.velocity, trail.emissionLongitude, trail.scale) = (Self.square, 3, 2, 1.6, 12, .pi / 2, 0.5)
            (c.velocity, c.birthRate, c.lifetime, c.emitterCells) = (12, 0.5, 20, [trail])
        }
        tile(16) { l, c in c.velocity = 12; l.emitterPosition.x = 40; l.emitterSize = CGSize(width: 40, height: 40); (c.emissionLongitude, l.emitterZPosition) = (.pi / 4, 50) }
        tile(17, 0) { _, c in c.velocity = 12 }
        tile(18, 1) { _, c in c.velocity = 12 }
        tile(19, 1.01) { _, c in c.velocity = 12 }
    }
    private func many() {
        func at(_ n: Int, _ how: (CAEmitterLayer, CAEmitterCell) -> Void) {
            tile(n, 50) { l, c in
                l.emitterPosition = CGPoint(x: 44, y: 48)
                (c.contents, c.contentsScale, c.birthRate, c.lifetime, c.color) = (Self.dot, 3, 600, 1, UIColor.black.cgColor)
                how(l, c)
            }
        }
        let shapes: [CAEmitterLayerEmitterShape] = [.line, .rectangle, .circle, .sphere], modes: [CAEmitterLayerEmitterMode] = [.points, .outline, .surface, .volume]
        for (i, s) in shapes.enumerated() { for (j, m) in modes.enumerated() { at(i * 4 + j) { l, _ in (l.emitterShape, l.emitterMode, l.emitterSize) = (s, m, CGSize(width: 50, height: 30)) } } }
        at(16) { _, c in (c.velocity, c.emissionRange) = (30, .pi / 4) }
        at(17) { _, c in (c.velocity, c.velocityRange) = (30, 20) }
        at(18) { l, c in l.emitterShape = .circle; l.emitterMode = .outline; l.emitterSize = CGSize(width: 30, height: 30); (c.velocity, c.birthRate) = (14, 300) }
        at(19) { l, c in (c.scale, c.scaleRange, c.birthRate) = (4, 3, 30); l.emitterSize = CGSize(width: 60, height: 60); l.emitterShape = .rectangle; l.emitterMode = .surface }
    }
}
