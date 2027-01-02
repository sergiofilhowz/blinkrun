import CoreText
import SwiftUI
import UIKit
@_spi(Modules) import QuartzCore
import XCTest

/// The kinds of layers that do more than to hold a picture, and lines and columns as CoreText breaks them.
@MainActor final class LayerTests: XCTestCase {
    /// A layer by itself over white, a point of it a px of the picture.
    private func picture(_ size: CGSize = CGSize(width: 100, height: 100), _ put: (CALayer) -> Void) -> Pixels {
        let all = CALayer(), f = UIGraphicsImageRendererFormat()
        all.frame = CGRect(origin: .zero, size: size)
        put(all)
        f.scale = 1
        return Pixels(UIGraphicsImageRenderer(size: size, format: f).image { c in UIColor.white.setFill(); c.fill(all.frame); all.render(in: c.cgContext) })
    }
    private func check(_ p: Pixels, _ x: CGFloat, _ y: CGFloat, _ c: [Int], _ what: String = "", line: UInt = #line) {
        let now = p.at(x, y).prefix(3).map(Int.init)
        XCTAssertTrue(zip(now, c).allSatisfy { abs($0 - $1) <= 2 }, "\(what) at \(x), \(y) is \(now) and not \(c)", line: line)
    }
    private func plane(_ c: UIColor, _ r: CGRect) -> CALayer { let l = CALayer(); (l.frame, l.backgroundColor) = (r, c.cgColor); return l }

    /// Where a view is doesn't depend on where it is scrolled to, not even by a rounding.
    func testWhereAScrolledOneIs() {
        let v = UIView(frame: CGRect(x: 0, y: 62, width: 402, height: 874))
        v.bounds.origin.y = -119.08457272925746
        XCTAssertEqual(v.frame, CGRect(x: 0, y: 62, width: 402, height: 874))
    }

    /// A context isn't the screen: it has no depth, and a shadow in it is a thing of its own.
    func testWhatAContextMakesOfLayers() {
        let box = CGRect(x: 20, y: 20, width: 40, height: 40)
        let turned = picture { let l = plane(.red, box); l.transform = CATransform3DMakeRotation(0.8, 0, 1, 0); $0.addSublayer(l) }
        check(turned, 40, 40, [255, 255, 255], "turned")
        let flat = picture { let l = plane(.red, box); l.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1); $0.addSublayer(l) }
        check(flat, 40, 40, [255, 0, 0], "turned in its plane")
        func shaded(_ make: (CALayer) -> Void) -> Pixels {
            picture { let l = plane(.red, box); (l.shadowOpacity, l.shadowRadius, l.shadowOffset) = (1, 0, CGSize(width: 10, height: 10)); make(l); $0.addSublayer(l) }
        }
        // What its bounds cut has a shadow, and they don't cut that.
        let cut = shaded { $0.masksToBounds = true; $0.backgroundColor = nil; $0.addSublayer(plane(.red, CGRect(x: 10, y: 10, width: 90, height: 10))) }
        check(cut, 50, 35, [255, 0, 0], "cut")
        check(cut, 65, 45, [0, 0, 0], "the shadow of what is cut")
        check(cut, 75, 35, [255, 255, 255], "beyond it")
        // Half a layer lies over half a shadow.
        let half = shaded { $0.opacity = 0.5 }
        check(half, 65, 65, [128, 128, 128], "the shadow of half a layer")
        check(half, 50, 50, [192, 64, 64], "half a layer over it")
        check(half, 25, 25, [255, 128, 128], "half a layer alone")
    }

    /// What is between two values where it isn't plain what there is.
    func testWhatIsHalfWay() throws {
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 100, height: 100)), l = CAShapeLayer()
        w.isHidden = false
        w.layer.addSublayer(l)
        func at(_ t: Double, _ a: CAPropertyAnimation) throws -> CAShapeLayer {
            (a.duration, a.beginTime, a.fillMode, l.speed, l.timeOffset) = (1, 1e-9, .both, 0, t)
            l.removeAllAnimations()
            l.add(a, forKey: "a")
            CATransaction.flush()
            return try XCTUnwrap(l.presentation())
        }
        // A line becomes a curve: it is one whose control points lie on its ends.
        let line = CGMutablePath(), curve = CGMutablePath()
        line.move(to: .zero); line.addLine(to: CGPoint(x: 60, y: 0))
        curve.move(to: .zero); curve.addCurve(to: CGPoint(x: 60, y: 0), control1: CGPoint(x: 0, y: 40), control2: CGPoint(x: 60, y: 40))
        let bends = CABasicAnimation(keyPath: "path")
        (bends.fromValue, bends.toValue) = (line, curve)
        let box = try XCTUnwrap(at(0.5, bends).path).boundingBoxOfPath
        XCTAssertEqual(box.height, 15, accuracy: 0.01)
        // What is turned over and turned goes the shorter way, and stays turned over.
        func over(_ r: CGFloat) -> CATransform3D { CATransform3DRotate(CATransform3DMakeRotation(r, 0, 0, 1), .pi, 0, 1, 0) }
        let turns = CABasicAnimation(keyPath: "transform")
        (turns.fromValue, turns.toValue) = (over(0.6), over(0))
        let t = try at(0.25, turns).transform, to = over(0.45)
        for (a, b) in [(t.m11, to.m11), (t.m12, to.m12), (t.m21, to.m21), (t.m22, to.m22), (t.m33, to.m33)] { XCTAssertEqual(a, b, accuracy: 1e-4) }
        // By jumps along a path it is only ever where a piece of it begins.
        let way = CGMutablePath(), jumps = CAKeyframeAnimation(keyPath: "position")
        way.move(to: CGPoint(x: 10, y: 10)); way.addLine(to: CGPoint(x: 50, y: 10)); way.addLine(to: CGPoint(x: 50, y: 90))
        (jumps.path, jumps.keyTimes, jumps.calculationMode) = (way, [0, 0.4, 0.8], .discrete)
        for (when, where_) in [(0.1, CGPoint(x: 10, y: 10)), (0.39, CGPoint(x: 10, y: 10)), (0.6, CGPoint(x: 50, y: 10)), (0.9, CGPoint(x: 50, y: 10))] { XCTAssertEqual(try at(when, jumps).position, where_, "at \(when)") }
    }

    func testAReplicatorShowsWhatItHasManyTimes() {
        let l = CAReplicatorLayer()
        l.frame = CGRect(x: 0, y: 0, width: 100, height: 20)
        l.addSublayer(plane(.white, CGRect(x: 5, y: 5, width: 10, height: 10)))
        (l.instanceCount, l.instanceTransform, l.instanceColor) = (3, CATransform3DMakeTranslation(30, 0, 0), UIColor.red.cgColor)
        (l.instanceRedOffset, l.instanceBlueOffset) = (-0.5, 0.5)
        let p = picture { $0.addSublayer(l) }
        check(p, 10, 10, [255, 0, 0])
        check(p, 40, 10, [128, 0, 128])
        check(p, 70, 10, [0, 0, 255])
        check(p, 25, 10, [255, 255, 255])
        check(p, 95, 10, [255, 255, 255])
        // Turned around the middle of the layer.
        let ring = CAReplicatorLayer()
        ring.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        ring.addSublayer(plane(.blue, CGRect(x: 45, y: 0, width: 10, height: 10)))
        (ring.instanceCount, ring.instanceTransform, ring.instanceAlphaOffset) = (4, CATransform3DMakeRotation(.pi / 2, 0, 0, 1), -0.25)
        let q = picture { $0.addSublayer(ring) }
        check(q, 50, 5, [0, 0, 255])
        check(q, 95, 50, [64, 64, 255])
        check(q, 50, 95, [128, 128, 255])
        check(q, 5, 50, [191, 191, 255])
    }
    /// In a layer whose y goes up what it holds lies as from its lower edge, and a picture stands upright for all that.
    func testALayerWhoseYGoesUp() {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { c in UIColor.green.setFill(); c.fill(CGRect(x: 0, y: 0, width: 20, height: 20)); UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 20, height: 5)) }
        let up = CALayer(), a = plane(.blue, CGRect(x: 10, y: 10, width: 20, height: 30)), b = plane(.red, CGRect(x: 0, y: 0, width: 20, height: 10)), c = CALayer()
        let whole = CALayer()
        let p = picture { all in
            whole.frame = all.bounds
            (up.frame, up.isGeometryFlipped) = (all.bounds, true)
            a.addSublayer(b)
            (c.frame, c.contents) = (CGRect(x: 50, y: 10, width: 20, height: 20), image.cgImage)
            up.addSublayer(a); up.addSublayer(c)
            whole.addSublayer(up)
            all.addSublayer(whole)
        }
        let h = up.bounds.height
        check(p, 15, h - 35, [0, 0, 255], "ten from the lower edge")
        check(p, 15, h - 15, [255, 0, 0], "what is in it, too")
        check(p, 15, h - 5, [255, 255, 255], "under it")
        check(p, 60, h - 28, [255, 0, 0], "the picture's upper edge")
        check(p, 60, h - 12, [0, 255, 0], "its lower one")
        XCTAssertEqual(b.convert(b.bounds, to: up), CGRect(x: 10, y: 10, width: 20, height: 10))
        XCTAssertEqual(a.convert(a.bounds, to: whole), CGRect(x: 10, y: h - 40, width: 20, height: 30))
        XCTAssertTrue(whole.hitTest(CGPoint(x: 15, y: h - 15)) === b)
        XCTAssertEqual([up, a, whole].map { $0.contentsAreFlipped() }, [false, false, true])
    }
    /// What a layer whose y goes up draws and has around it is turned over with it. A picture is not, but a part of it counts from below.
    func testWhatIsTurnedOverWithALayer() {
        let two = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20), format: Self.plain).image { c in UIColor.green.setFill(); c.fill(CGRect(x: 0, y: 0, width: 20, height: 20)); UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 20, height: 10)) }.cgImage!
        final class Bar: CALayer { override func draw(in c: CGContext) { c.setFillColor(UIColor.blue.cgColor); c.fill(CGRect(x: 0, y: 0, width: 20, height: 5)) } }
        for over in [false, true] {
            let line = CAShapeLayer(), bar = Bar(), part = CALayer(), p = picture { all in
                line.frame = CGRect(x: 0, y: 0, width: 20, height: 20)
                line.path = CGPath(rect: CGRect(x: 0, y: 0, width: 20, height: 5), transform: nil)
                bar.frame = CGRect(x: 30, y: 0, width: 20, height: 20)
                bar.setNeedsDisplay()
                part.frame = CGRect(x: 60, y: 0, width: 20, height: 20)
                (part.contents, part.contentsRect) = (two, CGRect(x: 0, y: 0, width: 1, height: 0.5))
                for l in [line, bar, part] { l.isGeometryFlipped = over; all.addSublayer(l) }
            }
            check(p, 10, over ? 17 : 2, [0, 0, 0], "a line, \(over)")
            check(p, 10, over ? 2 : 17, [255, 255, 255], "beside the line, \(over)")
            check(p, 40, over ? 17 : 2, [0, 0, 255], "a drawing, \(over)")
            check(p, 70, 5, over ? [0, 255, 0] : [255, 0, 0], "a part of a picture, \(over)")
            XCTAssertEqual(bar.contentsAreFlipped(), !over)
        }
    }
    /// A layer's gravity is meant as if y went up: what goes to the top lies below. A view says it as one sees it.
    func testWhereAPictureGoes() {
        let dot = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10), format: Self.plain).image { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 10, height: 10)) }.cgImage!
        for (g, x, y) in [(CALayerContentsGravity.top, 50.0, 95.0), (.bottom, 50, 5), (.topLeft, 5, 95), (.bottomRight, 95, 5), (.left, 5, 50), (.center, 50, 50)] as [(CALayerContentsGravity, CGFloat, CGFloat)] {
            let p = picture { all in (all.contents, all.contentsGravity) = (dot, g) }
            check(p, x, y, [255, 0, 0], g.rawValue)
        }
        let v = UIImageView(image: UIImage(cgImage: dot))
        (v.frame, v.contentMode) = (CGRect(x: 0, y: 0, width: 100, height: 100), .topLeft)
        check(picture { $0.addSublayer(v.layer) }, 5, 5, [255, 0, 0], "a view's top left")
    }
    /// What a layer shows while something moves it: also what lies in it, its mask and who holds it. A picture of that has all of it where it is then.
    func testAPresentationHasAllThatIsInIt() throws {
        let all = CALayer(), box = plane(.red, CGRect(x: 0, y: 0, width: 20, height: 20)), inner = plane(.blue, CGRect(x: 5, y: 5, width: 10, height: 10)), window = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 100, height: 100))
        func move(_ l: CALayer, _ key: String, _ from: Any, _ to: Any) {
            let a = CABasicAnimation(keyPath: key)
            (a.fromValue, a.toValue, a.duration, a.beginTime, a.fillMode, a.isRemovedOnCompletion) = (from, to, 1, 1e-9, .both, false)
            l.add(a, forKey: key)
        }
        all.frame = window.bounds
        (all.speed, all.timeOffset) = (0, 0.5)
        move(box, "position.x", 10, 90)
        move(inner, "transform", NSValue(caTransform3D: CATransform3DIdentity), NSValue(caTransform3D: CATransform3DMakeScale(3, 1, 1)))
        box.addSublayer(inner)
        all.addSublayer(box)
        window.layer.addSublayer(all)
        window.isHidden = false
        defer { window.isHidden = true }
        CATransaction.flush()
        let shown = try XCTUnwrap(all.presentation()), there = try XCTUnwrap(shown.sublayers?.first)
        XCTAssertEqual(there.position.x, 50, accuracy: 0.01)
        XCTAssertEqual(there.sublayers?.first?.transform.m11 ?? 0, 2, accuracy: 0.01)
        XCTAssertTrue(there.model() === box && there !== box && there.superlayer === shown)
        XCTAssertEqual(box.position.x, 10)
        func drawn(_ l: CALayer) -> Pixels { let f = Self.plain; return Pixels(UIGraphicsImageRenderer(size: all.bounds.size, format: f).image { c in UIColor.white.setFill(); c.fill(all.bounds); l.render(in: c.cgContext) }) }
        let now = drawn(shown), rest = drawn(all)
        check(now, 10, 10, [255, 255, 255], "where it was")
        check(now, 42, 10, [0, 0, 255], "what is in it, wider")
        check(now, 50, 2, [255, 0, 0], "where it is")
        check(rest, 2, 2, [255, 0, 0], "what its own values say")
    }
    /// In the turn in which a layer comes to a screen it is laid out, then drawn, and what it sets itself meanwhile is so at once. Later it moves there.
    func testALayerIsDrawnInItsTurn() {
        final class Own: CALayer {
            var times = 0
            let line = CAShapeLayer()
            override func display() { times += 1; if line.superlayer == nil { addSublayer(line) }; line.lineWidth = CGFloat(times) * 40 }
        }
        let window = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 50, height: 50)), one = Own(), out = Own(), held = CALayer()
        (one.frame, out.frame, held.isHidden) = (window.bounds, window.bounds, true)
        window.layer.addSublayer(one)
        window.layer.addSublayer(held)
        held.addSublayer(out)
        for l in [one, out] { l.setNeedsDisplay() }
        XCTAssertEqual(one.times, 0)
        window.isHidden = false
        defer { window.isHidden = true }
        CATransaction.flush()
        XCTAssertEqual(one.times, 1)
        XCTAssertNil(one.line.animationKeys())
        one.setNeedsDisplay()
        CATransaction.flush()
        CATransaction.flush()
        XCTAssertEqual(one.times, 2)
        XCTAssertEqual(one.line.animationKeys(), ["lineWidth"])
    }
    /// What steps from value to value, at the ends of its times.
    func testKeysAtTheirEnds() throws {
        let window = UIWindow.ofThePhone()
        window.isHidden = false
        defer { window.isHidden = true }
        func shown(at t: Double, _ a: CAAnimation) throws -> CALayer {
            let l = CALayer(), all = CAAnimationGroup()
            (l.speed, l.timeOffset, l.opacity) = (0, t, 0.5)
            (all.animations, all.duration, all.beginTime, all.fillMode) = ([a], 4, 1e-9, .both)
            window.layer.addSublayer(l)
            l.add(all, forKey: nil)
            return l.asShown()
        }
        func steps(_ v: [Float], _ times: [NSNumber], from: Double = 0, _ long: Double) -> CAKeyframeAnimation {
            let a = CAKeyframeAnimation(keyPath: "opacity")
            (a.values, a.keyTimes, a.calculationMode, a.beginTime, a.duration) = (v, times, .discrete, from, long)
            return a
        }
        // A single value is as good as none.
        XCTAssertEqual(try shown(at: 1, steps([0], [0, 1], 4)).opacity, 0.5)
        XCTAssertEqual(try shown(at: 1, steps([0, 1], [0, 0.5, 1], 4)).opacity, 0)
        // It is there from its beginning to its end, and neither before nor after.
        let late = steps([0, 1], [0, 0.5, 1], from: 1, 2)
        for (t, v) in [(0.5, 0.5), (1.5, 0), (2.5, 1), (3.5, 0.5)] as [(Double, Float)] { XCTAssertEqual(try shown(at: t, late).opacity, v, "at \(t)") }
        // Along a path as far as there are times: not back along the line that closes it.
        let way = CAKeyframeAnimation(keyPath: "position"), p = CGMutablePath()
        p.move(to: .zero)
        p.addLine(to: CGPoint(x: 10, y: 0))
        p.addLine(to: CGPoint(x: 10, y: 20))
        p.closeSubpath()
        (way.path, way.keyTimes, way.duration) = (p, [0, 0.25, 0.5], 4)
        for (t, x, y) in [(0.5, 5, 0), (1.5, 10, 10), (3, 10, 20)] as [(Double, CGFloat, CGFloat)] {
            let at = try shown(at: t, way).position
            XCTAssertEqual(at.x, x, accuracy: 0.01)
            XCTAssertEqual(at.y, y, accuracy: 0.01)
        }
    }
    private static var plain: UIGraphicsImageRendererFormat { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }
    /// What is in a plain layer is flattened into it, and what is in this one keeps its distance.
    func testATransformLayerKeepsItsDepth() {
        for holds in [true, false] {
            let kind = holds ? CATransformLayer() : CALayer()
            let p = picture { all in
                kind.frame = all.bounds
                let near = plane(.red, CGRect(x: 40, y: 40, width: 20, height: 20))
                near.transform = CATransform3DMakeTranslation(0, 0, 30)
                kind.addSublayer(near)
                kind.transform = CATransform3DMakeRotation(.pi / 2, 0, 1, 0)
                // Seen from the side after a quarter of a turn, and turned back by as much inside.
                let back = plane(.blue, CGRect(x: 40, y: 70, width: 20, height: 20))
                back.transform = CATransform3DMakeRotation(-.pi / 2, 0, 1, 0)
                kind.addSublayer(back)
                all.addSublayer(kind)
            }
            check(p, 50, 80, holds ? [0, 0, 255] : [255, 255, 255], "what is turned back")
        }
    }
    func testAScrollLayerShowsAPart() {
        let l = CAScrollLayer(), large = plane(.red, CGRect(x: 0, y: 0, width: 200, height: 200)), spot = plane(.blue, CGRect(x: 100, y: 120, width: 20, height: 20))
        l.frame = CGRect(x: 10, y: 10, width: 50, height: 50)
        large.addSublayer(spot)
        l.addSublayer(large)
        l.scroll(to: CGPoint(x: 90, y: 110))
        var p = picture { $0.addSublayer(l) }
        check(p, 30, 30, [0, 0, 255])
        check(p, 15, 15, [255, 0, 0])
        check(p, 70, 30, [255, 255, 255])
        spot.scrollRectToVisible(CGRect(x: 0, y: 0, width: 40, height: 20))
        XCTAssertEqual(l.bounds.origin, CGPoint(x: 90, y: 110))
        spot.scrollRectToVisible(CGRect(x: 0, y: 60, width: 20, height: 20))
        XCTAssertEqual(l.bounds.origin, CGPoint(x: 90, y: 150))
        l.scrollMode = .horizontally
        l.scroll(to: CGPoint(x: 0, y: 0))
        XCTAssertEqual(l.bounds.origin, CGPoint(x: 0, y: 150))
        p = picture { $0.addSublayer(l) }
        check(p, 30, 30, [255, 0, 0])
    }
    func testALayerOfWords() {
        func words(_ how: (CATextLayer) -> Void) -> CATextLayer { let l = CATextLayer(); (l.string, l.font, l.fontSize, l.foregroundColor) = ("one two three four", UIFont.systemFont(ofSize: 5), 20, UIColor.red.cgColor); how(l); return l }
        let line = words { _ in }.preferredFrameSize()
        XCTAssertGreaterThan(line.width, 150)
        // One that wraps says no more than its font's size, and the size of others is whole and a point wider than the words.
        XCTAssertEqual(words { $0.isWrapped = true; $0.bounds.size.width = 100 }.preferredFrameSize(), CGSize(width: 1, height: 20))
        XCTAssertEqual(words { $0.string = "" }.preferredFrameSize(), CGSize(width: 1, height: 0))
        XCTAssertEqual(words { ($0.font, $0.fontSize, $0.string) = (nil, 17, "two\nlines") }.preferredFrameSize(), CGSize(width: 36, height: 41))
        // Where there is ink, and of what colour.
        func ink(_ how: @escaping (CATextLayer) -> Void) -> (from: CGFloat, to: CGFloat, low: CGFloat) {
            let p = picture(CGSize(width: 300, height: 100)) { $0.addSublayer(words { $0.frame = CGRect(x: 0, y: 0, width: 300, height: 100); how($0) }) }
            var out = (from: CGFloat(300), to: CGFloat(0), low: CGFloat(0))
            for y in 0..<100 { for x in 0..<300 {
                let c = p.at(CGFloat(x), CGFloat(y))
                guard c[1] < 128 else { continue }
                XCTAssertGreaterThan(c[0], 250)
                out = (min(out.from, CGFloat(x)), max(out.to, CGFloat(x)), max(out.low, CGFloat(y)))
            } }
            return out
        }
        let left = ink { _ in }, right = ink { $0.alignmentMode = .right }, middle = ink { $0.alignmentMode = .center }, folded = ink { $0.isWrapped = true; $0.frame.size.width = 100 }, cut = ink { $0.truncationMode = .end; $0.frame.size.width = 100 }
        XCTAssertEqual(left.to - left.from, right.to - right.from, accuracy: 1)
        XCTAssertEqual(right.to, 299, accuracy: 2)
        XCTAssertEqual(middle.from + middle.to, 300, accuracy: 3)
        XCTAssertGreaterThan(folded.low, left.low + 15)
        XCTAssertLessThan(cut.to, 100)
        XCTAssertEqual(cut.low, left.low, accuracy: 5)
    }

    private func text(_ s: String, _ size: CGFloat = 17) -> NSAttributedString { NSAttributedString(string: s, attributes: [.font: UIFont.systemFont(ofSize: size)]) }
    func testColumnsOfLines() {
        let s = "The quick brown fox jumps over the lazy dog", setter = CTFramesetterCreateWithAttributedString(text(s))
        let f = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), CGPath(rect: CGRect(x: 10, y: 20, width: 110, height: 45), transform: nil), nil), lines = CTFrameGetLines(f) as! [CTLine]
        XCTAssertEqual(lines.count, 2)
        var at = [CGPoint](repeating: .zero, count: 2)
        CTFrameGetLineOrigins(f, CFRange(location: 0, length: 0), &at)
        XCTAssertEqual(at[0].x, 0)
        XCTAssertGreaterThan(at[0].y, at[1].y)
        XCTAssertLessThan(at[0].y, 45)
        // All of them follow one another, and no word is parted.
        var end = 0
        for l in lines { let r = CTLineGetStringRange(l); XCTAssertEqual(r.location, end); end += r.length; XCTAssertEqual((s as NSString).substring(with: NSRange(location: end - 1, length: 1)), " ") }
        XCTAssertEqual(CTFrameGetVisibleStringRange(f).length, end)
        XCTAssertLessThan(end, s.count)
        var fits = CFRange()
        let size = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(location: 0, length: 0), nil, CGSize(width: 110, height: CGFloat.greatestFiniteMagnitude), &fits)
        XCTAssertEqual(fits.length, s.count)
        XCTAssertLessThanOrEqual(size.width, 110)
        XCTAssertGreaterThan(size.height, 80)
    }
    func testLinesThatAreCutAndStretched() {
        let whole = CTLineCreateWithAttributedString(text("The quick brown fox jumps over the lazy dog")), dots = CTLineCreateWithAttributedString(text("\u{2026}"))
        func wide(_ l: CTLine) -> Double { CTLineGetTypographicBounds(l, nil, nil, nil) }
        for kind in [CTLineTruncationType.start, .middle, .end] {
            let l = CTLineCreateTruncatedLine(whole, 150, kind, dots)!
            XCTAssertLessThanOrEqual(wide(l), 150)
            XCTAssertGreaterThan(wide(l), 130)
        }
        XCTAssertEqual(wide(CTLineCreateTruncatedLine(whole, 10_000, .end, dots)!), wide(whole))
        XCTAssertNil(CTLineCreateTruncatedLine(whole, 3, .end, dots))
        XCTAssertEqual(wide(CTLineCreateJustifiedLine(whole, 1, 500)!), 500, accuracy: 0.01)
        let l = CTLineCreateWithAttributedString(text("caret")), all = wide(l)
        XCTAssertEqual(CTLineGetOffsetForStringIndex(l, 5, nil), all, accuracy: 0.01)
        XCTAssertEqual(CTLineGetStringIndexForPosition(l, CGPoint(x: all + 20, y: 0)), 5)
        XCTAssertEqual(CTLineGetPenOffsetForFlush(l, 0.5, all + 20), 10, accuracy: 0.01)
        XCTAssertEqual(CTLineGetTrailingWhitespaceWidth(whole), 0)
    }

    /// Particles at a moment that stands: each where its speed has taken it since it was born.
    func testParticles() {
        let dot = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { c in UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 4, height: 4)) }
        func shot(_ how: (CAEmitterLayer, CAEmitterCell) -> Void) -> Pixels {
            let l = CAEmitterLayer(), c = CAEmitterCell()
            (l.frame, l.speed, l.timeOffset, l.emitterPosition) = (CGRect(x: 0, y: 0, width: 100, height: 100), 0, 3.5, CGPoint(x: 10, y: 50))
            (c.contents, c.contentsScale, c.birthRate, c.lifetime, c.velocity, c.color) = (dot.cgImage, dot.scale, 1, 10, 20, UIColor.red.cgColor)
            how(l, c)
            l.emitterCells = [c]
            return picture { $0.addSublayer(l) }
        }
        var p = shot { _, _ in }
        // Born at 1, 2 and 3 s, twenty points a second.
        for x in [CGFloat(20), 40, 60] { check(p, x, 50, [255, 0, 0], "a particle") }
        check(p, 80, 50, [255, 255, 255])
        check(p, 30, 50, [255, 255, 255])
        p = shot { _, c in c.lifetime = 2 }
        check(p, 60, 50, [255, 255, 255], "one that is gone")
        p = shot { _, c in (c.velocity, c.yAcceleration) = (0, 16) }
        check(p, 10, 52, [255, 0, 0], "one that falls")
        check(p, 10, 68, [255, 0, 0], "one that falls")
        p = shot { _, c in (c.scaleSpeed, c.alphaSpeed) = (1, -0.4) }
        check(p, 15, 50, [255, 255, 255])
        check(p, 20, 50, [255, 51, 51], "one that fades")
        check(p, 35, 46, [255, 153, 153], "one that grows")
        // One that begins later gives off the first at once. With the end of one all are gone, unless it is to be filled.
        p = shot { _, c in c.beginTime = 0.5 }
        for x in [CGFloat(30), 50, 70] { check(p, x, 50, [255, 0, 0], "a later one") }
        check(p, 40, 50, [255, 255, 255])
        p = shot { _, c in c.duration = 2.5 }
        for x in [CGFloat(20), 40, 60] { check(p, x, 50, [255, 255, 255], "after the end") }
        p = shot { _, c in (c.duration, c.fillMode) = (2.5, .forwards) }
        for x in [CGFloat(40), 60] { check(p, x, 50, [255, 0, 0], "one that stays") }
        check(p, 20, 50, [255, 255, 255], "one that isn't born any more")
        // At the very end none is born, and none when it goes on once more.
        p = shot { _, c in (c.duration, c.repeatCount) = (2, 3) }
        check(p, 60, 50, [255, 0, 0], "the first")
        for x in [CGFloat(20), 40] { check(p, x, 50, [255, 255, 255], "one that comes too late") }
        // Twice as fast they come and go twice as often, and move as ever.
        p = shot { _, c in (c.speed, c.lifetime) = (2, 2) }
        check(p, 20, 50, [255, 0, 0], "one of many")
        check(p, 30, 50, [255, 255, 255], "one that lived half as long")
        // What another gives off begins where that is by then.
        p = shot { _, c in
            let k = CAEmitterCell()
            (k.contents, k.contentsScale, k.birthRate, k.lifetime, k.beginTime, k.duration, k.velocity, k.emissionLongitude) = (dot.cgImage, dot.scale, 10, 10, 0.5, 0.05, 20, .pi / 2)
            (c.birthRate, c.duration, c.fillMode, c.emitterCells) = (1, 1.5, .forwards, [k])
        }
        check(p, 20, 90, [255, 0, 0], "one of a particle")
        // Away from the sides of its shape, or along them.
        for (way, at) in [(CGFloat(0), CGPoint(x: 50, y: 20)), (.pi / 2, CGPoint(x: 80, y: 50))] {
            p = shot { l, c in
                (l.emitterPosition, l.emitterShape, l.emitterMode, l.emitterSize) = (CGPoint(x: 50, y: 50), .line, .surface, .zero)
                (l.timeOffset, c.velocity, c.emissionLongitude) = (1.5, 60, way)
            }
            check(p, at.x, at.y, [255, 0, 0], "one from a line")
        }
        // By the name of its cell.
        let l = CAEmitterLayer(), c = CAEmitterCell()
        c.name = "snow"
        l.emitterCells = [c]
        l.setValue(7, forKeyPath: "emitterCells.snow.birthRate")
        XCTAssertEqual(c.birthRate, 7)
        XCTAssertEqual(l.value(forKeyPath: "emitterCells.snow.birthRate") as? Float, 7)
    }
    /// A layer whose time is over isn't there any more, and one whose time is to come not yet.
    func testLayersHaveTheirTime() {
        func shot(_ how: (CALayer) -> Void) -> [Int] {
            picture { all in
                let l = CALayer()
                (l.frame, l.backgroundColor) = (all.bounds, UIColor.red.cgColor)
                how(l)
                all.addSublayer(l)
            }.at(50, 50).prefix(3).map(Int.init)
        }
        let now = CACurrentMediaTime(), red = [255, 0, 0], none = [255, 255, 255]
        XCTAssertEqual(CALayer().duration, .infinity)
        XCTAssertEqual(shot { $0.beginTime = now - 5 }, red)
        XCTAssertEqual(shot { ($0.beginTime, $0.duration) = (now - 5, 2) }, none)
        XCTAssertEqual(shot { ($0.beginTime, $0.duration, $0.fillMode) = (now - 5, 2, .forwards) }, red)
        XCTAssertEqual(shot { ($0.beginTime, $0.duration) = (now - 5, 20) }, red)
        XCTAssertEqual(shot { $0.beginTime = now + 50 }, none)
        XCTAssertEqual(shot { ($0.beginTime, $0.fillMode) = (now + 50, .backwards) }, red)
        XCTAssertEqual(shot { ($0.beginTime, $0.speed) = (now + 50, 0) }, none, "one that stands hasn't begun either")
        XCTAssertEqual(shot { ($0.duration, $0.speed, $0.timeOffset) = (5, 0, 7) }, red, "and has no end")
        XCTAssertEqual(shot { let m = CALayer(); (m.frame, m.backgroundColor, m.duration) = ($0.bounds, UIColor.black.cgColor, 0.01); $0.mask = m }, red, "a mask is always there")
    }
    /// What a layer makes of cells while time goes: where a clock is ahead or behind, and what is changed once it is seen.
    func testParticlesWhileTimeGoes() {
        defer { Frame.stands = nil }
        // One a second, which goes 10 pt in that time: how old those are that are seen after 4.5 s, in tenths.
        func ages(_ how: (CAEmitterLayer, CAEmitterCell) -> Void, then: ((CAEmitterLayer, CAEmitterCell) -> Void)? = nil) -> [Int] {
            Frame.stands = 1000
            let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 100, height: 10)), l = CAEmitterLayer(), c = CAEmitterCell()
            w.backgroundColor = .white
            (l.frame, l.beginTime, l.emitterPosition) = (w.bounds, 1000, CGPoint(x: 1, y: 5))
            (c.contents, c.contentsScale, c.birthRate, c.lifetime, c.velocity) = (UIGraphicsImageRenderer(size: CGSize(width: 2, height: 10)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 2, height: 10)) }.cgImage, UIScreen.main.scale, 1, 20, 10)
            how(l, c)
            l.emitterCells = [c]
            w.layer.addSublayer(l)
            w.isHidden = false
            func seen() -> [Int] {
                let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
                return (0..<99).filter { p.at(CGFloat($0), 5)[1] < 128 && ($0 == 0 || p.at(CGFloat($0) - 1, 5)[1] >= 128) }
            }
            Frame.stands = 1001.25
            _ = seen()
            then?(l, c)
            Frame.stands = 1004.5
            defer { w.isHidden = true }
            return seen()
        }
        XCTAssertEqual(ages({ _, _ in }), [5, 15, 25, 35])
        XCTAssertEqual(ages({ _, c in c.timeOffset = 0.3 }), [], "ahead, nobody is born yet")
        XCTAssertEqual(ages({ _, c in c.timeOffset = -1 }), [15, 25, 35], "behind, each comes later and is as old")
        XCTAssertEqual(ages({ _, c in (c.timeOffset, c.beginTime) = (1, 1) }), [35], "the one of the beginning")
        XCTAssertEqual(ages({ _, _ in }, then: { l, _ in l.emitterCells = nil }), [])
        XCTAssertEqual(ages({ _, _ in }, then: { l, c in l.emitterCells = [c.copy() as! CAEmitterCell] }), [5, 15, 25, 35], "a copy is the same cell")
        XCTAssertEqual(ages({ _, _ in }, then: { _, c in c.velocity = 20 }), [5, 15, 25, 35], "a cell that is seen isn't asked again")
        XCTAssertEqual(ages({ l, _ in l.birthRate = 0 }, then: { l, _ in l.birthRate = 1 }), [5, 15, 25, 35], "as if it always had")
    }
    /// The same seed gives the same picture, whenever it is asked for.
    func testChanceIsTheSameEachTime() {
        func cloud(_ seed: UInt32) -> [UInt8] {
            let p = picture { all in
                let l = CAEmitterLayer(), c = CAEmitterCell()
                (l.frame, l.speed, l.timeOffset, l.seed, l.emitterShape, l.emitterSize, l.emitterPosition) = (all.bounds, 0, 2, seed, .rectangle, CGSize(width: 80, height: 80), CGPoint(x: 50, y: 50))
                (c.contents, c.birthRate, c.lifetime, c.velocityRange, c.emissionRange, c.scaleRange) = (UIImage(systemName: "circle.fill")!.cgImage, 40, 1, 10, .pi, 0.1)
                l.emitterCells = [c]
                all.addSublayer(l)
            }
            return (0..<100).flatMap { y in (0..<100).flatMap { p.at(CGFloat($0), CGFloat(y)) } }
        }
        XCTAssertEqual(cloud(5), cloud(5))
        XCTAssertNotEqual(cloud(5), cloud(6))
    }

    private func canvas(_ body: @escaping (inout GraphicsContext, CGSize) -> Void) -> Pixels {
        let r = ImageRenderer(content: Canvas { body(&$0, $1) }.frame(width: 100, height: 100).background(.white))
        return Pixels(r.uiImage!)
    }
    func testACanvasMixesAndFilters() {
        let left = Path(CGRect(x: 0, y: 0, width: 50, height: 100))
        var p = canvas { c, _ in
            c.fill(Path(CGRect(x: 0, y: 0, width: 100, height: 100)), with: .color(red: 0.5, green: 0.5, blue: 0.5))
            c.blendMode = .multiply
            c.fill(left, with: .color(red: 1, green: 0.5, blue: 0))
        }
        check(p, 20, 50, [128, 64, 0])
        check(p, 80, 50, [128, 128, 128])
        // The last filter that was added is the first.
        p = canvas { c, _ in
            c.addFilter(.colorInvert())
            c.addFilter(.colorMultiply(.red))
            c.fill(left, with: .color(.white))
        }
        check(p, 20, 50, [0, 199, 195], "red, turned round")
        p = canvas { c, _ in
            c.addFilter(.alphaThreshold(min: 0.5, color: .blue))
            c.fill(left, with: .color(.red.opacity(0.4)))
            c.fill(Path(CGRect(x: 50, y: 0, width: 50, height: 100)), with: .color(.red.opacity(0.6)))
        }
        check(p, 20, 50, [255, 255, 255])
        XCTAssertGreaterThan(p.at(80, 50)[2], 200)
    }
    /// The first thing that is added is the last that happens to a mark: it is turned, and what comes out of that is blurred or moved.
    func testACanvasTurnsItsMarksAndTakesWhatIsBehindThem() {
        let p = canvas { c, _ in
            var t = ProjectionTransform(CGAffineTransform(translationX: 40, y: 0))
            t.m13 = 0.0025
            c.addFilter(.projectionTransform(t))
            c.fill(Path(CGRect(x: 0, y: 0, width: 40, height: 100)), with: .color(.red))
        }
        // 40 at the left, and 80 / 1.1 at the right.
        check(p, 38, 50, [255, 255, 255]); check(p, 42, 50, [255, 56, 60]); check(p, 71, 50, [255, 56, 60]); check(p, 75, 50, [255, 255, 255])
        let q = canvas { c, _ in
            c.fill(Path(CGRect(x: 0, y: 0, width: 50, height: 100)), with: .color(.red))
            c.addFilter(.colorInvert())
            c.fill(Path(CGRect(x: 20, y: 20, width: 20, height: 20)), with: .backdrop)
        }
        check(q, 30, 30, [0, 199, 195]); check(q, 30, 60, [255, 56, 60])
    }
    func testACanvasHasItsViewsAndClips() {
        let r = ImageRenderer(content: Canvas { c, _ in
            XCTAssertNil(c.resolveSymbol(id: "none"))
            let one = c.resolveSymbol(id: "one")!
            XCTAssertEqual(one.size, CGSize(width: 20, height: 10))
            c.draw(one, at: CGPoint(x: 50, y: 50))
            c.clipToLayer { $0.fill(Path(CGRect(x: 0, y: 0, width: 30, height: 30)), with: .color(.black)) }
            c.fill(Path(CGRect(x: 10, y: 10, width: 80, height: 80)), with: .color(red: 0, green: 0, blue: 1))
        } symbols: { Color(red: 1, green: 0, blue: 0).frame(width: 20, height: 10).tag("one") }.frame(width: 100, height: 100).background(.white))
        let p = Pixels(r.uiImage!)
        check(p, 42, 47, [255, 0, 0])
        check(p, 50, 58, [255, 255, 255])
        check(p, 20, 20, [0, 0, 255])
        check(p, 5, 5, [255, 255, 255])
        check(p, 70, 70, [255, 255, 255])
    }

    /// A number that is made a transform goes round as often as it says, which two transforms wouldn't.
    func testANumberIsMadeATransform() {
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 100, height: 100))
        w.isHidden = false
        func at(_ name: CAValueFunctionName, _ from: Any, _ to: Any) -> CATransform3D {
            let l = CALayer(), a = CABasicAnimation(keyPath: "transform")
            (a.valueFunction, a.fromValue, a.toValue, a.duration) = (CAValueFunction(name: name), from, to, 4)
            a.beginTime = 1e-9
            (l.speed, l.timeOffset) = (0, 1)
            l.add(a, forKey: nil)
            w.layer.addSublayer(l)
            CATransaction.flush()
            return l.presentation()?.transform ?? l.transform
        }
        let round = at(.rotateZ, 0, 3 * Double.pi)
        XCTAssertEqual(round.m11, cos(0.75 * .pi), accuracy: 1e-4)
        XCTAssertEqual(round.m12, sin(0.75 * .pi), accuracy: 1e-4)
        let big = at(.scale, [1, 1, 1], [5, 3, 1])
        XCTAssertEqual(big.m11, 2, accuracy: 1e-4)
        XCTAssertEqual(big.m22, 1.5, accuracy: 1e-4)
        XCTAssertEqual(at(.translateX, 0, 40).m41, 10, accuracy: 1e-4)
        XCTAssertNil(CAValueFunction(name: CAValueFunctionName(rawValue: "none")))
    }
    func testATransactionKnowsItsValuesByName() {
        CATransaction.begin()
        CATransaction.setValue(true, forKey: kCATransactionDisableActions)
        CATransaction.setValue(3, forKey: kCATransactionAnimationDuration)
        XCTAssertTrue(CATransaction.disableActions())
        XCTAssertEqual(CATransaction.animationDuration(), 3)
        CATransaction.setAnimationDuration(2)
        XCTAssertEqual(CATransaction.value(forKey: kCATransactionAnimationDuration) as? Double, 2)
        XCTAssertNil(CATransaction.completionBlock())
        CATransaction.commit()
    }
    func testLayersAndAnimationsComeBackFromAnArchive() throws {
        func back<T: NSObject & NSSecureCoding>(_ v: T) throws -> T { try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: NSKeyedArchiver.archivedData(withRootObject: v, requiringSecureCoding: false))) }
        let all = CALayer(), shape = CAShapeLayer()
        (all.frame, all.backgroundColor) = (CGRect(x: 1, y: 2, width: 30, height: 40), UIColor.blue.cgColor)
        (shape.path, shape.fillColor, shape.lineCap, shape.transform) = (CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 10, height: 20), transform: nil), nil, .round, CATransform3DMakeRotation(1, 0, 0, 1))
        all.addSublayer(shape)
        let new = try back(all), inside = try XCTUnwrap(new.sublayers?.first as? CAShapeLayer)
        XCTAssertEqual(new.frame, all.frame)
        XCTAssertEqual(new.backgroundColor, all.backgroundColor)
        XCTAssertEqual(inside.path?.boundingBoxOfPath, CGRect(x: 0, y: 0, width: 10, height: 20))
        XCTAssertNil(inside.fillColor)
        XCTAssertEqual(inside.lineCap, .round)
        XCTAssertEqual(inside.transform.m11, cos(1), accuracy: 1e-6)
        let group = CAAnimationGroup(), color = CABasicAnimation(keyPath: "backgroundColor"), way = CAKeyframeAnimation(keyPath: "position")
        (color.toValue, color.duration, color.timingFunction) = (UIColor.green.cgColor, 2, CAMediaTimingFunction(name: .easeIn))
        (way.values, way.calculationMode, way.fillMode) = ([CGPoint(x: 1, y: 2), CGPoint(x: 3, y: 4)], .paced, .both)
        group.animations = [color, way]
        let old = try XCTUnwrap(back(group).animations)
        XCTAssertEqual((old[0] as? CABasicAnimation)?.keyPath, "backgroundColor")
        XCTAssertEqual(old[0].duration, 2)
        XCTAssertEqual(old[0].timingFunction, CAMediaTimingFunction(name: .easeIn))
        XCTAssertEqual((old[1] as? CAKeyframeAnimation)?.values?.count, 2)
        XCTAssertEqual(old[1].fillMode, .both)
    }
    /// The delegate hears of it before its layer is drawn.
    func testALayerSaysThatItWillBeDrawn() {
        final class Who: NSObject, CALayerDelegate {
            var said: [String] = []
            func layerWillDraw(_ layer: CALayer) { said.append("will") }
            func draw(_ layer: CALayer, in ctx: CGContext) { said.append("draw") }
        }
        let who = Who(), l = CALayer()
        l.frame = CGRect(x: 0, y: 0, width: 10, height: 10)
        l.delegate = who
        l.setNeedsDisplay()
        l.displayIfNeeded()
        XCTAssertEqual(who.said, ["will", "draw"])
    }

    func testAGradientInAContextIsOfTheOldScreens() {
        let g = CAGradientLayer(), device = CGColorSpaceCreateDeviceRGB()
        g.frame = CGRect(x: 0, y: 0, width: 200, height: 4)
        (g.startPoint, g.endPoint) = (CGPoint(x: 0, y: 0.5), CGPoint(x: 1, y: 0.5))
        g.colors = [CGColor(colorSpace: device, components: [0.8, 0, 1, 1])!, CGColor(colorSpace: device, components: [0, 0.118, 1, 1])!]
        let f = Self.plain, p = Pixels(UIGraphicsImageRenderer(size: g.bounds.size, format: f).image { g.render(in: $0.cgContext) })
        // Their green is more than either end has: what those screens can't show is cut off.
        check(p, 100, 2, [101, 52, 255])
    }

    /// A layer that isn't see-through as one shows what lies under each thing in it, also through a layer in it that is opaque by itself.
    func testALayerWithoutAGroup() {
        func colour(_ group: Bool) -> [UInt8] {
            let l = CALayer(), a = CALayer(), b = CALayer()
            (l.frame, a.frame, b.frame) = (CGRect(x: 0, y: 0, width: 30, height: 10), CGRect(x: 10, y: 0, width: 20, height: 10), CGRect(x: 10, y: 0, width: 10, height: 10))
            (l.backgroundColor, a.backgroundColor, b.backgroundColor) = (UIColor.black.cgColor, UIColor.black.cgColor, UIColor.black.cgColor)
            l.addSublayer(a); a.addSublayer(b)
            (l.opacity, l.allowsGroupOpacity) = (0.5, group)
            let f = UIGraphicsImageRendererFormat(); (f.scale, f.opaque) = (1, true)
            let p = UIGraphicsImageRenderer(size: CGSize(width: 30, height: 10), format: f).image { c in UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 30, height: 10)); l.render(in: c.cgContext) }.cgImage!
            let d = p.dataProvider!.data! as Data
            return [5, 15, 25].map { d[d.startIndex + 5 * p.bytesPerRow + $0 * 4 + 1] }
        }
        for (a, b) in zip(colour(true), [127, 127, 127]) { XCTAssertEqual(Int(a), b, accuracy: 1) }
        // One, two and three of them over the white.
        for (a, b) in zip(colour(false), [127, 64, 32]) { XCTAssertEqual(Int(a), b, accuracy: 2) }
    }
    /// What moves a view from its place is in its frame, which it has again when it is set.
    func testAMovedViewKeepsItsFrame() {
        let v = UIView(frame: CGRect(x: 10, y: 20, width: 30, height: 40))
        v.transform = CGAffineTransform(translationX: 5, y: -6)
        XCTAssertEqual(v.frame, CGRect(x: 15, y: 14, width: 30, height: 40))
        v.frame.origin.y += 100
        XCTAssertEqual(v.frame, CGRect(x: 15, y: 114, width: 30, height: 40))
        XCTAssertEqual(v.center, CGPoint(x: 25, y: 140))
    }
}
