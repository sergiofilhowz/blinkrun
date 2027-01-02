import CoreText
import SwiftUI
import UIKit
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
        XCTAssertEqual([up, a, whole].map { $0.contentsAreFlipped() }, [true, true, false])
    }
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
    /// What shows of a layer shows all that is in it, and a picture of that has what its animations say: a clock that stands shows one moment of them.
    func testAPictureOfWhatShows() throws {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 60, height: 20)), v = UIView(frame: w.bounds), one = CAShapeLayer(), hole = CALayer()
        one.path = CGPath(rect: CGRect(x: 0, y: 0, width: 20, height: 20), transform: nil)
        one.fillColor = UIColor.red.cgColor
        (hole.frame, hole.backgroundColor) = (CGRect(x: 0, y: 0, width: 20, height: 10), UIColor.black.cgColor)
        one.mask = hole
        v.layer.addSublayer(one)
        let move = CABasicAnimation(keyPath: "position.x"), blue = CAKeyframeAnimation(keyPath: "fillColor"), down = CABasicAnimation(keyPath: "position.y")
        (move.fromValue, move.toValue) = (0, 40)
        blue.values = [UIColor.red.cgColor, UIColor.blue.cgColor]
        blue.calculationMode = .discrete
        (down.fromValue, down.toValue) = (5, 15)
        for a in [move, blue, down] { (a.beginTime, a.duration, a.fillMode, a.isRemovedOnCompletion) = (.leastNonzeroMagnitude, 10, .both, false) }
        one.add(move, forKey: "move"); one.add(blue, forKey: "blue"); hole.add(down, forKey: "down")
        (v.layer.speed, v.layer.timeOffset) = (0, 5)
        w.isHidden = false
        w.addSubview(v)
        CATransaction.flush()
        let shown = try XCTUnwrap(v.layer.presentation()), its = try XCTUnwrap(shown.sublayers?.first as? CAShapeLayer)
        XCTAssertEqual(its.position.x, 20, accuracy: 0.01)
        XCTAssertEqual(its.fillColor, UIColor.blue.cgColor)
        XCTAssertEqual(its.mask?.position.y ?? 0, 10, accuracy: 0.01)
        XCTAssertEqual(its.superlayer, shown)
        XCTAssertEqual([one.position.x, one.superlayer === v.layer ? 1 : 0, hole.superlayer === one ? 1 : 0], [0, 1, 1])
        func colours(_ l: CALayer) -> [String] {
            let f = UIGraphicsImageRendererFormat()
            f.scale = 1
            let i = UIGraphicsImageRenderer(bounds: v.bounds, format: f).image { l.render(in: $0.cgContext) }.cgImage!
            var px = [UInt8](repeating: 0, count: 60 * 20 * 4)
            CGContext(data: &px, width: 60, height: 20, bitsPerComponent: 8, bytesPerRow: 240, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: 60, height: 20))
            return [(10, 2), (10, 7), (30, 2), (30, 7), (30, 12), (30, 17), (50, 7)].map { x, y in let p = (y * 60 + x) * 4; return px[p + 3] == 0 ? "-" : px[p] > 128 ? "red" : px[p + 2] > 128 ? "blue" : "?" }
        }
        XCTAssertEqual(colours(shown), ["-", "-", "-", "blue", "blue", "-", "-"])
        XCTAssertEqual(colours(v.layer), ["red", "red", "-", "-", "-", "-", "-"])
    }
    /// What an app's own class draws is asked for after the layout, also if nobody takes a picture.
    func testDrawsInItsTurn() {
        final class Own: CALayer {
            var did: [String] = [], isSet = false
            override func layoutSublayers() { super.layoutSublayers(); did.append("layout"); if !isSet { isSet = true; setNeedsDisplay() } }
            override func display() {
                did.append("display")
                let a = CABasicAnimation(keyPath: "position.x"), g = CAAnimationGroup()
                (a.fromValue, a.toValue, a.duration) = (0, 40, 10)
                (g.animations, g.duration, g.fillMode, g.isRemovedOnCompletion) = ([a], 10, .both, false)
                speed = 0
                let one = sublayers![0]
                g.beginTime = one.convertTime(CACurrentMediaTime(), from: nil) - .leastNonzeroMagnitude
                one.add(g, forKey: "x")
                timeOffset = 5
            }
        }
        final class Drawn: UIView { var sizes: [CGSize] = []; override func draw(_ r: CGRect) { sizes.append(r.size) } }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 60, height: 20)), own = Own(), one = CALayer(), v = Drawn(frame: CGRect(x: 0, y: 0, width: 30, height: 20))
        own.frame = w.bounds
        own.addSublayer(one)
        w.layer.addSublayer(own)
        w.isHidden = false
        v.isHidden = true
        w.addSubview(v)
        CATransaction.flush()
        XCTAssertEqual(own.did, ["layout", "display"])
        XCTAssertEqual(w.layer.presentation()?.sublayers?.first?.sublayers?.first?.position.x ?? 0, 20, accuracy: 0.01)
        XCTAssertEqual(v.sizes, [])
        v.isHidden = false
        CATransaction.flush()
        XCTAssertEqual(v.sizes, [CGSize(width: 30, height: 20)])
        v.setNeedsDisplay(); v.setNeedsDisplay()
        CATransaction.flush()
        CATransaction.flush()
        XCTAssertEqual(v.sizes.count, 2)
    }
}
