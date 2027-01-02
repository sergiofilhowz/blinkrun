@_exported import Foundation
@_spi(Modules) import Foundation

extension NSUserActivity {
    public enum TypedPayloadError: Error { case invalidContent, encodingError }
    /// What an activity carries, as a value of the app's own: its members by their names, in place of all that was there.
    public func setTypedPayload<T: Codable>(_ payload: T) throws {
        guard let all = try _dictionary(of: payload) else { throw TypedPayloadError.encodingError }
        userInfo = all
    }
    public func typedPayload<T: Codable>(_ type: T.Type) throws -> T { try _value(type, in: userInfo ?? [:]) }
}
