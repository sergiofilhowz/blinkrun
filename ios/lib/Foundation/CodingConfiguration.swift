// What is read and written by more than itself: a configuration that the one who asks gives, or a type that has one.

public protocol DecodableWithConfiguration { associatedtype DecodingConfiguration; init(from decoder: any Decoder, configuration: DecodingConfiguration) throws }
public protocol EncodableWithConfiguration { associatedtype EncodingConfiguration; func encode(to encoder: any Encoder, configuration: EncodingConfiguration) throws }
public typealias CodableWithConfiguration = DecodableWithConfiguration & EncodableWithConfiguration
public protocol DecodingConfigurationProviding { associatedtype DecodingConfiguration; static var decodingConfiguration: DecodingConfiguration { get } }
public protocol EncodingConfigurationProviding { associatedtype EncodingConfiguration; static var encodingConfiguration: EncodingConfiguration { get } }

extension KeyedEncodingContainer {
    public mutating func encode<T: EncodableWithConfiguration>(_ t: T, forKey key: Key, configuration: T.EncodingConfiguration) throws { try t.encode(to: superEncoder(forKey: key), configuration: configuration) }
    public mutating func encodeIfPresent<T: EncodableWithConfiguration>(_ t: T?, forKey key: Key, configuration: T.EncodingConfiguration) throws { if let t { try encode(t, forKey: key, configuration: configuration) } }
    public mutating func encode<T: EncodableWithConfiguration, C: EncodingConfigurationProviding>(_ t: T, forKey key: Key, configuration: C.Type) throws where T.EncodingConfiguration == C.EncodingConfiguration { try encode(t, forKey: key, configuration: C.encodingConfiguration) }
    public mutating func encodeIfPresent<T: EncodableWithConfiguration, C: EncodingConfigurationProviding>(_ t: T?, forKey key: Key, configuration: C.Type) throws where T.EncodingConfiguration == C.EncodingConfiguration { if let t { try encode(t, forKey: key, configuration: C.encodingConfiguration) } }
    public mutating func encode<T: CodableWithConfiguration, C: DecodingConfigurationProviding & EncodingConfigurationProviding>(_ wrapper: CodableConfiguration<T?, C>, forKey key: Key) throws where T.DecodingConfiguration == C.DecodingConfiguration, T.EncodingConfiguration == C.EncodingConfiguration { if let t = wrapper.wrappedValue { try encode(t, forKey: key, configuration: C.encodingConfiguration) } }
}
extension KeyedDecodingContainer {
    public func decode<T: DecodableWithConfiguration>(_ type: T.Type, forKey key: Key, configuration: T.DecodingConfiguration) throws -> T { try T(from: superDecoder(forKey: key), configuration: configuration) }
    public func decodeIfPresent<T: DecodableWithConfiguration>(_ type: T.Type, forKey key: Key, configuration: T.DecodingConfiguration) throws -> T? { contains(key) ? try decode(type, forKey: key, configuration: configuration) : nil }
    public func decode<T: DecodableWithConfiguration, C: DecodingConfigurationProviding>(_ type: T.Type, forKey key: Key, configuration: C.Type) throws -> T where T.DecodingConfiguration == C.DecodingConfiguration { try decode(type, forKey: key, configuration: C.decodingConfiguration) }
    public func decodeIfPresent<T: DecodableWithConfiguration, C: DecodingConfigurationProviding>(_ type: T.Type, forKey key: Key, configuration: C.Type) throws -> T? where T.DecodingConfiguration == C.DecodingConfiguration { try decodeIfPresent(type, forKey: key, configuration: C.decodingConfiguration) }
    public func decode<T: CodableWithConfiguration, C: DecodingConfigurationProviding & EncodingConfigurationProviding>(_ type: CodableConfiguration<T?, C>.Type, forKey key: Key) throws -> CodableConfiguration<T?, C> where T.DecodingConfiguration == C.DecodingConfiguration, T.EncodingConfiguration == C.EncodingConfiguration { CodableConfiguration(wrappedValue: contains(key) ? try decode(T?.self, forKey: key, configuration: C.decodingConfiguration) : nil) }
}
extension UnkeyedEncodingContainer {
    public mutating func encode<T: EncodableWithConfiguration>(_ t: T, configuration: T.EncodingConfiguration) throws { try t.encode(to: superEncoder(), configuration: configuration) }
    public mutating func encode<T: EncodableWithConfiguration, C: EncodingConfigurationProviding>(_ t: T, configuration: C.Type) throws where T.EncodingConfiguration == C.EncodingConfiguration { try encode(t, configuration: C.encodingConfiguration) }
}
extension UnkeyedDecodingContainer {
    public mutating func decode<T: DecodableWithConfiguration>(_ type: T.Type, configuration: T.DecodingConfiguration) throws -> T { try T(from: superDecoder(), configuration: configuration) }
    public mutating func decodeIfPresent<T: DecodableWithConfiguration>(_ type: T.Type, configuration: T.DecodingConfiguration) throws -> T? { try decodeNil() ? nil : decode(type, configuration: configuration) }
    public mutating func decode<T: DecodableWithConfiguration, C: DecodingConfigurationProviding>(_ type: T.Type, configuration: C.Type) throws -> T where T.DecodingConfiguration == C.DecodingConfiguration { try decode(type, configuration: C.decodingConfiguration) }
    public mutating func decodeIfPresent<T: DecodableWithConfiguration, C: DecodingConfigurationProviding>(_ type: T.Type, configuration: C.Type) throws -> T? where T.DecodingConfiguration == C.DecodingConfiguration { try decodeIfPresent(type, configuration: C.decodingConfiguration) }
}

@propertyWrapper public struct CodableConfiguration<T: CodableWithConfiguration, ConfigurationProvider: DecodingConfigurationProviding & EncodingConfigurationProviding>: Codable where T.DecodingConfiguration == ConfigurationProvider.DecodingConfiguration, T.EncodingConfiguration == ConfigurationProvider.EncodingConfiguration {
    public var wrappedValue: T
    public init(wrappedValue: T) { self.wrappedValue = wrappedValue }
    public init(wrappedValue: T, from configurationProvider: ConfigurationProvider.Type) { self.wrappedValue = wrappedValue }
    public func encode(to encoder: any Encoder) throws { try wrappedValue.encode(to: encoder, configuration: ConfigurationProvider.encodingConfiguration) }
    public init(from decoder: any Decoder) throws { wrappedValue = try T(from: decoder, configuration: ConfigurationProvider.decodingConfiguration) }
}
extension CodableConfiguration: Sendable where T: Sendable {}
extension CodableConfiguration: Equatable where T: Equatable { public static func == (a: Self, b: Self) -> Bool { a.wrappedValue == b.wrappedValue } }
extension CodableConfiguration: Hashable where T: Hashable { public func hash(into h: inout Hasher) { h.combine(wrappedValue) } }

extension Optional: EncodableWithConfiguration where Wrapped: EncodableWithConfiguration {
    public typealias EncodingConfiguration = Wrapped.EncodingConfiguration
    public func encode(to encoder: any Encoder, configuration: Wrapped.EncodingConfiguration) throws {
        if let v = self { return try v.encode(to: encoder, configuration: configuration) }
        var c = encoder.singleValueContainer()
        try c.encodeNil()
    }
}
extension Optional: DecodableWithConfiguration where Wrapped: DecodableWithConfiguration {
    public typealias DecodingConfiguration = Wrapped.DecodingConfiguration
    public init(from decoder: any Decoder, configuration: Wrapped.DecodingConfiguration) throws { self = try decoder.singleValueContainer().decodeNil() ? nil : Wrapped(from: decoder, configuration: configuration) }
}
extension Array: EncodableWithConfiguration where Element: EncodableWithConfiguration {
    public typealias EncodingConfiguration = Element.EncodingConfiguration
    public func encode(to encoder: any Encoder, configuration: Element.EncodingConfiguration) throws {
        var c = encoder.unkeyedContainer()
        for one in self { try c.encode(one, configuration: configuration) }
    }
}
extension Array: DecodableWithConfiguration where Element: DecodableWithConfiguration {
    public typealias DecodingConfiguration = Element.DecodingConfiguration
    public init(from decoder: any Decoder, configuration: Element.DecodingConfiguration) throws {
        self.init()
        var c = try decoder.unkeyedContainer()
        while !c.isAtEnd { append(try c.decode(Element.self, configuration: configuration)) }
    }
}
