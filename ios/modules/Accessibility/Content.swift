import CoreGraphics
import Foundation

// What else an app says of a thing, for who asks for more than its name: pairs of words, and what a formula is made of. Kept as it was said.

open class AXCustomContent: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    @_foreign public enum Importance: UInt, Sendable { case `default`, high }
    public let attributedLabel: NSAttributedString, attributedValue: NSAttributedString
    /// One of high importance is said with the thing itself, the others when somebody asks for them.
    open var importance = Importance.default
    open var label: String { attributedLabel.string }
    open var value: String { attributedValue.string }
    private init(_ l: NSAttributedString, _ v: NSAttributedString) { (attributedLabel, attributedValue) = (l.copy() as! NSAttributedString, v.copy() as! NSAttributedString) }
    public convenience init(label: String, value: String) { self.init(NSAttributedString(string: label), NSAttributedString(string: value)) }
    public convenience init(attributedLabel label: NSAttributedString, attributedValue value: NSAttributedString) { self.init(label, value) }
    open func copy(with: NSZone? = nil) -> Any { let c = AXCustomContent(attributedLabel, attributedValue); c.importance = importance; return c }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) {
        guard let l = c.decodeObject(of: NSAttributedString.self, forKey: "label"), let v = c.decodeObject(of: NSAttributedString.self, forKey: "value") else { return nil }
        (attributedLabel, attributedValue) = (l, v)
        importance = Importance(rawValue: UInt(c.decodeInteger(forKey: "importance"))) ?? .default
    }
    open func encode(with c: NSCoder) { c.encode(attributedLabel, forKey: "label"); c.encode(attributedValue, forKey: "value"); c.encode(Int(importance.rawValue), forKey: "importance") }
}
public typealias AXCustomContentReturnBlock = () -> [AXCustomContent]?
@MainActor @preconcurrency public protocol AXCustomContentProvider: NSObjectProtocol {
    var accessibilityCustomContent: [AXCustomContent]! { get set }
    var accessibilityCustomContentBlock: AXCustomContentReturnBlock? { get set }
}
// It needn't be there: an app that has none of it has no such words.
extension AXCustomContentProvider { public var accessibilityCustomContentBlock: AXCustomContentReturnBlock? { get { nil } set {} } }

// MARK: What a formula is made of

open class AXMathExpression: NSObject, @unchecked Sendable {}
@MainActor @preconcurrency public protocol AXMathExpressionProvider: NSObjectProtocol { func accessibilityMathExpression() -> AXMathExpression? }
open class AXMathExpressionNumber: AXMathExpression, @unchecked Sendable { public let content: String; public init(content: String) { self.content = content } }
open class AXMathExpressionIdentifier: AXMathExpression, @unchecked Sendable { public let content: String; public init(content: String) { self.content = content } }
open class AXMathExpressionOperator: AXMathExpression, @unchecked Sendable { public let content: String; public init(content: String) { self.content = content } }
open class AXMathExpressionText: AXMathExpression, @unchecked Sendable { public let content: String; public init(content: String) { self.content = content } }
open class AXMathExpressionRow: AXMathExpression, @unchecked Sendable { public let expressions: [AXMathExpression]; public init(expressions: [AXMathExpression]) { self.expressions = expressions } }
open class AXMathExpressionTable: AXMathExpression, @unchecked Sendable { public let expressions: [AXMathExpression]; public init(expressions: [AXMathExpression]) { self.expressions = expressions } }
open class AXMathExpressionTableRow: AXMathExpression, @unchecked Sendable { public let expressions: [AXMathExpression]; public init(expressions: [AXMathExpression]) { self.expressions = expressions } }
open class AXMathExpressionTableCell: AXMathExpression, @unchecked Sendable { public let expressions: [AXMathExpression]; public init(expressions: [AXMathExpression]) { self.expressions = expressions } }
open class AXMathExpressionFenced: AXMathExpression, @unchecked Sendable {
    public let expressions: [AXMathExpression], openString: String, closeString: String
    public init(expressions: [AXMathExpression], openString: String, closeString: String) { (self.expressions, self.openString, self.closeString) = (expressions, openString, closeString) }
    public convenience init(expressions: [AXMathExpression], open openString: String, close closeString: String) { self.init(expressions: expressions, openString: openString, closeString: closeString) }
}
open class AXMathExpressionFraction: AXMathExpression, @unchecked Sendable {
    public let numeratorExpression: AXMathExpression, denimonatorExpression: AXMathExpression
    public init(numeratorExpression: AXMathExpression, denimonatorExpression: AXMathExpression) { (self.numeratorExpression, self.denimonatorExpression) = (numeratorExpression, denimonatorExpression) }
}
open class AXMathExpressionRoot: AXMathExpression, @unchecked Sendable {
    public let radicandExpressions: [AXMathExpression], rootIndexExpression: AXMathExpression
    public init(radicandExpressions: [AXMathExpression], rootIndexExpression: AXMathExpression) { (self.radicandExpressions, self.rootIndexExpression) = (radicandExpressions, rootIndexExpression) }
}
open class AXMathExpressionUnderOver: AXMathExpression, @unchecked Sendable {
    public let baseExpression: AXMathExpression, underExpression: AXMathExpression, overExpression: AXMathExpression
    public init(baseExpression: AXMathExpression, underExpression: AXMathExpression, overExpression: AXMathExpression) { (self.baseExpression, self.underExpression, self.overExpression) = (baseExpression, underExpression, overExpression) }
}
open class AXMathExpressionSubSuperscript: AXMathExpression, @unchecked Sendable {
    public let baseExpression: AXMathExpression, subscriptExpressions: [AXMathExpression], superscriptExpressions: [AXMathExpression]
    /// What it stands on is given as a list, and is one thing afterwards: a row, if it is more than one.
    public init(baseExpression b: [AXMathExpression], subscriptExpressions: [AXMathExpression], superscriptExpressions: [AXMathExpression]) {
        (baseExpression, self.subscriptExpressions, self.superscriptExpressions) = (b.count == 1 ? b[0] : AXMathExpressionRow(expressions: b), subscriptExpressions, superscriptExpressions)
    }
}
open class AXMathExpressionMultiscript: AXMathExpression, @unchecked Sendable {
    public let baseExpression: AXMathExpression, prescriptExpressions: [AXMathExpressionSubSuperscript], postscriptExpressions: [AXMathExpressionSubSuperscript]
    public init(baseExpression: AXMathExpression, prescriptExpressions: [AXMathExpressionSubSuperscript], postscriptExpressions: [AXMathExpressionSubSuperscript]) {
        (self.baseExpression, self.prescriptExpressions, self.postscriptExpressions) = (baseExpression, prescriptExpressions, postscriptExpressions)
    }
}
