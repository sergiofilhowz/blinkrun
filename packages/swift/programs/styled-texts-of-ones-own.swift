// A text storage of one's own, as Apple's documents say to write one
import UIKit
var marks: [String] = []
func shown(_ what: String, _ s: NSAttributedString) { print(what, s.string.debugDescription, s.length, "|", marks.joined(separator: " ")); marks = [] }
final class Own: NSTextStorage {
    private let held = NSMutableAttributedString()
    override var string: String { held.string }
    override func attributes(at i: Int, effectiveRange r: NSRangePointer?) -> [NSAttributedString.Key: Any] { held.attributes(at: i, effectiveRange: r) }
    override func replaceCharacters(in r: NSRange, with s: String) {
        marks.append("write(\(r.location),\(r.length),\(s))")
        beginEditing(); held.replaceCharacters(in: r, with: s); edited(.editedCharacters, range: r, changeInLength: (s as NSString).length - r.length); endEditing()
    }
    override func setAttributes(_ a: [NSAttributedString.Key: Any]?, range r: NSRange) {
        marks.append("set(\(r.location),\(r.length),\((a ?? [:]).keys.map(\.rawValue).sorted()))")
        beginEditing(); held.setAttributes(a, range: r); edited(.editedAttributes, range: r, changeInLength: 0); endEditing()
    }
    override func processEditing() { marks.append("edit(\(editedMask.rawValue),\(editedRange.location),\(editedRange.length),\(changeInLength))"); super.processEditing() }
}
final class Plain: NSAttributedString {
    override var string: String { "plain text" }
    override func attributes(at i: Int, effectiveRange r: NSRangePointer?) -> [NSAttributedString.Key: Any] { r?.pointee = NSRange(location: i < 5 ? 0 : 5, length: 5); return i < 5 ? [.kern: 1] : [:] }
}
func runs(_ s: NSAttributedString) { s.enumerateAttributes(in: NSRange(location: 0, length: s.length)) { a, r, _ in print("  ", r.location, r.length, a.keys.map(\.rawValue).sorted()) } }
func styledTexts() {
    let o = Own()
    o.append(NSAttributedString(string: "one two", attributes: [.kern: 2])); shown("append", o)
    o.replaceCharacters(in: NSRange(location: 0, length: 3), with: "1"); shown("replace", o)
    o.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 0, length: 2)); shown("add", o)
    o.addAttributes([.underlineStyle: 1], range: NSRange(location: 1, length: 2)); shown("add more", o)
    o.removeAttribute(.kern, range: NSRange(location: 0, length: 1)); shown("remove", o)
    runs(o)
    o.insert(NSAttributedString(string: "in "), at: 0); shown("insert", o)
    o.deleteCharacters(in: NSRange(location: 0, length: 1)); shown("delete", o)
    o.replaceCharacters(in: NSRange(location: 0, length: 1), with: NSAttributedString(string: "N", attributes: [.link: "x"])); shown("replace styled", o)
    o.mutableString.append("!"); shown("text", o)
    o.beginEditing(); o.replaceCharacters(in: NSRange(location: 0, length: 0), with: "a"); o.replaceCharacters(in: NSRange(location: 1, length: 0), with: "b"); o.endEditing(); shown("both", o)
    o.setAttributedString(NSAttributedString(string: "new")); shown("set", o)
    runs(o)
    print(o.attributedSubstring(from: NSRange(location: 1, length: 2)).string, o.isEqual(to: NSAttributedString(string: "new")), (o.copy() as! NSAttributedString).string)
    let p = Plain()
    print(p.length, p.attribute(.kern, at: 0, effectiveRange: nil) as Any, p.attributedSubstring(from: NSRange(location: 3, length: 4)).string, p.mutableCopy())
    runs(p)
}
styledTexts()
