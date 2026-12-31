import SwiftUI
import UIKit
import XCTest
@testable import App

/// What is drawn is looked at here by its pixels: the colour at a point, and where there is ink at all.
@MainActor final class PixelTests: XCTestCase {
    /// Where a picture goes when somebody wants to look at it: `PICTURES=folder` keeps each one there.
    static func keep(_ i: UIImage, _ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["PICTURES"], let png = i.pngData() else { return }
        try? png.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
    }

    func testAViewIsAPicture() throws {
        let root = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 120))
        root.backgroundColor = .white
        let box = UIView(frame: CGRect(x: 20, y: 20, width: 60, height: 40))
        (box.backgroundColor, box.layer.cornerRadius) = (UIColor(red: 1, green: 0, blue: 0, alpha: 1), 12)
        let words = UILabel(frame: CGRect(x: 20, y: 70, width: 160, height: 30))
        words.text = "Bread & Milk"
        words.font = .systemFont(ofSize: 20, weight: .semibold)
        let sheer = UIView(frame: CGRect(x: 100, y: 20, width: 60, height: 40))
        (sheer.backgroundColor, sheer.alpha) = (.black, 0.5)
        for v in [box, words, sheer] { root.addSubview(v) }
        let picture = UIGraphicsImageRenderer(size: root.bounds.size, format: .init(for: UITraitCollection(displayScale: 2))).image { _ in
            root.drawHierarchy(in: root.bounds, afterScreenUpdates: true)
        }
        Self.keep(picture, "view")
        XCTAssertEqual(picture.cgImage?.width, 400)
        let seen = Pixels(picture)
        XCTAssertEqual(seen.at(5, 5), [255, 255, 255, 255])
        XCTAssertEqual(seen.at(50, 40), [255, 0, 0, 255])
        XCTAssertEqual(seen.at(20, 20), [255, 255, 255, 255], "the corner is round")
        XCTAssertEqual(Double(seen.at(130, 40)[0]), 127.5, accuracy: 2)
        XCTAssertGreaterThan(seen.ink(in: CGRect(x: 20, y: 70, width: 160, height: 30)), 200)
        XCTAssertEqual(seen.ink(in: CGRect(x: 20, y: 102, width: 160, height: 15)), 0)
    }

    func testAPictureIsReadAsItWasWritten() throws {
        let first = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 4), format: .init(for: UITraitCollection(displayScale: 1))).image { c in
            UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 1).setFill()
            c.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
        let again = try XCTUnwrap(UIImage(data: XCTUnwrap(first.pngData())))
        XCTAssertEqual(again.size, CGSize(width: 8, height: 4))
        XCTAssertEqual(Pixels(again).at(1, 1), [51, 102, 153, 255])
        XCTAssertEqual(Pixels(again).at(6, 1), [0, 0, 0, 0])
    }
}

/// The colours of a picture, by the points of who drew it.
struct Pixels {
    let bytes: [UInt8], width: Int, height: Int, scale: CGFloat
    @MainActor init(_ i: UIImage) {
        let g = i.cgImage!
        (width, height, scale) = (g.width, g.height, i.scale)
        var room = [UInt8](repeating: 0, count: width * height * 4)
        room.withUnsafeMutableBytes { p in
            let c = CGContext(data: p.baseAddress, width: g.width, height: g.height, bitsPerComponent: 8, bytesPerRow: g.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(g, in: CGRect(x: 0, y: 0, width: g.width, height: g.height))
        }
        bytes = room
    }
    func at(_ x: CGFloat, _ y: CGFloat) -> [UInt8] { let i = (Int(y * scale) * width + Int(x * scale)) * 4; return Array(bytes[i..<i + 4]) }
    /// How many pixels there aren't of the colour of its first one.
    func ink(in r: CGRect) -> Int {
        let ground = at(r.minX, r.minY)
        var n = 0
        for y in Int(r.minY * scale)..<Int(r.maxY * scale) { for x in Int(r.minX * scale)..<Int(r.maxX * scale) where Array(bytes[(y * width + x) * 4..<(y * width + x) * 4 + 4]) != ground { n += 1 } }
        return n
    }
}
