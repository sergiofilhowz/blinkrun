import Foundation
@_spi(Modules) import XCTest

// What is hard to use in an app for who can't see or touch well. The app looks at itself (UIKit's Audits.swift); here it is told.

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
    public override var description: String {
        "\(super.description)AuditType:\"\(auditType.rawValue)\" CompactDescription:\"\(compactDescription)\" DetailedDescription:\"\(detailedDescription)\" Element:\(element.map { "\($0)" } ?? "(null)")"
    }
}
extension XCUIApplication {
    private static var told: Set<String> = []
    /// Each thing that it finds is a failure of the test, unless who is asked about it says that it is none.
    public func performAccessibilityAudit(for types: XCUIAccessibilityAuditType = .all, _ issueHandler: ((XCUIAccessibilityAuditIssue) throws -> Bool)? = nil) throws {
        // What nobody looks for here yet is told, and not passed over as if there were none of it: who names it gets no answer, and
        // who asks for all gets what there is. All have kinds that there are no names for.
        let lacks = [("traits", XCUIAccessibilityAuditType.trait), ("places that are no elements", .elementDetection)].filter { types.contains($0.1) }.map(\.0).joined(separator: " and ")
        if !lacks.isEmpty {
            if types.rawValue >> 34 == 0 { unready("an accessibility audit for " + lacks) }
            if Self.told.insert(lacks).inserted { FileHandle.standardError.write(Data("blinkrun: an accessibility audit doesn't look for \(lacks) yet; the rest was looked for\n".utf8)) }
        }
        settle(aloud: false)
        guard let all = audited(types.rawValue) else { return _fail("Failed to perform accessibility audit: Application \(name) is not running") }
        for (i, one) in all.enumerated() {
            let element = XCUIElement(self, .same(.below(.app, .any), one.of, all[..<i].filter { $0.type == one.type && $0.of !== one.of && $0.of.isAlike(one.of) }.count), one.of.words)
            _step("Find the Any (Descendant with identity binding to \(one.of.words))")
            let issue = XCUIAccessibilityAuditIssue(element, one.compact, one.detail, XCUIAccessibilityAuditType(rawValue: one.type))
            if try issueHandler?(issue) == true { continue }
            _XCTAuditFail(one.compact, one.detail, [("App Screenshot", picture("").pngRepresentation, "public.png"), ("Element Screenshot", element.screenshot().pngRepresentation, "public.png")])
        }
    }
}
