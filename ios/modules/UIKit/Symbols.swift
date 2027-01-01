import CoreGraphics
import Foundation

/// One of the system's symbols. Its drawing is Apple's and isn't here: what is drawn are pictures of our own, as large as Apple's, for
/// the names in `drawings`; every other name gets a plain frame with rounded corners.
public nonisolated struct Symbol: Sendable {
    public enum Scale: Sendable { case small, medium, large }
    /// What it is drawn like: as if it were a letter of a font of this size and weight.
    public struct Look: Hashable, Sendable {
        public var size: CGFloat, weight: CGFloat, scale: Scale
        public init(size: CGFloat = 17, weight: CGFloat = 0, scale: Scale = .medium) { (self.size, self.weight, self.scale) = (size, weight, scale) }
        /// How much larger a picture is than one of the usual scale.
        var zoom: CGFloat { switch scale { case .small: 0.788; case .medium: 1; case .large: 1.28 } }
    }
    public let name: String
    public init(_ name: String) { self.name = name }

    /// The name that Apple has now for one of before.
    var plain: String { guard let l = SymbolLines.find(name.utf8, in: symbolSizes), l.first == UInt8(ascii: "=") else { return name }; return String(decoding: l.dropFirst(), as: UTF8.self) }
    public static func isKnown(_ name: String) -> Bool { SymbolLines.find(name.utf8, in: symbolSizes) != nil }
    /// Those that nobody measured are taken to be about as large as most.
    private var row: [CGFloat] {
        guard let l = SymbolLines.find(plain.utf8, in: symbolSizes) else { return [117, 117, 23, 9, 8, 109, 108, 103, 103, 98, 98] }
        return String(decoding: l, as: UTF8.self).split(separator: " ").map { CGFloat(Int($0)!) / 10 }
    }
    /// By weight: 0 in the first is width, in the second height.
    private func grown(_ look: Look, _ i: Int) -> CGFloat { let r = row; return look.weight > 0 ? 1 + (r[7 + i] / 100 - 1) * min(1.4, look.weight / 0.4) : 1 + (r[9 + i] / 100 - 1) * min(2, -look.weight / 0.4) }
    /// Whether it is another picture where words go from right to left. Apple's are the same seen in a mirror, but for a digit, a tick
    /// or a stroke in a few of them; here all of it is turned over.
    public var turns: Bool { Self.turning.contains(Substring(name)) }
    private static let turning = Set("""
        airplane arrow.up.forward arrow.up.forward.square arrow.uturn.backward arrow.uturn.forward battery.100 battery.25 battery.50 bell.badge bicycle bird
        calendar calendar.badge.plus calendar.circle cart cart.fill cat chart.bar chart.bar.fill chart.line.uptrend.xyaxis chart.xyaxis.line checklist
        chevron.backward chevron.forward decrease.indent dog exclamationmark.bubble figure.walk fish hare heart.text.square increase.indent list.bullet
        list.bullet.indent list.clipboard list.dash list.number macwindow megaphone newspaper note.text powerplug quote.bubble
        rectangle.and.pencil.and.ellipsis return scissors shuffle sidebar.leading speaker speaker.fill speaker.slash speaker.wave.2 speaker.wave.2.fill
        star.leadinghalf.filled text.append text.bubble text.magnifyingglass text.quote tortoise wallet.pass
        """.split { $0 == " " || $0 == "\n" })
    private func round(_ x: CGFloat) -> CGFloat { (x * 3).rounded() / 3 }
    public func size(_ look: Look) -> CGSize { let r = row, k = look.size * look.zoom / 100; return CGSize(width: round(r[0] * k * grown(look, 0)), height: round(r[1] * k * grown(look, 1))) }
    /// How far the line that letters stand on is from the bottom: larger or bolder, its middle stays where it is.
    public func baseline(_ look: Look) -> CGFloat { let r = row; return round(size(look).height / 2 - (r[1] / 2 - r[2]) * look.size / 100) }
    /// What it is lined up by is as high as a line of the letters it goes with: so much of the picture is left out at the top and at the bottom.
    public func insets(_ look: Look) -> (top: CGFloat, bottom: CGFloat) { let b = baseline(look); return (round(size(look).height - b - look.size * 1950 / 2048), round(b - look.size * 494 / 2048)) }

    /// The box of its ink, in parts of the size of the letters.
    var ink: CGRect { let r = row; return CGRect(x: r[3] / 100, y: r[4] / 100, width: (r[5] - r[3]) / 100, height: (r[6] - r[4]) / 100) }
    /// What its lines fill of a room that has its size.
    public func drawn(in r: CGRect) -> CGRect { let row = row; return CGRect(x: r.minX + row[3] / row[0] * r.width, y: r.minY + row[4] / row[1] * r.height, width: (row[5] - row[3]) / row[0] * r.width, height: (row[6] - row[4]) / row[1] * r.height) }

    /// How thick lines are, in hundredths of the letter's size, by weight: a larger scale has larger pictures, and lines that are thicker by less.
    private func thick(_ look: Look) -> CGFloat {
        let all: [CGFloat]
        if ["circle", "square", "rectangle", "app", "capsule", "shield"].contains(where: { name == $0 || name.hasSuffix("." + $0) || name.hasSuffix("." + $0 + ".fill") }) {
            all = switch look.scale { case .small: [2.2, 3.4, 5.7, 7.5, 8.7, 9.6, 10.8, 12.6, 14.2]; case .medium: [2.3, 3.7, 6.3, 8.3, 9.9, 11.2, 12.8, 15.2, 17.4]; case .large: [2.4, 3.9, 6.9, 9.1, 11.1, 12.7, 14.8, 17.8, 20.2] }
        } else if name == "plus" || name == "minus" || name == "xmark" || name == "checkmark" || name.hasPrefix("arrow.") || name.hasPrefix("chevron.") {
            // A sign that stands alone.
            all = switch look.scale { case .small: [2.2, 3.5, 6, 7.9, 9.6, 10.8, 12.5, 14.9, 17.1]; case .medium: [2.4, 3.8, 6.6, 8.8, 11, 12.6, 14.8, 18, 20.9]; case .large: [2.4, 4, 7.2, 9.6, 12.2, 14.2, 16.9, 20.7, 23.9] }
        } else {
            all = switch look.scale { case .small: [2.2, 3.3, 5.4, 7, 8.3, 9.3, 10.6, 12.5, 14.2]; case .medium: [2.4, 3.6, 6, 7.8, 9.6, 10.9, 12.6, 15.1, 17.3]; case .large: [2.5, 3.9, 6.6, 8.6, 10.7, 12.3, 14.4, 17.5, 20] }
        }
        let weights: [CGFloat] = [-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62]
        guard let i = weights.firstIndex(where: { look.weight <= $0 }) else { return all[8] }
        return i == 0 ? all[0] : all[i - 1] + (all[i] - all[i - 1]) * (look.weight - weights[i - 1]) / (weights[i] - weights[i - 1])
    }

    /// Whether there is more to see than a frame.
    @_spi(Modules) public var isDrawn: Bool { let b = ink, k: CGFloat = 100; return SymbolMaker(line: 8, per: 1, weight: 0).pieces(plain, in: CGRect(x: 0, y: 0, width: b.width * k, height: b.height * k)) != nil }

    // What was put together stays, for the next time that it is drawn.
    private struct Made: Hashable { var name: String, size: CGSize, look: Look }
    private static let lock = NSLock()
    nonisolated(unsafe) private static var made: [Made: [SymbolPiece]] = [:]
    /// What it is painted of in a room of this size, at the origin.
    func pieces(size: CGSize, look: Look) -> [SymbolPiece] {
        let key = Made(name: name, size: size, look: look)
        if let p = Self.lock.withLock({ Self.made[key] }) { return p }
        let box = drawn(in: CGRect(origin: .zero, size: size)), k = size.width / max(1, row[0]) / grown(look, 0), line = thick(look) * k / look.zoom
        let all = SymbolMaker(line: line, per: k, weight: look.weight).pieces(plain, in: box) ?? SymbolMaker.neutral(box, line)
        Self.lock.withLock { if Self.made.count > 300 { Self.made = [:] }; Self.made[key] = all }
        return all
    }
}
