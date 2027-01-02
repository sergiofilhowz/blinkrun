@_spi(Modules) import Foundation
import CoreGraphics

// What a search field holds besides letters, tokens, and what is suggested to who searches. A token is a letter of the field before all others, one
// that `text` leaves out: so a caret goes around it, it goes along when the words are pushed aside, and one that is chosen is taken away as a word is.
// Its looks are those measured for SwiftUI's.

@MainActor @preconcurrency public class UISearchToken: NSObject {
    let icon: UIImage?, text: String
    public init(icon: UIImage?, text: String) { (self.icon, self.text) = (icon, text); super.init() }
    public var representedObject: Any?
}
@MainActor @preconcurrency public protocol UISearchTextFieldDelegate: UITextFieldDelegate {
    func searchTextField(_ f: UISearchTextField, itemProviderForCopying t: UISearchToken) -> NSItemProvider
    func searchTextField(_ f: UISearchTextField, didSelect s: any UISearchSuggestion)
}
extension UISearchTextFieldDelegate {
    /// Nothing is in it: who doesn't say has no tokens to copy.
    public func searchTextField(_ f: UISearchTextField, itemProviderForCopying t: UISearchToken) -> NSItemProvider { NSItemProvider() }
    public func searchTextField(_ f: UISearchTextField, didSelect s: any UISearchSuggestion) {}
}
@MainActor @preconcurrency public protocol UISearchTextFieldPasteItem: UITextPasteItem { func setSearchTokenResult(_ t: UISearchToken) }

/// A word, or a picture and a word, on a plate among the letters
final class TokenMark: NSTextAttachment {
    let token: UISearchToken
    weak var field: UISearchTextField?
    init(_ t: UISearchToken) { token = t; super.init(data: nil, ofType: nil) }
    required init?(coder: NSCoder) { nil }
    static let high: CGFloat = 73 / 3.0, before: CGFloat = 5 / 3.0
    private static let side: CGFloat = 4, gap: CGFloat = 14 / 3.0, after: CGFloat = 4 / 3.0, most: CGFloat = 160
    /// What is free after the one at a place: letters stand farther away than the next one.
    func after(_ i: Int) -> CGFloat { field.map { i == $0.heads.count - 1 && $0.whole.length > $0.heads.count } == true ? Self.after + Self.before : Self.after }
    private var font: UIFont { field?.font ?? .systemFont(ofSize: 17) }
    private var icon: UIImage? { token.icon.map { $0.isSymbolImage ? $0.with(look: Symbol.Look(size: font.pointSize, scale: .small)) : $0 } }
    private static let tight: NSParagraphStyle = { let s = NSMutableParagraphStyle(); s.allowsDefaultTighteningForTruncation = true; return s }()
    private var words: NSAttributedString { NSAttributedString(string: token.text, attributes: [.font: font, .paragraphStyle: Self.tight]) }
    /// Long ones end in three dots.
    private func line(_ i: CGSize?) -> TextLines { let held = i.map { $0.width + (token.text.isEmpty ? 0 : Self.gap) } ?? 0; return words.lines(width: Self.most - Self.before - Self.after - 2 * Self.side - held, atMost: 1, font: font) }
    override func attachmentBounds(for container: NSTextContainer?, proposedLineFragment: CGRect, glyphPosition: CGPoint, characterIndex: Int) -> CGRect {
        let i = icon?.size ?? .zero, one = line(icon?.size), isCut = one.truncated, w = (one.size.width * 3 - 0.01).rounded(.up) / 3, high = max(Self.high, font.lineHeight + 4)
        // Its middle is that of a line, which doesn't get another place by it.
        return CGRect(x: 0, y: (font.ascender + font.descender) / 2 - high / 2, width: (isCut ? Self.most - Self.after : Self.before + 2 * Self.side + i.width + (i.width > 0 && w > 0 ? Self.gap : 0) + w) + after(characterIndex), height: high)
    }
    override func draws(into list: DisplayList, in r: CGRect, _ a: [NSAttributedString.Key: Any], at i: Int, _ b: CGRect, tint: CGColor?) {
        guard let field else { return }
        let t = field.traitCollection, r = CGRect(x: r.minX + Self.before, y: (r.minY * 3).rounded(.down) / 3, width: r.width - Self.before - after(i), height: r.height), ink = UIColor.white.cgColor
        let isPicked = field.isFirstResponder && NSLocationInRange(i, field.chosen), ground: UIColor = isPicked ? field.tintColor : field.tokenBackgroundColor ?? .systemGray
        list.fill(isPicked ? .rect(r) : .rounded(r, [5, 5, 5, 5], smooth: true), .color(Looks.ink(ground, t)))
        var x = r.minX + Self.side
        if let icon { icon.write(into: list, in: CGRect(x: x, y: r.midY - icon.size.height / 2, width: icon.size.width, height: icon.size.height), tint: ink); x += icon.size.width + Self.gap }
        let l = line(icon?.size)
        words.write(l, at: CGPoint(x: x, y: r.midY - l.size.height / 2), font: font, color: ink, into: list)
    }
}
extension UISearchTextField {
    public var tokens: [UISearchToken] { get { heads.map { ($0 as! TokenMark).token } } set { holds(newValue.map(mark)); bar?.seeker?.typed() } }
    private func mark(_ t: UISearchToken) -> NSTextAttachment { let m = TokenMark(t); m.field = self; return m }
    public func insertToken(_ t: UISearchToken, at i: Int) { var all = tokens; all.insert(t, at: i); tokens = all }
    public func removeToken(at i: Int) { var all = tokens; all.remove(at: i); tokens = all }
    /// The letters after all tokens
    public var textualRange: UITextRange { Span(NSRange(location: heads.count, length: whole.length - heads.count)) }
    public func positionOfToken(at i: Int) -> UITextPosition { Place(i) }
    public func tokens(in r: UITextRange) -> [UISearchToken] { let a = offset(from: beginningOfDocument, to: r.start), b = offset(from: beginningOfDocument, to: r.end); return tokens.enumerated().filter { $0.offset >= a && $0.offset < b }.map(\.element) }
    public func replaceTextualPortion(of r: UITextRange, with t: UISearchToken, at i: Int) {
        let a = max(heads.count, offset(from: beginningOfDocument, to: r.start)), b = max(a, offset(from: beginningOfDocument, to: r.end))
        replace(Span(NSRange(location: a, length: b - a)), withText: "")
        insertToken(t, at: i)
    }
    /// Pasted ones stand where the caret is, or after all that are there.
    func takes(_ all: [UISearchToken]) { if !all.isEmpty { var now = tokens; now.insert(contentsOf: all, at: min(chosen.location, now.count)); tokens = now } }
    /// Those that are chosen, as what their app makes of them
    func copies() -> [NSItemProvider] {
        guard allowsCopyingTokens, let d = delegate as? any UISearchTextFieldDelegate else { return [] }
        return tokens.enumerated().filter { NSLocationInRange($0.offset, chosen) }.map { d.searchTextField(self, itemProviderForCopying: $0.element) }.filter { !$0.registeredTypeIdentifiers.isEmpty }
    }
    var marks: [AskedPiece] { tokens.enumerated().compactMap { i, t in
        spans(i, i + 1).first.map { r in AskedPiece(self, .other, t.text, CGRect(x: r.minX, y: ((bounds.midY - 61 / 6.0) * 3).rounded() / 3, width: r.width, height: 61 / 3.0), selected: isFirstResponder && NSLocationInRange(i, chosen)) }
    } }
}

// MARK: What is suggested

@MainActor @preconcurrency public protocol UISearchSuggestion: NSObjectProtocol {
    var localizedSuggestion: String? { get }
    var localizedDescription: String? { get }
    var iconImage: UIImage? { get }
    var localizedAttributedSuggestion: NSAttributedString? { get }
    var representedObject: Any? { get set }
}
extension UISearchSuggestion {
    public var localizedDescription: String? { nil }
    public var iconImage: UIImage? { nil }
    public var localizedAttributedSuggestion: NSAttributedString? { nil }
    public var representedObject: Any? { get { nil } set {} }
}
@MainActor @preconcurrency open class UISearchSuggestionItem: NSObject, UISearchSuggestion {
    public let localizedAttributedSuggestion: NSAttributedString?, localizedSuggestion: String?, localizedDescription: String?, iconImage: UIImage?
    open var representedObject: Any?
    public init(localizedSuggestion s: String, localizedDescription d: String? = nil, iconImage i: UIImage? = nil) { (localizedAttributedSuggestion, localizedSuggestion, localizedDescription, iconImage) = (nil, s, d, i); super.init() }
    public init(localizedAttributedSuggestion s: NSAttributedString, localizedDescription d: String? = nil, iconImage i: UIImage? = nil) { (localizedAttributedSuggestion, localizedSuggestion, localizedDescription, iconImage) = (s, s.string, d, i); super.init() }
}
/// A list of them over what was found
final class Hints: UICollectionView, UICollectionViewDataSource, UICollectionViewDelegate {
    var all: [any UISearchSuggestion] = [] { didSet { reloadData() } }
    private let picks: (any UISearchSuggestion) -> Void
    private let row = UICollectionView.CellRegistration<UICollectionViewListCell, any UISearchSuggestion> { c, _, one in
        var look = c.defaultContentConfiguration()
        if let s = one.localizedAttributedSuggestion { look.attributedText = s } else { look.text = one.localizedSuggestion }
        (look.image, look.imageProperties.tintColor) = (one.iconImage, .label)
        c.contentConfiguration = look
    }
    init(_ picks: @escaping (any UISearchSuggestion) -> Void) {
        self.picks = picks
        super.init(frame: .zero, collectionViewLayout: UICollectionViewCompositionalLayout.list(using: UICollectionLayoutListConfiguration(appearance: .grouped)))
        (dataSource, delegate) = (self, self)
    }
    required init?(coder: NSCoder) { nil }
    func collectionView(_ v: UICollectionView, numberOfItemsInSection s: Int) -> Int { all.count }
    func collectionView(_ v: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { v.dequeueConfiguredReusableCell(using: row, for: i, item: all[i.item]) }
    func collectionView(_ v: UICollectionView, didSelectItemAt i: IndexPath) { v.deselectItem(at: i, animated: true); picks(all[i.item]) }
}
