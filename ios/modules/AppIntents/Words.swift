@_exported import Foundation
@_spi(Modules) import SwiftUI

// How Siri, Shortcuts and a widget's settings would call things. Nobody reads them here but the app and its tests.

public struct DisplayRepresentation: Hashable, Sendable, ExpressibleByStringInterpolation, CustomLocalizedStringResourceConvertible {
    public struct Image: Hashable, @unchecked Sendable {
        public enum DisplayStyle: Hashable, Sendable { case `default`, circular }
        let name: String?, data: Data?, url: URL?
        public init(named n: String, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { (name, data, url) = (n, nil, nil) }
        public init(named n: String, in: Bundle?, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { (name, data, url) = (n, nil, nil) }
        public init(systemName n: String, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { (name, data, url) = (n, nil, nil) }
        public init(systemName n: String, tintColor: UIColor?, symbolConfiguration: UIImage.SymbolConfiguration? = nil) { (name, data, url) = (n, nil, nil) }
        public init(data d: Data, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { (name, data, url) = (nil, d, nil) }
        public init?(url u: URL, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { (name, data, url) = (nil, nil, u) }
        public init(url u: URL, width: Double, height: Double, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { (name, data, url) = (nil, nil, u) }
    }
    public var title: LocalizedStringResource, subtitle: LocalizedStringResource?, image: Image?, synonyms: [LocalizedStringResource], descriptionText: LocalizedStringResource?
    public init(title: LocalizedStringResource, subtitle: LocalizedStringResource? = nil, image: Image? = nil, synonyms: [LocalizedStringResource] = [], descriptionText: LocalizedStringResource? = nil) { (self.title, self.subtitle, self.image, self.synonyms, self.descriptionText) = (title, subtitle, image, synonyms, descriptionText) }
    public init(stringLiteral s: String) { self.init(title: LocalizedStringResource(stringLiteral: s)) }
    public init(stringInterpolation s: String.LocalizationValue.StringInterpolation) { self.init(title: LocalizedStringResource(stringInterpolation: s)) }
    public var localizedStringResource: LocalizedStringResource { title }
    public static func == (a: Self, b: Self) -> Bool { String(localized: a.title) == String(localized: b.title) && a.subtitle.map { String(localized: $0) } == b.subtitle.map { String(localized: $0) } && a.image == b.image }
    public func hash(into h: inout Hasher) { h.combine(String(localized: title)) }
}
public struct TypeDisplayRepresentation: Hashable, Sendable, ExpressibleByStringInterpolation, CustomLocalizedStringResourceConvertible {
    public var name: LocalizedStringResource, numericFormat: LocalizedStringResource?, synonyms: [LocalizedStringResource]
    public init(name: LocalizedStringResource, numericFormat: LocalizedStringResource? = nil, synonyms: [LocalizedStringResource] = []) { (self.name, self.numericFormat, self.synonyms) = (name, numericFormat, synonyms) }
    public init(stringLiteral s: String) { self.init(name: LocalizedStringResource(stringLiteral: s)) }
    public init(stringInterpolation s: String.LocalizationValue.StringInterpolation) { self.init(name: LocalizedStringResource(stringInterpolation: s)) }
    public var localizedStringResource: LocalizedStringResource { name }
    public static func == (a: Self, b: Self) -> Bool { String(localized: a.name) == String(localized: b.name) }
    public func hash(into h: inout Hasher) { h.combine(String(localized: name)) }
}
public protocol InstanceDisplayRepresentable: CustomLocalizedStringResourceConvertible { var displayRepresentation: DisplayRepresentation { get } }
extension InstanceDisplayRepresentable { public var localizedStringResource: LocalizedStringResource { displayRepresentation.title } }
public protocol TypeDisplayRepresentable { static var typeDisplayRepresentation: TypeDisplayRepresentation { get } }
extension PersonNameComponents: InstanceDisplayRepresentable, TypeDisplayRepresentable {
    public var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(formatted())") }
    public static var typeDisplayRepresentation: TypeDisplayRepresentation { "Person Name" }
}
public protocol StaticDisplayRepresentable: InstanceDisplayRepresentable, CaseIterable, Hashable { static var caseDisplayRepresentations: [Self: DisplayRepresentation] { get } }
extension StaticDisplayRepresentable { public var displayRepresentation: DisplayRepresentation { Self.caseDisplayRepresentations[self] ?? "\(String(describing: self))" } }
public protocol AppEnum: RawRepresentable, Hashable, Sendable, TypeDisplayRepresentable, StaticDisplayRepresentable, _IntentValue where RawValue: LosslessStringConvertible {}

public struct IntentDescription: ExpressibleByStringLiteral, Sendable {
    public var descriptionText: LocalizedStringResource, categoryName: LocalizedStringResource?, searchKeywords: [LocalizedStringResource], resultValueName: LocalizedStringResource?
    public init(_ d: LocalizedStringResource, categoryName: LocalizedStringResource? = nil, searchKeywords: [LocalizedStringResource] = [], resultValueName: LocalizedStringResource? = nil) { (descriptionText, self.categoryName, self.searchKeywords, self.resultValueName) = (d, categoryName, searchKeywords, resultValueName) }
    public init(stringLiteral s: String) { self.init(LocalizedStringResource(stringLiteral: s)) }
}
public struct IntentDialog: ExpressibleByStringInterpolation, CustomStringConvertible, Sendable {
    public let full: LocalizedStringResource, supporting: LocalizedStringResource?
    public init(_ r: LocalizedStringResource) { (full, supporting) = (r, nil) }
    public init(full: LocalizedStringResource, supporting: LocalizedStringResource) { (self.full, self.supporting) = (full, supporting) }
    public init(full: LocalizedStringResource, systemImageName: String?) { (self.full, supporting) = (full, nil) }
    public init(full: LocalizedStringResource, supporting: LocalizedStringResource, systemImageName: String?) { (self.full, self.supporting) = (full, supporting) }
    public init(stringLiteral s: String) { self.init(LocalizedStringResource(stringLiteral: s)) }
    public init(stringInterpolation s: String.LocalizationValue.StringInterpolation) { self.init(LocalizedStringResource(stringInterpolation: s)) }
    public var description: String { String(localized: full) }
}

/// What a parameter or a property of an entity can be.
public protocol _IntentValue {}
extension Int: _IntentValue {}
extension Double: _IntentValue {}
extension Bool: _IntentValue {}
extension String: _IntentValue {}
extension Date: _IntentValue {}
extension DateComponents: _IntentValue {}
extension URL: _IntentValue {}
extension Decimal: _IntentValue {}
extension AttributedString: _IntentValue {}
extension Measurement: _IntentValue {}
extension Optional: _IntentValue where Wrapped: _IntentValue {}
extension Array: _IntentValue where Element: _IntentValue {}
extension Set: _IntentValue where Element: _IntentValue {}
public struct IntentFile: _IntentValue, Hashable, Sendable {
    public var data: Data, filename: String, type: UTType?, fileURL: URL?
    public init(data: Data, filename: String, type: UTType? = nil) { (self.data, self.filename, self.type, fileURL) = (data, filename, type, nil) }
    public init(fileURL u: URL, filename: String? = nil, type: UTType? = nil) { (data, self.filename, self.type, fileURL) = ((try? Data(contentsOf: u)) ?? Data(), filename ?? u.lastPathComponent, type, u) }
}
public struct IntentPerson: _IntentValue, Hashable, Sendable { public enum Name: Hashable, Sendable { case displayName(String), components(PersonNameComponents) }; public enum Handle: Hashable, Sendable { case emailAddress(String), phoneNumber(String), applicationDefined(String) }; public var name: Name, handle: Handle?, isMe: Bool; public init(name: Name, handle: Handle? = nil, isMe: Bool = false) { (self.name, self.handle, self.isMe) = (name, handle, isMe) } }
public struct IntentCurrencyAmount: _IntentValue, Hashable, Sendable { public let amount: Decimal, currencyCode: String; public init(amount: Decimal, currencyCode: String) { (self.amount, self.currencyCode) = (amount, currencyCode) } }
public struct IntentPaymentMethod: _IntentValue, Hashable, Sendable { public var name: String; public init(name: String) { self.name = name } }
