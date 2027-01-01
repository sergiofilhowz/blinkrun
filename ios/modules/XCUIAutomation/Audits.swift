import Foundation

// What is hard to use in an app for who can't see or touch well.

@_foreign public struct XCUIAccessibilityAuditType: OptionSet, Hashable, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let contrast = Self(rawValue: 1), elementDetection = Self(rawValue: 1 << 1), hitRegion = Self(rawValue: 1 << 2), sufficientElementDescription = Self(rawValue: 1 << 3)
    public static let dynamicType = Self(rawValue: 1 << 16), textClipped = Self(rawValue: 1 << 17), trait = Self(rawValue: 1 << 18)
    public static let action = Self(rawValue: 1 << 32), parentChild = Self(rawValue: 1 << 33), all = Self(rawValue: ~0)
}
@MainActor @preconcurrency public final class XCUIAccessibilityAuditIssue: NSObject {
    public let element: XCUIElement?, compactDescription: String, detailedDescription: String, auditType: XCUIAccessibilityAuditType
    init(_ e: XCUIElement?, _ c: String, _ d: String, _ t: XCUIAccessibilityAuditType) { (element, compactDescription, detailedDescription, auditType) = (e, c, d, t) }
}
extension XCUIApplication {
    public func performAccessibilityAudit(for types: XCUIAccessibilityAuditType = .all, _ issueHandler: ((XCUIAccessibilityAuditIssue) throws -> Bool)? = nil) throws { unready("an accessibility audit") }
}
