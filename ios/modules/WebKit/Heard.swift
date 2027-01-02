@_spi(Modules) import UIKit

// What a page says to VoiceOver, and what a test of the interface finds in it: the page is asked at that moment, `heard.kova` has its side.

/// A link, a field, a piece of text or what holds them
final class PagePiece: UIAccessibilityElement {
    private let kind: Kind, placeholder: String, hasFocus: Bool, isCovered: Bool, place: CGRect, reads: Bool
    fileprivate(set) var inside: [PagePiece] = []
    override var part: AskedPart? {
        var p = AskedPart(kind, inside, frame: accessibilityFrame)
        (p.hasFocus, p.isCovered, p.placeholder) = (hasFocus, isCovered, placeholder.isEmpty ? nil : placeholder)
        // Measured: all of a page has the focus, whoever has the keys.
        p.isFocused = true
        if kind == .slider, let v = accessibilityValue.flatMap({ Double($0) }) { p.along = min(1, max(0, v / 100)) }
        return p
    }
    /// What marks say, as in `heard.kova`
    init(_ page: WKContentView, _ r: inout Reader) {
        kind = Kind(rawValue: UInt(r.byte())) ?? .other
        let marks = r.byte(), on: UIView = page.parts[r.word()] ?? page
        (hasFocus, isCovered, place) = (marks & 4 != 0, marks & 32 != 0, r.rect())
        let label = r.text(), value = r.text()
        placeholder = r.text()
        // A link is read by the text in it, and so is a block.
        reads = kind != .other
        super.init(accessibilityContainer: on)
        let name = r.text()
        (accessibilityLabel, accessibilityValue, accessibilityIdentifier) = (label, marks & 16 == 0 ? value : nil, name.isEmpty ? nil : name)
        isAccessibilityElement = reads
        accessibilityFrameInContainerSpace = on.convert(place, from: page)
        if marks & 1 != 0 { accessibilityTraits.insert(.notEnabled) }
        if marks & 2 != 0 { accessibilityTraits.insert(.selected) }
        if marks & 8 != 0 { accessibilityTraits.insert(.header) }
        let own: [Kind: UIAccessibilityTraits] = [.link: .link, .button: .button, .image: .image, .staticText: .staticText, .searchField: .searchField, .slider: .adjustable, .switch: .toggleButton]
        if let t = own[kind] { accessibilityTraits.insert(t) }
    }
    override var accessibilityElements: [Any]? { get { inside } set {} }
    /// In the order of the page, each with how deep it is in those before it
    static func all(_ r: inout Reader, in page: WKContentView) -> [PagePiece] {
        var out: [PagePiece] = [], way: [PagePiece] = []
        while !r.isOver {
            let depth = Int(r.word()), one = PagePiece(page, &r)
            way.removeLast(way.count - min(depth, way.count))
            if let up = way.last { up.inside.append(one) } else { out.append(one) }
            way.append(one)
        }
        return out
    }
}
