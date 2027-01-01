@_exported import Foundation

// Things close by over Bluetooth. A simulator has none of it: every manager says `unsupported`, and nothing is ever found.

public let CBErrorDomain = "CBErrorDomain", CBATTErrorDomain = "CBATTErrorDomain"
public struct CBError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CBError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CBError; case unknown, invalidParameters, invalidHandle, notConnected, outOfSpace, operationCancelled, connectionTimeout, peripheralDisconnected, uuidNotAllowed, alreadyAdvertising, connectionFailed, connectionLimitReached, unkownDevice, operationNotSupported, peerRemovedPairingInformation, encryptionTimedOut, tooManyLEPairedDevices, leGattExceededBackgroundNotificationLimit, leGattNearBackgroundNotificationLimit }
    public static var errorDomain: String { CBErrorDomain }
}
public struct CBATTError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CBATTError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CBATTError; case success, invalidHandle, readNotPermitted, writeNotPermitted, invalidPdu, insufficientAuthentication, requestNotSupported, invalidOffset, insufficientAuthorization, prepareQueueFull, attributeNotFound, attributeNotLong, insufficientEncryptionKeySize, invalidAttributeValueLength, unlikelyError, insufficientEncryption, unsupportedGroupType, insufficientResources }
    public static var errorDomain: String { CBATTErrorDomain }
}
@_foreign("CBManagerState") public enum CBManagerState: Int, Sendable { case unknown, resetting, unsupported, unauthorized, poweredOff, poweredOn }
@_foreign("CBManagerAuthorization") public enum CBManagerAuthorization: Int, Sendable { case notDetermined, restricted, denied, allowedAlways }
@_foreign("CBPeripheralState") public enum CBPeripheralState: Int, Sendable { case disconnected, connecting, connected, disconnecting }
@_foreign("CBConnectionEvent") public enum CBConnectionEvent: Int, Sendable { case peerDisconnected, peerConnected }
@_foreign("CBCharacteristicWriteType") public enum CBCharacteristicWriteType: Int, Sendable { case withResponse, withoutResponse }
@_foreign("CBPeripheralManagerConnectionLatency") public enum CBPeripheralManagerConnectionLatency: Int, Sendable { case low, medium, high }
@_foreign("CBCharacteristicProperties") public struct CBCharacteristicProperties: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let broadcast = Self(rawValue: 1), read = Self(rawValue: 2), writeWithoutResponse = Self(rawValue: 4), write = Self(rawValue: 8), notify = Self(rawValue: 16), indicate = Self(rawValue: 32), authenticatedSignedWrites = Self(rawValue: 64), extendedProperties = Self(rawValue: 128), notifyEncryptionRequired = Self(rawValue: 256), indicateEncryptionRequired = Self(rawValue: 512) }
@_foreign("CBAttributePermissions") public struct CBAttributePermissions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let readable = Self(rawValue: 1), writeable = Self(rawValue: 2), readEncryptionRequired = Self(rawValue: 4), writeEncryptionRequired = Self(rawValue: 8) }
public let CBCentralManagerScanOptionAllowDuplicatesKey = "kCBScanOptionAllowDuplicates", CBCentralManagerScanOptionSolicitedServiceUUIDsKey = "kCBScanOptionSolicitedServiceUUIDs", CBCentralManagerOptionShowPowerAlertKey = "kCBInitOptionShowPowerAlert", CBCentralManagerOptionRestoreIdentifierKey = "kCBInitOptionRestoreIdentifier", CBCentralManagerRestoredStatePeripheralsKey = "kCBRestoredPeripherals", CBCentralManagerRestoredStateScanServicesKey = "kCBRestoredScanServices", CBConnectPeripheralOptionNotifyOnConnectionKey = "kCBConnectOptionNotifyOnConnection", CBConnectPeripheralOptionNotifyOnDisconnectionKey = "kCBConnectOptionNotifyOnDisconnection", CBConnectPeripheralOptionNotifyOnNotificationKey = "kCBConnectOptionNotifyOnNotification", CBPeripheralManagerOptionShowPowerAlertKey = "kCBInitOptionShowPowerAlert", CBPeripheralManagerOptionRestoreIdentifierKey = "kCBInitOptionRestoreIdentifier"
public let CBAdvertisementDataLocalNameKey = "kCBAdvDataLocalName", CBAdvertisementDataTxPowerLevelKey = "kCBAdvDataTxPowerLevel", CBAdvertisementDataServiceUUIDsKey = "kCBAdvDataServiceUUIDs", CBAdvertisementDataServiceDataKey = "kCBAdvDataServiceData", CBAdvertisementDataManufacturerDataKey = "kCBAdvDataManufacturerData", CBAdvertisementDataOverflowServiceUUIDsKey = "kCBAdvDataHashedServiceUUIDs", CBAdvertisementDataIsConnectable = "kCBAdvDataIsConnectable", CBAdvertisementDataSolicitedServiceUUIDsKey = "kCBAdvDataSolicitedServiceUUIDs"
public let CBUUIDCharacteristicExtendedPropertiesString = "2900", CBUUIDCharacteristicUserDescriptionString = "2901", CBUUIDClientCharacteristicConfigurationString = "2902", CBUUIDServerCharacteristicConfigurationString = "2903", CBUUIDCharacteristicFormatString = "2904", CBUUIDCharacteristicAggregateFormatString = "2905", CBUUIDL2CAPPSMCharacteristicString = "ABDD3056-28FA-441D-A470-55A75A52553A"

/// Of two, four or sixteen bytes. A short one is the same as the long one that it stands for.
open class CBUUID: NSObject, NSCopying, @unchecked Sendable {
    public let data: Data
    public init(data: Data) { precondition([2, 4, 16].contains(data.count), "*** Terminating app due to uncaught exception 'NSInternalInconsistencyException', reason: 'Data \(data as NSData) does not represent a valid UUID'"); self.data = Data(data) }
    public convenience init(string: String) {
        let hex = string.filter { $0 != "-" }, isLong = string.count == 36 && string.enumerated().allSatisfy { ($0.element == "-") == [8, 13, 18, 23].contains($0.offset) }
        precondition((string.count == 4 || string.count == 8 || isLong) && hex.allSatisfy(\.isHexDigit), "*** Terminating app due to uncaught exception 'NSInternalInconsistencyException', reason: 'String \(string) does not represent a valid UUID'")
        let all = Array(hex)
        self.init(data: Data(stride(from: 0, to: all.count, by: 2).map { UInt8(String(all[$0...$0 + 1]), radix: 16)! }))
    }
    public convenience init(nsuuid: UUID) { self.init(data: withUnsafeBytes(of: nsuuid.uuid) { Data($0) }) }
    public convenience init(cfuuid: CFUUID) { self.init(string: CFUUIDCreateString(nil, cfuuid)! as String) }
    private static let base: [UInt8] = [0, 0, 0x10, 0, 0x80, 0, 0, 0x80, 0x5F, 0x9B, 0x34, 0xFB]
    private var long: [UInt8] { data.count == 16 ? Array(data) : [UInt8](repeating: 0, count: 4 - data.count) + data + Self.base }
    open var uuidString: String {
        let h = data.map { $0 < 16 ? "0" + String($0, radix: 16, uppercase: true) : String($0, radix: 16, uppercase: true) }
        if h.count < 16 { return h.joined() }
        return [h[0..<4], h[4..<6], h[6..<8], h[8..<10], h[10..<16]].map { $0.joined() }.joined(separator: "-")
    }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? CBUUID)?.long == long }
    open override var hash: Int { long.hashValue }
    /// Some of two bytes have a name, and by far not all of Bluetooth's own.
    open override var description: String { ["1800": "Generic Access Profile", "1801": "Generic Attribute Profile", "180A": "Device Information", "180D": "Heart Rate", "180F": "Battery", "2A19": "Battery Level", "2A29": "Manufacturer Name String", "2A00": "Device Name", "2A24": "Model Number String", "2900": "Characteristic Extended Properties", "2901": "Characteristic User Description", "2902": "Client Characteristic Configuration", "2903": "Server Characteristic Configuration"][uuidString] ?? uuidString }
}
open class CBAttribute: NSObject, @unchecked Sendable { public let uuid: CBUUID; init(_ u: CBUUID) { uuid = u } }
open class CBDescriptor: CBAttribute, @unchecked Sendable { open internal(set) weak var characteristic: CBCharacteristic?; open var value: Any? { nil } }
open class CBCharacteristic: CBAttribute, @unchecked Sendable { open internal(set) weak var service: CBService?; open var properties: CBCharacteristicProperties { [] }; open var value: Data? { nil }; open var descriptors: [CBDescriptor]? { nil }; open var isNotifying: Bool { false } }
open class CBService: CBAttribute, @unchecked Sendable { open internal(set) weak var peripheral: CBPeripheral?; open var isPrimary: Bool { true }; open var includedServices: [CBService]? { nil }; open var characteristics: [CBCharacteristic]? { nil } }
open class CBMutableDescriptor: CBDescriptor, @unchecked Sendable { private let own: Any?; public init(type: CBUUID, value: Any?) { own = value; super.init(type) }; open override var value: Any? { own } }
open class CBMutableCharacteristic: CBCharacteristic, @unchecked Sendable {
    private var how: CBCharacteristicProperties, what: Data?, all: [CBDescriptor]?
    open var permissions: CBAttributePermissions
    public init(type: CBUUID, properties: CBCharacteristicProperties, value: Data?, permissions: CBAttributePermissions) { (how, what, self.permissions) = (properties, value, permissions); super.init(type) }
    open var subscribedCentrals: [CBCentral]? { nil }
    open override var properties: CBCharacteristicProperties { get { how } set { how = newValue } }
    open override var value: Data? { get { what } set { what = newValue } }
    open override var descriptors: [CBDescriptor]? { get { all } set { all = newValue } }
}
open class CBMutableService: CBService, @unchecked Sendable {
    private var first: Bool, all: [CBCharacteristic]?, more: [CBService]?
    public init(type: CBUUID, primary: Bool) { first = primary; super.init(type) }
    open override var isPrimary: Bool { get { first } set { first = newValue } }
    open override var includedServices: [CBService]? { get { more } set { more = newValue } }
    open override var characteristics: [CBCharacteristic]? { get { all } set { all = newValue; newValue?.forEach { $0.service = self } } }
}
open class CBPeer: NSObject, @unchecked Sendable { open var identifier: UUID { UUID() }; override init() {} }
open class CBCentral: CBPeer, @unchecked Sendable { open var maximumUpdateValueLength: Int { 182 } }
open class CBL2CAPChannel: NSObject, @unchecked Sendable { open var peer: CBPeer! { nil }; open var inputStream: InputStream! { nil }; open var outputStream: OutputStream! { nil }; open var psm: UInt16 { 0 }; override init() {} }
public typealias CBL2CAPPSM = UInt16
public protocol CBPeripheralDelegate: NSObjectProtocol {
    func peripheralDidUpdateName(_ p: CBPeripheral)
    func peripheral(_ p: CBPeripheral, didModifyServices: [CBService])
    func peripheral(_ p: CBPeripheral, didReadRSSI: NSNumber, error: (any Error)?)
    func peripheral(_ p: CBPeripheral, didDiscoverServices: (any Error)?)
    func peripheral(_ p: CBPeripheral, didDiscoverIncludedServicesFor: CBService, error: (any Error)?)
    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor: CBService, error: (any Error)?)
    func peripheral(_ p: CBPeripheral, didUpdateValueFor: CBCharacteristic, error: (any Error)?)
    func peripheral(_ p: CBPeripheral, didWriteValueFor: CBCharacteristic, error: (any Error)?)
    func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor: CBCharacteristic, error: (any Error)?)
    func peripheral(_ p: CBPeripheral, didDiscoverDescriptorsFor: CBCharacteristic, error: (any Error)?)
    func peripheral(_ p: CBPeripheral, didUpdateValueFor: CBDescriptor, error: (any Error)?)
    func peripheral(_ p: CBPeripheral, didWriteValueFor: CBDescriptor, error: (any Error)?)
    func peripheralIsReady(toSendWriteWithoutResponse p: CBPeripheral)
    func peripheral(_ p: CBPeripheral, didOpen: CBL2CAPChannel?, error: (any Error)?)
}
extension CBPeripheralDelegate {
    public func peripheralDidUpdateName(_ p: CBPeripheral) {}
    public func peripheral(_ p: CBPeripheral, didModifyServices: [CBService]) {}
    public func peripheral(_ p: CBPeripheral, didReadRSSI: NSNumber, error: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didDiscoverServices: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didDiscoverIncludedServicesFor: CBService, error: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor: CBService, error: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didUpdateValueFor: CBCharacteristic, error: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didWriteValueFor: CBCharacteristic, error: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor: CBCharacteristic, error: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didDiscoverDescriptorsFor: CBCharacteristic, error: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didUpdateValueFor: CBDescriptor, error: (any Error)?) {}
    public func peripheral(_ p: CBPeripheral, didWriteValueFor: CBDescriptor, error: (any Error)?) {}
    public func peripheralIsReady(toSendWriteWithoutResponse p: CBPeripheral) {}
    public func peripheral(_ p: CBPeripheral, didOpen: CBL2CAPChannel?, error: (any Error)?) {}
}
/// Nobody finds one, so none is ever made.
open class CBPeripheral: CBPeer, @unchecked Sendable {
    open weak var delegate: (any CBPeripheralDelegate)?
    open var name: String? { nil }
    open var state: CBPeripheralState { .disconnected }
    open var services: [CBService]? { nil }
    open var canSendWriteWithoutResponse: Bool { false }
    open var ancsAuthorized: Bool { false }
    open func readRSSI() {}
    open func discoverServices(_ s: [CBUUID]?) {}
    open func discoverIncludedServices(_ i: [CBUUID]?, for: CBService) {}
    open func discoverCharacteristics(_ c: [CBUUID]?, for: CBService) {}
    open func discoverDescriptors(for c: CBCharacteristic) {}
    open func readValue(for c: CBCharacteristic) {}
    open func readValue(for d: CBDescriptor) {}
    open func maximumWriteValueLength(for t: CBCharacteristicWriteType) -> Int { t == .withResponse ? 512 : 182 }
    open func writeValue(_ d: Data, for c: CBCharacteristic, type: CBCharacteristicWriteType) {}
    open func writeValue(_ v: Data, for d: CBDescriptor) {}
    open func setNotifyValue(_ on: Bool, for c: CBCharacteristic) {}
    open func openL2CAPChannel(_ p: CBL2CAPPSM) {}
}
open class CBManager: NSObject, @unchecked Sendable {
    open internal(set) var state = CBManagerState.unknown
    open class var authorization: CBManagerAuthorization { .allowedAlways }
    open var authorization: CBManagerAuthorization { .allowedAlways }
    override init() {}
    fileprivate func open(_ q: DispatchQueue?, _ told: @escaping () -> Void) { (q ?? .main).async { self.state = .unsupported; told() } }
}
public protocol CBCentralManagerDelegate: NSObjectProtocol {
    func centralManagerDidUpdateState(_ c: CBCentralManager)
    func centralManager(_ c: CBCentralManager, willRestoreState: [String: Any])
    func centralManager(_ c: CBCentralManager, didDiscover: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber)
    func centralManager(_ c: CBCentralManager, didConnect: CBPeripheral)
    func centralManager(_ c: CBCentralManager, didFailToConnect: CBPeripheral, error: (any Error)?)
    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral: CBPeripheral, error: (any Error)?)
}
extension CBCentralManagerDelegate {
    public func centralManager(_ c: CBCentralManager, willRestoreState: [String: Any]) {}
    public func centralManager(_ c: CBCentralManager, didDiscover: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {}
    public func centralManager(_ c: CBCentralManager, didConnect: CBPeripheral) {}
    public func centralManager(_ c: CBCentralManager, didFailToConnect: CBPeripheral, error: (any Error)?) {}
    public func centralManager(_ c: CBCentralManager, didDisconnectPeripheral: CBPeripheral, error: (any Error)?) {}
}
private func misuse(_ m: CBManager) { fputs("API MISUSE: \(m) can only accept this command while in the powered on state\n", stderr) }
open class CBCentralManager: CBManager, @unchecked Sendable {
    public struct Feature: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let extendedScanAndConnect = Self(rawValue: 1) }
    open class func supports(_ f: Feature) -> Bool { false }
    open weak var delegate: (any CBCentralManagerDelegate)?
    public override convenience init() { self.init(delegate: nil, queue: nil, options: nil) }
    public convenience init(delegate: (any CBCentralManagerDelegate)?, queue: DispatchQueue?) { self.init(delegate: delegate, queue: queue, options: nil) }
    public init(delegate: (any CBCentralManagerDelegate)?, queue: DispatchQueue?, options: [String: Any]? = nil) { self.delegate = delegate; super.init(); open(queue) { [weak self] in if let self { self.delegate?.centralManagerDidUpdateState(self) } } }
    open var isScanning: Bool { false }
    open func retrievePeripherals(withIdentifiers: [UUID]) -> [CBPeripheral] { [] }
    open func retrieveConnectedPeripherals(withServices: [CBUUID]) -> [CBPeripheral] { [] }
    open func scanForPeripherals(withServices: [CBUUID]?, options: [String: Any]? = nil) { misuse(self) }
    open func stopScan() { misuse(self) }
    open func connect(_ p: CBPeripheral, options: [String: Any]? = nil) { misuse(self) }
    open func cancelPeripheralConnection(_ p: CBPeripheral) { misuse(self) }
}
open class CBATTRequest: NSObject, @unchecked Sendable { open var central: CBCentral { CBCentral() }; open var characteristic: CBCharacteristic { unready("a request that nobody made") }; open var offset: Int { 0 }; open var value: Data?; override init() {} }
public protocol CBPeripheralManagerDelegate: NSObjectProtocol {
    func peripheralManagerDidUpdateState(_ p: CBPeripheralManager)
    func peripheralManager(_ p: CBPeripheralManager, willRestoreState: [String: Any])
    func peripheralManagerDidStartAdvertising(_ p: CBPeripheralManager, error: (any Error)?)
    func peripheralManager(_ p: CBPeripheralManager, didAdd: CBService, error: (any Error)?)
    func peripheralManager(_ p: CBPeripheralManager, central: CBCentral, didSubscribeTo: CBCharacteristic)
    func peripheralManager(_ p: CBPeripheralManager, central: CBCentral, didUnsubscribeFrom: CBCharacteristic)
    func peripheralManager(_ p: CBPeripheralManager, didReceiveRead: CBATTRequest)
    func peripheralManager(_ p: CBPeripheralManager, didReceiveWrite: [CBATTRequest])
    func peripheralManagerIsReady(toUpdateSubscribers p: CBPeripheralManager)
}
extension CBPeripheralManagerDelegate {
    public func peripheralManager(_ p: CBPeripheralManager, willRestoreState: [String: Any]) {}
    public func peripheralManagerDidStartAdvertising(_ p: CBPeripheralManager, error: (any Error)?) {}
    public func peripheralManager(_ p: CBPeripheralManager, didAdd: CBService, error: (any Error)?) {}
    public func peripheralManager(_ p: CBPeripheralManager, central: CBCentral, didSubscribeTo: CBCharacteristic) {}
    public func peripheralManager(_ p: CBPeripheralManager, central: CBCentral, didUnsubscribeFrom: CBCharacteristic) {}
    public func peripheralManager(_ p: CBPeripheralManager, didReceiveRead: CBATTRequest) {}
    public func peripheralManager(_ p: CBPeripheralManager, didReceiveWrite: [CBATTRequest]) {}
    public func peripheralManagerIsReady(toUpdateSubscribers p: CBPeripheralManager) {}
}
open class CBPeripheralManager: CBManager, @unchecked Sendable {
    open weak var delegate: (any CBPeripheralManagerDelegate)?
    public override convenience init() { self.init(delegate: nil, queue: nil, options: nil) }
    public convenience init(delegate: (any CBPeripheralManagerDelegate)?, queue: DispatchQueue?) { self.init(delegate: delegate, queue: queue, options: nil) }
    public init(delegate: (any CBPeripheralManagerDelegate)?, queue: DispatchQueue?, options: [String: Any]? = nil) { self.delegate = delegate; super.init(); open(queue) { [weak self] in if let self { self.delegate?.peripheralManagerDidUpdateState(self) } } }
    open var isAdvertising: Bool { false }
    open func startAdvertising(_ d: [String: Any]?) { misuse(self) }
    open func stopAdvertising() {}
    open func setDesiredConnectionLatency(_ l: CBPeripheralManagerConnectionLatency, for: CBCentral) {}
    open func add(_ s: CBMutableService) { misuse(self) }
    open func remove(_ s: CBMutableService) {}
    open func removeAllServices() {}
    open func respond(to: CBATTRequest, withResult: CBATTError.Code) {}
    open func updateValue(_ v: Data, for: CBMutableCharacteristic, onSubscribedCentrals: [CBCentral]?) -> Bool { false }
    open func publishL2CAPChannel(withEncryption: Bool) { misuse(self) }
    open func unpublishL2CAPChannel(_ p: CBL2CAPPSM) {}
}
