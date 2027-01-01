@frozen enum Optional<Wrapped>: ExpressibleByNilLiteral {
    case none
    case some(Wrapped)
    init(_ value: consuming Wrapped) { self = .some(value) }
    init(nilLiteral: ()) { self = .none }
    @inline(__always) func map<E: Error, U>(_ transform: (Wrapped) throws(E) -> U) throws(E) -> U? {
        switch self {
        case .some(let value): return .some(try transform(value))
        case .none: return .none
        }
    }
    @inline(__always) func flatMap<E: Error, U>(_ transform: (Wrapped) throws(E) -> U?) throws(E) -> U? {
        switch self {
        case .some(let value): return try transform(value)
        case .none: return .none
        }
    }
    mutating func take() -> Wrapped? {
        let kept = self
        self = .none
        return kept
    }
    var unsafelyUnwrapped: Wrapped { return self! }
}

struct _OptionalNilComparisonType: ExpressibleByNilLiteral {
    init(nilLiteral: ()) {}
}

extension Optional: Equatable where Wrapped: Equatable {
    @inline(__always) static func == (lhs: Wrapped?, rhs: Wrapped?) -> Bool {
        switch lhs {
        case .some(let a):
            switch rhs {
            case .some(let b): return a == b
            case .none: return false
            }
        case .none:
            switch rhs {
            case .some: return false
            case .none: return true
            }
        }
    }
    @inline(__always) static func != (lhs: Wrapped?, rhs: Wrapped?) -> Bool { return !(lhs == rhs) }
}
extension Optional: Hashable where Wrapped: Hashable {
    func hash(into hasher: inout Hasher) {
        switch self {
        case .none: hasher._feed(0)
        case .some(let value):
            hasher._feed(1)
            hasher.combine(value)
        }
    }
}
extension Optional {
    @_native("is_nil") static func == (lhs: Wrapped?, rhs: _OptionalNilComparisonType) -> Bool
    @_native("is_some") static func != (lhs: Wrapped?, rhs: _OptionalNilComparisonType) -> Bool
    @inline(__always) static func == (lhs: _OptionalNilComparisonType, rhs: Wrapped?) -> Bool { return rhs == nil }
    @inline(__always) static func != (lhs: _OptionalNilComparisonType, rhs: Wrapped?) -> Bool { return rhs != nil }
    static func ~= (lhs: _OptionalNilComparisonType, rhs: Wrapped?) -> Bool { return rhs == nil }
}
@inline(__always) func ?? <T>(optional: T?, defaultValue: @autoclosure () throws -> T) rethrows -> T {
    switch optional {
    case .some(let value): return value
    case .none: return try defaultValue()
    }
}
@inline(__always) func ?? <T>(optional: T?, defaultValue: @autoclosure () throws -> T?) rethrows -> T? {
    switch optional {
    case .some(let value): return value
    case .none: return try defaultValue()
    }
}
extension Optional: CustomDebugStringConvertible {
    var debugDescription: String {
        switch self {
        case .some(let value): return "Optional(" + String(reflecting: value) + ")"
        case .none: return "nil"
        }
    }
}
extension Optional: Encodable where Wrapped: Encodable {
    func encode(to encoder: any Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .none: try c.encodeNil()
        case .some(let value): try c.encode(value)
        }
    }
}
extension Optional: Decodable where Wrapped: Decodable {
    init(from decoder: any Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .none } else { self = .some(try c.decode(Wrapped.self)) }
    }
}
