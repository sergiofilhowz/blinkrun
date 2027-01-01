@_exported import Foundation

/// A simulator has no advertising identifier: it is all zeros, whatever the person said.
open class ASIdentifierManager: NSObject, @unchecked Sendable {
    private static let one = ASIdentifierManager()
    open class func shared() -> ASIdentifierManager { one }
    open var advertisingIdentifier: UUID { UUID(uuidString: "00000000-0000-0000-0000-000000000000")! }
    open var isAdvertisingTrackingEnabled: Bool { false }
}
