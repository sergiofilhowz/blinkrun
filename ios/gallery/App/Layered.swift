import SwiftUI
import UIKit

// Pictures, layers of Core Animation and drawings of Core Graphics.

enum Sample {
    /// A picture of our own making: a quarter of each colour, and a cross.
    @MainActor static func picture(_ size: CGSize = CGSize(width: 60, height: 40), scale: CGFloat = 1) -> UIImage {
        let f = UIGraphicsImageRendererFormat()
        f.scale = scale
        return UIGraphicsImageRenderer(size: size, format: f).image { c in
            let w = size.width / 2, h = size.height / 2
            for (i, colour) in [UIColor(red: 0.9, green: 0.2, blue: 0.2, alpha: 1), UIColor(red: 0.2, green: 0.7, blue: 0.3, alpha: 1), UIColor(red: 0.2, green: 0.3, blue: 0.9, alpha: 1), UIColor(red: 0.95, green: 0.8, blue: 0.2, alpha: 1)].enumerated() {
                colour.setFill()
                c.fill(CGRect(x: CGFloat(i % 2) * w, y: CGFloat(i / 2) * h, width: w, height: h))
            }
            UIColor.black.setStroke()
            c.cgContext.setLineWidth(2)
            c.cgContext.move(to: .zero); c.cgContext.addLine(to: CGPoint(x: size.width, y: size.height))
            c.cgContext.move(to: CGPoint(x: size.width, y: 0)); c.cgContext.addLine(to: CGPoint(x: 0, y: size.height))
            c.cgContext.strokePath()
        }
    }
    /// Only a shape: a ring.
    @MainActor static func ring() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { c in
            UIColor.black.setStroke()
            let p = UIBezierPath(ovalIn: CGRect(x: 5, y: 5, width: 30, height: 30))
            p.lineWidth = 6
            p.stroke()
        }
    }
}

struct PicturesScreen: View {
    var body: some View {
        let p = Image(uiImage: Sample.picture()), sharp = Image(uiImage: Sample.picture(scale: 3)), ring = Image(uiImage: Sample.ring())
        VStack(spacing: 12) {
            HStack(spacing: 12) { p; sharp; p.resizable().frame(width: 100, height: 40); p.resizable().interpolation(.none).frame(width: 100, height: 60) }
            HStack(spacing: 12) {
                p.resizable().aspectRatio(contentMode: .fit).frame(width: 80, height: 80).background(.gray.opacity(0.3))
                p.resizable().aspectRatio(contentMode: .fill).frame(width: 80, height: 80).clipped()
                p.resizable().scaledToFill().frame(width: 80, height: 80).clipShape(Circle())
                p.resizable(resizingMode: .tile).frame(width: 80, height: 80)
            }
            HStack(spacing: 12) { ring; ring.renderingMode(.template).foregroundStyle(.red); ring.renderingMode(.template).foregroundStyle(.linearGradient(colors: [.blue, .green], startPoint: .top, endPoint: .bottom)); ring.resizable().frame(width: 60, height: 60) }
            HStack(spacing: 12) { p.resizable(capInsets: EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10)).frame(width: 140, height: 70); p.resizable().frame(width: 140, height: 70).opacity(0.5) }
            Hosted { PictureViews() }.frame(height: 260)
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
final class PictureViews: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        for (i, mode) in [UIView.ContentMode.scaleToFill, .scaleAspectFit, .scaleAspectFill, .center, .topLeft, .bottomRight, .left, .top].enumerated() {
            let v = UIImageView(image: Sample.picture())
            (v.contentMode, v.clipsToBounds, v.backgroundColor) = (mode, true, .systemGray5)
            v.frame = CGRect(x: CGFloat(i % 4) * 90, y: CGFloat(i / 4) * 90, width: 80, height: 80)
            addSubview(v)
        }
        let turned = UIImageView(image: UIImage(cgImage: Sample.picture(scale: 2).cgImage!, scale: 2, orientation: .right)), tint = UIImageView(image: Sample.ring().withRenderingMode(.alwaysTemplate))
        turned.frame = CGRect(x: 0, y: 185, width: 40, height: 60)
        tint.frame = CGRect(x: 90, y: 185, width: 40, height: 40)
        tint.tintColor = .systemPurple
        addSubview(turned); addSubview(tint)
    }
    required init?(coder: NSCoder) { fatalError() }
}

final class LayersView: UIView {
    private func box(_ i: Int, _ look: (CALayer) -> Void) {
        let l = CALayer()
        l.frame = CGRect(x: 20 + CGFloat(i % 4) * 92, y: 20 + CGFloat(i / 4) * 92, width: 72, height: 72)
        l.backgroundColor = UIColor.systemTeal.cgColor
        look(l)
        layer.addSublayer(l)
    }
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        box(0) { $0.cornerRadius = 18 }
        box(1) { $0.cornerRadius = 18; $0.cornerCurve = .continuous }
        box(2) { $0.cornerRadius = 18; $0.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMaxYCorner] }
        box(3) { $0.borderWidth = 5; $0.borderColor = UIColor.systemRed.cgColor; $0.cornerRadius = 12 }
        box(4) { $0.shadowOpacity = 0.5; $0.shadowRadius = 6; $0.shadowOffset = CGSize(width: 0, height: 4) }
        box(5) { $0.shadowOpacity = 1; $0.shadowRadius = 3; $0.shadowColor = UIColor.systemBlue.cgColor; $0.shadowPath = CGPath(ellipseIn: CGRect(x: -4, y: -4, width: 80, height: 80), transform: nil) }
        box(6) { l in l.backgroundColor = nil; l.shadowOpacity = 0.6; l.shadowRadius = 4; let inner = CALayer(); inner.frame = CGRect(x: 10, y: 10, width: 40, height: 40); inner.cornerRadius = 20; inner.backgroundColor = UIColor.systemOrange.cgColor; l.addSublayer(inner) }
        box(7) { $0.opacity = 0.4 }
        box(8) { l in l.masksToBounds = true; l.cornerRadius = 20; let inner = CALayer(); inner.frame = CGRect(x: 20, y: 20, width: 72, height: 72); inner.backgroundColor = UIColor.systemPink.cgColor; l.addSublayer(inner) }
        box(9) { l in let m = CALayer(); m.frame = CGRect(x: 12, y: 0, width: 48, height: 72); m.cornerRadius = 24; m.backgroundColor = UIColor.black.cgColor; l.mask = m }
        box(10) { $0.transform = CATransform3DMakeRotation(0.4, 0, 0, 1) }
        box(11) { var t = CATransform3DIdentity; t.m34 = -1 / 200; $0.transform = CATransform3DRotate(t, 0.9, 0, 1, 0) }
        box(12) { l in l.backgroundColor = nil; let g = CAGradientLayer(); g.frame = l.bounds; g.colors = [UIColor.systemRed.cgColor, UIColor.systemYellow.cgColor, UIColor.systemBlue.cgColor]; g.locations = [0, 0.3, 1]; g.startPoint = .zero; g.endPoint = CGPoint(x: 1, y: 1); l.addSublayer(g) }
        box(13) { l in l.backgroundColor = nil; let g = CAGradientLayer(); g.frame = l.bounds; g.type = .radial; g.colors = [UIColor.white.cgColor, UIColor.systemPurple.cgColor]; g.startPoint = CGPoint(x: 0.5, y: 0.5); g.endPoint = CGPoint(x: 1, y: 1); g.cornerRadius = 12; l.addSublayer(g) }
        box(14) { l in l.backgroundColor = nil; let g = CAGradientLayer(); g.frame = l.bounds; g.type = .conic; g.colors = [UIColor.systemRed.cgColor, UIColor.systemGreen.cgColor, UIColor.systemRed.cgColor]; g.startPoint = CGPoint(x: 0.5, y: 0.5); g.endPoint = CGPoint(x: 0.5, y: 0); l.addSublayer(g) }
        box(15) { l in
            l.backgroundColor = nil
            let s = CAShapeLayer(), p = UIBezierPath()
            p.move(to: CGPoint(x: 6, y: 60)); p.addCurve(to: CGPoint(x: 66, y: 60), controlPoint1: CGPoint(x: 16, y: -30), controlPoint2: CGPoint(x: 56, y: -30))
            (s.path, s.fillColor, s.strokeColor, s.lineWidth, s.lineCap, s.lineDashPattern) = (p.cgPath, UIColor.systemYellow.cgColor, UIColor.black.cgColor, 4, .round, [1, 7])
            l.addSublayer(s)
        }
        box(16) { l in l.contents = Sample.picture().cgImage; l.contentsGravity = .resizeAspect }
        box(17) { l in l.contents = Sample.picture().cgImage; l.contentsGravity = .resizeAspectFill; l.masksToBounds = true; l.cornerRadius = 36 }
        box(18) { l in l.contents = Sample.picture().cgImage; l.contentsRect = CGRect(x: 0, y: 0, width: 0.5, height: 0.5); l.magnificationFilter = .nearest }
        box(19) { l in l.contents = Sample.picture().cgImage; l.contentsCenter = CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5) }
        box(20) { $0.borderWidth = 1; $0.borderColor = UIColor.black.cgColor; $0.backgroundColor = nil }
        box(21) { l in l.backgroundColor = nil; let s = CAShapeLayer(); s.path = UIBezierPath(roundedRect: l.bounds, cornerRadius: 16).cgPath; s.fillColor = UIColor.systemGreen.cgColor; l.addSublayer(s) }
        box(22) { l in l.backgroundColor = nil; let s = CAShapeLayer(); s.path = UIBezierPath(ovalIn: l.bounds.insetBy(dx: 6, dy: 6)).cgPath; s.fillColor = nil; s.strokeColor = UIColor.systemIndigo.cgColor; s.lineWidth = 8; s.strokeEnd = 0.7; l.addSublayer(s) }
        box(23) { l in l.zPosition = 1; l.frame.origin.x -= 40; l.backgroundColor = UIColor.systemGray.withAlphaComponent(0.5).cgColor }
    }
    required init?(coder: NSCoder) { fatalError() }
}

/// What an app draws by itself in `draw(_:)`.
final class ContextsView: UIView {
    override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .systemBackground; contentMode = .redraw }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ rect: CGRect) {
        guard let c = UIGraphicsGetCurrentContext() else { return }
        UIColor.systemRed.setFill(); c.fill(CGRect(x: 20, y: 20, width: 60, height: 60))
        UIColor.systemBlue.setStroke(); c.setLineWidth(6); c.stroke(CGRect(x: 110, y: 20, width: 60, height: 60))
        UIColor.systemGreen.setFill(); UIBezierPath(roundedRect: CGRect(x: 200, y: 20, width: 80, height: 60), cornerRadius: 16).fill()
        UIBezierPath(ovalIn: CGRect(x: 305, y: 20, width: 60, height: 60)).fill()
        c.saveGState()
        c.setShadow(offset: CGSize(width: 4, height: 6), blur: 8, color: UIColor.black.withAlphaComponent(0.6).cgColor)
        UIColor.systemOrange.setFill(); c.fillEllipse(in: CGRect(x: 20, y: 110, width: 70, height: 70))
        c.restoreGState()
        c.saveGState()
        c.addEllipse(in: CGRect(x: 115, y: 110, width: 70, height: 70)); c.clip()
        let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor.systemPink.cgColor, UIColor.systemYellow.cgColor] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(g, start: CGPoint(x: 115, y: 110), end: CGPoint(x: 185, y: 180), options: [])
        c.restoreGState()
        c.drawRadialGradient(g, startCenter: CGPoint(x: 240, y: 145), startRadius: 0, endCenter: CGPoint(x: 240, y: 145), endRadius: 35, options: [])
        c.saveGState()
        c.translateBy(x: 330, y: 145); c.rotate(by: 0.6); c.scaleBy(x: 1, y: 0.6)
        UIColor.systemPurple.setFill(); c.fill(CGRect(x: -30, y: -30, width: 60, height: 60))
        c.restoreGState()
        c.saveGState()
        c.setLineCap(.round); c.setLineJoin(.round); c.setLineWidth(8); c.setStrokeColor(UIColor.systemIndigo.cgColor)
        c.move(to: CGPoint(x: 30, y: 260)); c.addLine(to: CGPoint(x: 70, y: 210)); c.addLine(to: CGPoint(x: 110, y: 260)); c.strokePath()
        c.setLineDash(phase: 0, lengths: [12, 10]); c.setLineWidth(3); c.move(to: CGPoint(x: 130, y: 235)); c.addLine(to: CGPoint(x: 370, y: 235)); c.strokePath()
        c.restoreGState()
        c.setBlendMode(.multiply); UIColor.systemYellow.setFill(); c.fill(CGRect(x: 40, y: 40, width: 100, height: 25)); c.setBlendMode(.normal)
        Sample.picture().draw(in: CGRect(x: 20, y: 290, width: 90, height: 60)); Sample.picture().draw(at: CGPoint(x: 130, y: 300), blendMode: .normal, alpha: 0.5)
        ("Words by a string" as NSString).draw(at: CGPoint(x: 210, y: 295), withAttributes: [.font: UIFont.systemFont(ofSize: 17, weight: .medium), .foregroundColor: UIColor.label])
        let p = NSMutableParagraphStyle(); p.alignment = .center; p.lineSpacing = 3
        NSAttributedString(string: "Many words in a box, in the middle of it, over as many lines as they take", attributes: [.font: UIFont.systemFont(ofSize: 14), .paragraphStyle: p, .foregroundColor: UIColor.secondaryLabel, .underlineStyle: NSUnderlineStyle.single.rawValue]).draw(in: CGRect(x: 20, y: 370, width: 200, height: 80))
        c.beginTransparencyLayer(auxiliaryInfo: nil); c.setAlpha(0.5)
        UIColor.systemRed.setFill(); c.fill(CGRect(x: 250, y: 370, width: 60, height: 60)); UIColor.systemBlue.setFill(); c.fill(CGRect(x: 280, y: 390, width: 60, height: 60))
        c.endTransparencyLayer()
    }
}
