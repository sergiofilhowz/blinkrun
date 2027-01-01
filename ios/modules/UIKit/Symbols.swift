import CoreGraphics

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

    private static let table: [Substring: [CGFloat]] = Dictionary(uniqueKeysWithValues: symbolSizes.split(separator: "\n").map { l in let w = l.split(separator: " "); return (w[0], w.dropFirst().map { CGFloat(Int($0)!) }) })
    public static func isKnown(_ name: String) -> Bool { table[Substring(name)] != nil }
    /// Those that nobody measured are taken to be about as large as most.
    private var row: [CGFloat] { Self.table[Substring(name)] ?? [117, 117, 23, 9, 8, 109, 108, 103, 103, 98, 98] }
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

    /// What its lines fill of a room that has its size.
    public func drawn(in r: CGRect) -> CGRect { let row = row; return CGRect(x: r.minX + row[3] / row[0] * r.width, y: r.minY + row[4] / row[1] * r.height, width: (row[5] - row[3]) / row[0] * r.width, height: (row[6] - row[4]) / row[1] * r.height) }
    /// Draws it into a room that has its size, or stretched into another.
    @MainActor public func write(into list: DisplayList, in r: CGRect, look: Look, _ ink: Ink, opacity: CGFloat = 1, blend: CGBlendMode = .normal, turned: Bool = false) {
        if turned, turns {
            list.save()
            list.mirror(in: r)
            write(into: list, in: r, look: look, ink, opacity: opacity, blend: blend)
            return list.restore()
        }
        let row = row, box = drawn(in: r)
        let k = r.width / max(1, row[0]) / grown(look, 0), line = 8.5 * k
        if writeDrawing(into: list, ink: box, per: k, look: look, ink, opacity: opacity, blend: blend) { return }
        list.stroke(.rounded(box.insetBy(dx: line / 2, dy: line / 2), 0.22 * min(box.width, box.height), smooth: true), ink, ListLine(line), blend: blend, opacity: opacity)
    }
}
/// What a symbol is called, by who reads the screen.
@_spi(Modules) public nonisolated enum SymbolWords {
    /// SwiftUI has them with capitals,
    public static func of(_ n: String) -> String { said[n] ?? n.split(separator: ".").prefix { $0 != "fill" && $0 != "circle" }.joined(separator: " ").capitalized }
    /// and UIKit has the short ones without.
    public static func low(_ n: String) -> String { if n.hasPrefix("xmark") { return "Close" }; if let w = high[n] { return w }; let w = of(n).lowercased(); return w.contains(" ") ? w.prefix(1).uppercased() + w.dropFirst() : w }
    private static let high = ["person.fill": "Person silhouette, filled", "chevron.forward": "Forward", "chevron.right": "Forward", "magnifyingglass": "Search", "ellipsis": "More", "circle": "Circle", "list.bullet": "List", "map": "show map"]
    private static let said = ["circle": "Circle", "circle.fill": "Circle", "tray": "Inbox", "tray.fill": "Inbox", "chevron.forward": "Forward", "chevron.backward": "Back", "plus": "Add", "plus.circle": "Add", "plus.circle.fill": "Add", "minus": "Remove", "minus.circle": "Remove", "minus.circle.fill": "Remove", "xmark": "Close", "xmark.circle": "Close", "xmark.circle.fill": "Close", "trash": "Trash", "trash.fill": "Trash", "magnifyingglass": "Search", "gear": "Settings", "gearshape": "Settings", "gearshape.fill": "Settings", "star": "Favorite", "star.fill": "Favorite", "heart": "Love", "paperplane": "Send", "paperplane.fill": "Send", "heart.fill": "Love", "checkmark": "Selected", "checkmark.circle": "Selected", "checkmark.circle.fill": "Selected", "chevron.right": "Forward", "chevron.left": "Back", "chevron.up": "Go Up", "chevron.down": "Go Down", "chevron.up.chevron.down": "Up And Down Chevrons", "square.and.arrow.up": "Share", "ellipsis": "More", "ellipsis.circle": "More", "pencil": "Edit", "house": "Home", "house.fill": "Home", "person": "Person Silhouette", "person.fill": "Person Silhouette, Filled", "arrow.clockwise": "Refresh", "arrow.right": "Right", "arrow.left": "Left", "arrow.up": "Up", "arrow.down": "Down", "bell": "Notifications", "bell.fill": "Notifications", "folder": "Move", "folder.fill": "Move", "envelope.fill": "Get Mail", "doc": "Document", "doc.text": "Plain Text Document", "cart": "Shopping Cart", "bolt.fill": "Flash", "exclamationmark.triangle": "Warning", "exclamationmark.triangle.fill": "Warning", "info.circle": "Info", "questionmark.circle": "Question Mark In A Circle"]
}
