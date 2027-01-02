// The object that stands for the value of an attribute, where it isn't what `as` makes of that value.

private func wrong() -> CocoaError { CocoaError(.coderInvalidValue) }
extension AttributeScopes.AccessibilityAttributes.AdjustedPitchAttribute {
    public static func objectiveCValue(for v: Double) throws -> NSNumber { v as NSNumber }
    public static func value(for o: NSNumber) throws -> Double { o.doubleValue }
}
extension AttributeScopes.AccessibilityAttributes.AnnouncementPriorityAttribute {
    public static func objectiveCValue(for v: Value) throws -> NSString { v.rawValue as NSString }
    public static func value(for o: NSString) throws -> Value { guard let v = Value(rawValue: o as String) else { throw wrong() }; return v }
}
extension AttributeScopes.AccessibilityAttributes.HeadingLevelAttribute {
    public static func objectiveCValue(for v: Value) throws -> NSNumber { v.rawValue as NSNumber }
    public static func value(for o: NSNumber) throws -> Value { guard let v = Value(rawValue: o.intValue) else { throw wrong() }; return v }
}
extension AttributeScopes.AccessibilityAttributes.TextualContextAttribute {
    public static func objectiveCValue(for v: Value) throws -> NSString { v.rawValue as NSString }
    public static func value(for o: NSString) throws -> Value { guard let v = Value(rawValue: o as String) else { throw wrong() }; return v }
}
extension AttributeScopes.FoundationAttributes.InflectionAlternativeAttribute {
    public static func objectiveCValue(for v: AttributedString) throws -> NSObject { NSAttributedString(v) }
    /// With looks or without
    public static func value(for o: NSObject) throws -> AttributedString {
        if let t = o as? NSAttributedString { return AttributedString(t) }
        if let s = o as? NSString { return AttributedString(s as String) }
        throw wrong()
    }
}
extension AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute {
    public static func objectiveCValue(for v: InlinePresentationIntent) throws -> NSNumber { v.rawValue as NSNumber }
    public static func value(for o: NSNumber) throws -> InlinePresentationIntent { InlinePresentationIntent(rawValue: o.uintValue) }
}
extension AttributeScopes.FoundationAttributes.ListItemDelimiterAttribute {
    public static func objectiveCValue(for v: Character) throws -> NSString { String(v) as NSString }
    public static func value(for o: NSString) throws -> Character { let s = o as String; guard s.count == 1 else { throw wrong() }; return s.first! }
}
extension AttributeScopes.FoundationAttributes.PersonNameComponentAttribute {
    public static func objectiveCValue(for v: Component) throws -> NSString { v.rawValue as NSString }
    public static func value(for o: NSString) throws -> Component { guard let v = Component(rawValue: o as String) else { throw wrong() }; return v }
}
