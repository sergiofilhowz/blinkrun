@_exported import Foundation

// Things on a cable or in the air that talk with an app. None is ever connected here.

public let EAConnectionIDNone = 0, EAAccessoryKey = "EAAccessoryKey", EAAccessorySelectedKey = "EAAccessorySelectedKey", EABluetoothAccessoryPickerErrorDomain = "EABluetoothAccessoryPickerErrorDomain"
extension Notification.Name { public static let EAAccessoryDidConnect = Self("EAAccessoryDidConnectNotification"), EAAccessoryDidDisconnect = Self("EAAccessoryDidDisconnectNotification") }
public struct EABluetoothAccessoryPickerError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { EABluetoothAccessoryPickerErrorDomain }
    @_foreign("EABluetoothAccessoryPickerErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = EABluetoothAccessoryPickerError; case alreadyConnected, resultNotFound, resultCancelled, resultFailed }
}
public protocol EAAccessoryDelegate: NSObjectProtocol { func accessoryDidDisconnect(_ a: EAAccessory) }
extension EAAccessoryDelegate { public func accessoryDidDisconnect(_ a: EAAccessory) {} }
open class EAAccessory: NSObject, @unchecked Sendable {
    public let isConnected = false, connectionID = EAConnectionIDNone, manufacturer = "", name = "", modelNumber = "", serialNumber = "", firmwareRevision = "", hardwareRevision = "", dockType = "", protocolStrings: [String] = []
    open weak var delegate: (any EAAccessoryDelegate)?
    override init() {}
}
open class EASession: NSObject, @unchecked Sendable { public let accessory: EAAccessory?, protocolString: String?, inputStream: InputStream? = nil, outputStream: OutputStream? = nil; public init?(accessory a: EAAccessory, forProtocol p: String) { return nil } }
open class EAAccessoryManager: NSObject, @unchecked Sendable {
    private static let only = EAAccessoryManager()
    private override init() {}
    open class func shared() -> EAAccessoryManager { only }
    open var connectedAccessories: [EAAccessory] { [] }
    open func registerForLocalNotifications() {}
    open func unregisterForLocalNotifications() {}
    open func showBluetoothAccessoryPicker(withNameFilter p: NSPredicate?, completion f: (((any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(EABluetoothAccessoryPickerError(.resultCancelled)) } }
    open func showBluetoothAccessoryPicker(withNameFilter p: NSPredicate?) async throws { throw EABluetoothAccessoryPickerError(.resultCancelled) }
}
@_foreign public enum EAWiFiUnconfiguredAccessoryBrowserState: Int, Sendable { case wiFiUnavailable, stopped, searching, configuring }
@_foreign public enum EAWiFiUnconfiguredAccessoryConfigurationStatus: Int, Sendable { case success, userCancelledConfiguration, failed }
open class EAWiFiUnconfiguredAccessory: NSObject, @unchecked Sendable { public let name = "", manufacturer = "", model = "", ssid = "", macAddress = ""; override init() {} }
