import CoreBluetooth
import Foundation
import UIKit

// Things nearby that an app may speak to once somebody has picked them on a sheet of the phone. There is no radio here and nothing
// near, so an app has none, and what would show the sheet isn't ready.

public let ASErrorDomain = "ASErrorDomain"
public struct ASError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("ASError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = ASError; case success = 0, unknown = 1, activationFailed = 100, connectionFailed = 150, discoveryTimeout = 200, extensionNotFound = 300, invalidated = 400, invalidRequest = 450, pickerAlreadyActive = 500, pickerRestricted = 550, userCancelled = 700, userRestricted = 750 }
    public static var errorDomain: String { ASErrorDomain }
    public static let success = Code.success, unknown = Code.unknown, activationFailed = Code.activationFailed, connectionFailed = Code.connectionFailed, discoveryTimeout = Code.discoveryTimeout, extensionNotFound = Code.extensionNotFound, invalidated = Code.invalidated, invalidRequest = Code.invalidRequest, pickerAlreadyActive = Code.pickerAlreadyActive, pickerRestricted = Code.pickerRestricted, userCancelled = Code.userCancelled, userRestricted = Code.userRestricted
}
public struct ASBluetoothCompanyIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: UInt16; public init(_ n: UInt16) { rawValue = n }; public init(rawValue: UInt16) { self.rawValue = rawValue } }
open class ASPropertyCompareString: NSObject, NSCopying, @unchecked Sendable {
    public let string: String, compareOptions: NSString.CompareOptions
    public init(string: String, compareOptions: NSString.CompareOptions = []) { (self.string, self.compareOptions) = (string, compareOptions) }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
/// How the phone would know one of them
open class ASDiscoveryDescriptor: NSObject, NSCopying, @unchecked Sendable {
    @_foreign public enum Range: Int, Sendable { case `default` = 0, immediate = 10 }
    @_foreign public enum WiFiAwareServiceRole: Int, Sendable { case subscriber = 10, publisher = 20 }
    open var bluetoothCompanyIdentifier = ASBluetoothCompanyIdentifier(0), bluetoothManufacturerDataBlob: Data?, bluetoothManufacturerDataMask: Data?, bluetoothServiceDataBlob: Data?, bluetoothServiceDataMask: Data?
    open var bluetoothNameSubstring: String?, bluetoothNameSubstringCompareOptions: NSString.CompareOptions = [], bluetoothServiceUUID: CBUUID?, bluetoothRange = Range.default, ssid: String?, ssidPrefix: String?, supportedOptions: ASAccessory.SupportOptions = []
    open var wifiAwareServiceName: String?, wifiAwareServiceRole = WiFiAwareServiceRole.subscriber, wifiAwareModelNameMatch: ASPropertyCompareString?, wifiAwareVendorNameMatch: ASPropertyCompareString?
    public override init() {}
    open func copy(with zone: NSZone? = nil) -> Any {
        let n = ASDiscoveryDescriptor()
        (n.bluetoothCompanyIdentifier, n.bluetoothManufacturerDataBlob, n.bluetoothManufacturerDataMask, n.bluetoothServiceDataBlob, n.bluetoothServiceDataMask) = (bluetoothCompanyIdentifier, bluetoothManufacturerDataBlob, bluetoothManufacturerDataMask, bluetoothServiceDataBlob, bluetoothServiceDataMask)
        (n.bluetoothNameSubstring, n.bluetoothNameSubstringCompareOptions, n.bluetoothServiceUUID, n.bluetoothRange, n.ssid, n.ssidPrefix, n.supportedOptions) = (bluetoothNameSubstring, bluetoothNameSubstringCompareOptions, bluetoothServiceUUID, bluetoothRange, ssid, ssidPrefix, supportedOptions)
        (n.wifiAwareServiceName, n.wifiAwareServiceRole, n.wifiAwareModelNameMatch, n.wifiAwareVendorNameMatch) = (wifiAwareServiceName, wifiAwareServiceRole, wifiAwareModelNameMatch, wifiAwareVendorNameMatch)
        return n
    }
}
/// Only ever from the phone, once somebody has picked it
open class ASAccessory: NSObject, NSCopying, @unchecked Sendable {
    public typealias WiFiAwarePairedDeviceID = UInt64
    @_foreign public enum AccessoryState: Int, Sendable { case unauthorized = 0, awaitingAuthorization = 10, authorized = 20 }
    public struct RenameOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static var ssid: Self { Self(rawValue: 1) } }
    public struct SupportOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static var bluetoothPairingLE: Self { Self(rawValue: 1 << 1) }; public static var bluetoothTransportBridging: Self { Self(rawValue: 1 << 2) }; public static var bluetoothHID: Self { Self(rawValue: 1 << 3) } }
    override init() {}
    open var state: AccessoryState { .unauthorized }
    open var bluetoothIdentifier: UUID? { nil }
    open var bluetoothTransportBridgingIdentifier: Data? { nil }
    open var displayName: String { "" }
    open var ssid: String? { nil }
    open var descriptor: ASDiscoveryDescriptor { ASDiscoveryDescriptor() }
    open var wifiAwarePairedDeviceID: WiFiAwarePairedDeviceID { 0 }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class ASDiscoveredAccessory: ASAccessory, @unchecked Sendable { open var bluetoothAdvertisementData: [AnyHashable: Any]? { nil }; public var bluetoothRSSI: Int? { nil } }
open class ASAccessorySettings: NSObject, NSCopying, @unchecked Sendable {
    open class var `default`: ASAccessorySettings { ASAccessorySettings() }
    open var ssid: String?, bluetoothTransportBridgingIdentifier: Data?
    public override init() {}
    open func copy(with zone: NSZone? = nil) -> Any { let n = ASAccessorySettings(); (n.ssid, n.bluetoothTransportBridgingIdentifier) = (ssid, bluetoothTransportBridgingIdentifier); return n }
}
open class ASPickerDisplaySettings: NSObject, NSCopying, @unchecked Sendable {
    public struct DiscoveryTimeout: RawRepresentable, Hashable, Sendable { public let rawValue: TimeInterval; public init(rawValue: TimeInterval) { self.rawValue = rawValue }; public static let short = Self(rawValue: 30), medium = Self(rawValue: 60), long = Self(rawValue: 120), unbounded = Self(rawValue: .infinity) }
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static var filterDiscoveryResults: Self { Self(rawValue: 1) } }
    open class var `default`: ASPickerDisplaySettings { ASPickerDisplaySettings() }
    open var discoveryTimeout = DiscoveryTimeout.short, options: Options = []
    public override init() {}
    open func copy(with zone: NSZone? = nil) -> Any { let n = ASPickerDisplaySettings(); (n.discoveryTimeout, n.options) = (discoveryTimeout, options); return n }
}
/// What the sheet would show of one
open class ASPickerDisplayItem: NSObject, @unchecked Sendable {
    public struct SetupOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static var rename: Self { Self(rawValue: 1 << 0) }; public static var confirmAuthorization: Self { Self(rawValue: 1 << 1) }; public static var finishInApp: Self { Self(rawValue: 1 << 2) } }
    public let name: String, productImage: UIImage, descriptor: ASDiscoveryDescriptor
    open var renameOptions: ASAccessory.RenameOptions = [], setupOptions: SetupOptions = []
    public init(name: String, productImage: UIImage, descriptor: ASDiscoveryDescriptor) { (self.name, self.productImage, self.descriptor) = (name, productImage, descriptor.copy() as! ASDiscoveryDescriptor) }
}
open class ASDiscoveredDisplayItem: ASPickerDisplayItem, @unchecked Sendable { public init(name: String, productImage: UIImage, accessory: ASDiscoveredAccessory) { super.init(name: name, productImage: productImage, descriptor: accessory.descriptor) } }
open class ASMigrationDisplayItem: ASPickerDisplayItem, @unchecked Sendable { open var peripheralIdentifier: UUID?, hotspotSSID: String?, wifiAwarePairedDeviceID: ASAccessory.WiFiAwarePairedDeviceID = 0 }
@_foreign public enum ASAccessoryEventType: Int, Sendable { case unknown = 0, activated = 10, invalidated = 11, migrationComplete = 20, accessoryAdded = 30, accessoryRemoved = 31, accessoryChanged = 32, accessoryDiscovered = 33, pickerDidPresent = 40, pickerDidDismiss = 50, pickerSetupBridging = 60, pickerSetupFailed = 70, pickerSetupPairing = 80, pickerSetupRename = 90 }
open class ASAccessoryEvent: NSObject, NSCopying, @unchecked Sendable {
    public let eventType: ASAccessoryEventType, accessory: ASAccessory? = nil, error: (any Error)?
    init(_ t: ASAccessoryEventType, _ e: (any Error)? = nil) { (eventType, error) = (t, e) }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class ASAccessorySession: NSObject, @unchecked Sendable {
    private var hears: ((ASAccessoryEvent) -> Void)?, on: DispatchQueue?, over = false
    open var pickerDisplaySettings: ASPickerDisplaySettings?
    public override init() {}
    private func tell(_ t: ASAccessoryEventType) { if let hears { on?.async { hears(ASAccessoryEvent(t)) } } }
    open func activate(on q: DispatchQueue, eventHandler f: @escaping (ASAccessoryEvent) -> Void) { if over || hears != nil { return }; (on, hears) = (q, f); tell(.activated) }
    open func invalidate() { if over { return }; over = true; tell(.invalidated); (hears, on) = (nil, nil) }
    /// What was picked before: nothing ever was.
    open var accessories: [ASAccessory] { [] }
    private func asks() -> Never { unready("picking something nearby on a sheet of the phone") }
    open func showPicker(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
    open func showPicker(for: [ASPickerDisplayItem], completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
    open func showPicker() async throws { asks() }
    open func showPicker(for: [ASPickerDisplayItem]) async throws { asks() }
    open func updatePicker(showing: [ASDiscoveredDisplayItem], completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
    open func finishPickerDiscovery(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
    open func finishAuthorization(for: ASAccessory, settings: ASAccessorySettings, completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
    open func failAuthorization(for: ASAccessory, completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
    open func updateAuthorization(for: ASAccessory, descriptor: ASDiscoveryDescriptor, completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
    open func removeAccessory(_ a: ASAccessory, completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
    open func renameAccessory(_ a: ASAccessory, options: ASAccessory.RenameOptions = [], completionHandler: @escaping @Sendable ((any Error)?) -> Void) { asks() }
}
