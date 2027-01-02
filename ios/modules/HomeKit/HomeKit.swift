@_exported import Foundation

// A house with its rooms and its things. Once somebody has allowed it there are houses, rooms and scenes that an app makes itself, as in a simulator; there are no things in them, for none could be found.

public let HMErrorDomain = "HMErrorDomain"
public struct HMError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { HMErrorDomain }
    @_foreign("HMErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = HMError; case alreadyExists = 1, notFound, invalidParameter, accessoryNotReachable, readOnlyCharacteristic, writeOnlyCharacteristic, notificationNotSupported, operationTimedOut, accessoryPoweredOff, accessDenied, objectAssociatedToAnotherHome, objectNotAssociatedToAnyHome, objectAlreadyAssociatedToHome, accessoryIsBusy, operationInProgress, accessoryOutOfResources, insufficientPrivileges, accessoryPairingFailed, invalidDataFormatSpecified, nilParameter, unconfiguredParameter, invalidClass, operationCancelled, roomForHomeCannotBeInZone, noActionsInActionSet, noRegisteredActionSets, missingParameter, fireDateInPast, roomForHomeCannotBeUpdated, actionInAnotherActionSet, objectWithSimilarNameExistsInHome, homeWithSimilarNameExists, renameWithSimilarName, cannotRemoveNonBridgeAccessory, nameContainsProhibitedCharacters, nameDoesNotStartWithValidCharacters, userIDNotEmailAddress, userDeclinedAddingUser, userDeclinedRemovingUser, userDeclinedInvite, userManagementFailed, recurrenceTooSmall, invalidValueType, valueLowerThanMinimum, valueHigherThanMaximum, stringLongerThanMaximum, homeAccessNotAuthorized, operationNotSupported, maximumObjectLimitReached }
}
public struct HMHomeManagerAuthorizationStatus: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let determined = Self(rawValue: 1), restricted = Self(rawValue: 2), authorized = Self(rawValue: 4) }
public typealias HMFails = ((any Error)?) -> Void
private func said(_ f: @escaping HMFails, _ e: HMError.Code? = nil) { DispatchQueue.main.async { f(e.map { HMError($0) }) } }
@objc public protocol HMHomeManagerDelegate: NSObjectProtocol {
    @objc optional func homeManagerDidUpdateHomes(_ m: HMHomeManager)
    @objc optional func homeManagerDidUpdatePrimaryHome(_ m: HMHomeManager)
    @objc optional func homeManager(_ m: HMHomeManager, didAdd h: HMHome)
    @objc optional func homeManager(_ m: HMHomeManager, didRemove h: HMHome)
    @objc optional func homeManager(_ m: HMHomeManager, didUpdate s: HMHomeManagerAuthorizationStatus)
}
open class HMHomeManager: NSObject, @unchecked Sendable {
    open weak var delegate: (any HMHomeManagerDelegate)?
    nonisolated(unsafe) private static var kept: [HMHome] = []
    open var homes: [HMHome] { authorizationStatus.contains(.authorized) ? Self.kept : [] }
    open var primaryHome: HMHome? { homes.first { $0.isPrimary } }
    open var authorizationStatus: HMHomeManagerAuthorizationStatus { switch _Permissions.status("home") { case .undetermined: []; case .denied: .determined; case .granted: [.determined, .authorized] } }
    public override init() {
        super.init()
        _Permissions.ask("home", "Would Like to Access Your Home Data", reason: "NSHomeKitUsageDescription", otherwise: true) { [weak self] _ in DispatchQueue.main.async { guard let self else { return }; self.delegate?.homeManager?(self, didUpdate: self.authorizationStatus); self.delegate?.homeManagerDidUpdateHomes?(self) } }
    }
    open func addHome(withName n: String, completionHandler f: @escaping (HMHome?, (any Error)?) -> Void) {
        let wrong: HMError.Code? = !authorizationStatus.contains(.authorized) ? .homeAccessNotAuthorized : Self.kept.contains { $0.name == n } ? .homeWithSimilarNameExists : nil
        let h = wrong == nil ? HMHome(n, isPrimary: Self.kept.isEmpty) : nil
        if let h { Self.kept.append(h) }
        DispatchQueue.main.async { f(h, wrong.map { HMError($0) }) }
    }
    open func addHome(named n: String) async throws -> HMHome { try await withCheckedThrowingContinuation { c in addHome(withName: n) { h, e in if let h { c.resume(returning: h) } else { c.resume(throwing: e!) } } } }
    open func removeHome(_ h: HMHome, completionHandler f: @escaping HMFails) { guard let i = Self.kept.firstIndex(where: { $0 === h }) else { return said(f, .notFound) }; Self.kept.remove(at: i); said(f) }
    open func updatePrimaryHome(_ h: HMHome, completionHandler f: @escaping HMFails) { for o in Self.kept { o.isPrimary = o === h }; said(f) }
}
@objc public protocol HMHomeDelegate: NSObjectProtocol {
    @objc optional func homeDidUpdateName(_ h: HMHome)
    @objc optional func home(_ h: HMHome, didAdd a: HMAccessory)
    @objc optional func home(_ h: HMHome, didRemove a: HMAccessory)
    @objc optional func home(_ h: HMHome, didAdd r: HMRoom)
    @objc optional func home(_ h: HMHome, didRemove r: HMRoom)
}
public let HMActionSetTypeWakeUp = "HMActionSetTypeWakeUp", HMActionSetTypeSleep = "HMActionSetTypeSleep", HMActionSetTypeHomeDeparture = "HMActionSetTypeHomeDeparture", HMActionSetTypeHomeArrival = "HMActionSetTypeHomeArrival", HMActionSetTypeUserDefined = "HMActionSetTypeUserDefined", HMActionSetTypeTriggerOwned = "HMActionSetTypeTriggerOwned"
open class HMHome: NSObject, @unchecked Sendable {
    public let uniqueIdentifier = UUID()
    open weak var delegate: (any HMHomeDelegate)?
    public fileprivate(set) var name: String, isPrimary: Bool
    public private(set) var rooms: [HMRoom] = [], zones: [HMZone] = [], serviceGroups: [HMServiceGroup] = [], triggers: [HMTrigger] = []
    public private(set) lazy var actionSets = [HMActionSet("Good Morning", HMActionSetTypeWakeUp), HMActionSet("Good Night", HMActionSetTypeSleep), HMActionSet("I’m Home", HMActionSetTypeHomeArrival), HMActionSet("Leave Home", HMActionSetTypeHomeDeparture)]
    public let accessories: [HMAccessory] = [], residentCapable = false, currentUser = HMUser()
    private lazy var whole = HMRoom(name)
    init(_ n: String, isPrimary p: Bool) { (name, isPrimary) = (n, p) }
    open func roomForEntireHome() -> HMRoom { whole }
    open func updateName(_ n: String, completionHandler f: @escaping HMFails) { name = n; said(f) }
    open func addRoom(withName n: String, completionHandler f: @escaping (HMRoom?, (any Error)?) -> Void) { if rooms.contains(where: { $0.name == n }) { DispatchQueue.main.async { f(nil, HMError(.objectWithSimilarNameExistsInHome)) } } else { let r = HMRoom(n); rooms.append(r); DispatchQueue.main.async { f(r, nil) } } }
    open func removeRoom(_ r: HMRoom, completionHandler f: @escaping HMFails) { guard let i = rooms.firstIndex(where: { $0 === r }) else { return said(f, .notFound) }; rooms.remove(at: i); said(f) }
    open func addZone(withName n: String, completionHandler f: @escaping (HMZone?, (any Error)?) -> Void) { let z = HMZone(n); zones.append(z); DispatchQueue.main.async { f(z, nil) } }
    open func removeZone(_ z: HMZone, completionHandler f: @escaping HMFails) { zones.removeAll { $0 === z }; said(f) }
    open func addActionSet(withName n: String, completionHandler f: @escaping (HMActionSet?, (any Error)?) -> Void) { let s = HMActionSet(n, HMActionSetTypeUserDefined); actionSets.append(s); DispatchQueue.main.async { f(s, nil) } }
    open func removeActionSet(_ s: HMActionSet, completionHandler f: @escaping HMFails) { actionSets.removeAll { $0 === s }; said(f) }
    open func executeActionSet(_ s: HMActionSet, completionHandler f: @escaping HMFails) { said(f, .noActionsInActionSet) }
    open func addServiceGroup(withName n: String, completionHandler f: @escaping (HMServiceGroup?, (any Error)?) -> Void) { let g = HMServiceGroup(n); serviceGroups.append(g); DispatchQueue.main.async { f(g, nil) } }
    open func servicesWithTypes(_ t: [String]) -> [HMService]? { nil }
    open func addAndSetupAccessories(completionHandler f: @escaping HMFails) { _noted("there are no things of HomeKit that could be added"); said(f, .operationCancelled) }
    open func addAccessory(_ a: HMAccessory, completionHandler f: @escaping HMFails) { said(f, .accessoryNotReachable) }
    open func removeAccessory(_ a: HMAccessory, completionHandler f: @escaping HMFails) { said(f, .notFound) }
    open func assignAccessory(_ a: HMAccessory, to r: HMRoom, completionHandler f: @escaping HMFails) { said(f, .notFound) }
}
open class HMUser: NSObject, @unchecked Sendable { public let uniqueIdentifier = UUID(), name = ""; override init() {} }
open class HMRoom: NSObject, @unchecked Sendable { public let uniqueIdentifier = UUID(); public private(set) var name: String; public let accessories: [HMAccessory] = []; init(_ n: String) { name = n }; open func updateName(_ n: String, completionHandler f: @escaping HMFails) { name = n; said(f) } }
open class HMZone: NSObject, @unchecked Sendable { public let uniqueIdentifier = UUID(); public private(set) var name: String, rooms: [HMRoom] = []; init(_ n: String) { name = n }; open func updateName(_ n: String, completionHandler f: @escaping HMFails) { name = n; said(f) }; open func addRoom(_ r: HMRoom, completionHandler f: @escaping HMFails) { rooms.append(r); said(f) }; open func removeRoom(_ r: HMRoom, completionHandler f: @escaping HMFails) { rooms.removeAll { $0 === r }; said(f) } }
open class HMServiceGroup: NSObject, @unchecked Sendable { public let uniqueIdentifier = UUID(), name: String, services: [HMService] = []; init(_ n: String) { name = n } }
open class HMAction: NSObject, @unchecked Sendable { public let uniqueIdentifier = UUID(); override init() {} }
open class HMCharacteristicWriteAction<T: NSCopying>: HMAction, @unchecked Sendable { public let characteristic: HMCharacteristic; public private(set) var targetValue: T; public init(characteristic c: HMCharacteristic, targetValue t: T) { (characteristic, targetValue) = (c, t); super.init() } }
open class HMActionSet: NSObject, @unchecked Sendable { public let uniqueIdentifier = UUID(), actionSetType: String, isExecuting = false, lastExecutionDate: Date? = nil; public private(set) var name: String, actions: Set<HMAction> = []; init(_ n: String, _ t: String) { (name, actionSetType) = (n, t) }; open func updateName(_ n: String, completionHandler f: @escaping HMFails) { name = n; said(f) }; open func addAction(_ a: HMAction, completionHandler f: @escaping HMFails) { actions.insert(a); said(f) }; open func removeAction(_ a: HMAction, completionHandler f: @escaping HMFails) { actions.remove(a); said(f) } }
open class HMTrigger: NSObject, @unchecked Sendable { public let uniqueIdentifier = UUID(), name: String, isEnabled = false, actionSets: [HMActionSet] = [], lastFireDate: Date? = nil; init(_ n: String) { name = n } }
open class HMAccessoryCategory: NSObject, @unchecked Sendable { public let categoryType: String, localizedDescription: String; init(_ t: String, _ d: String) { (categoryType, localizedDescription) = (t, d) } }
public protocol HMAccessoryDelegate: NSObjectProtocol {}
/// Nobody makes one: there are none to be found
open class HMAccessory: NSObject, @unchecked Sendable {
    init(_ n: String) { name = n }
    public let uniqueIdentifier = UUID(), name: String, isReachable = false, isBridged = false, isBlocked = false, services: [HMService] = [], category = HMAccessoryCategory("other", "Other"), manufacturer: String? = nil, model: String? = nil, firmwareVersion: String? = nil
    open weak var delegate: (any HMAccessoryDelegate)?
    open weak var room: HMRoom?
    open func identify(completionHandler f: @escaping HMFails) { said(f, .accessoryNotReachable) }
    open func updateName(_ n: String, completionHandler f: @escaping HMFails) { said(f, .accessoryNotReachable) }
}
public let HMServiceTypeLightbulb = "00000043-0000-1000-8000-0026BB765291", HMServiceTypeSwitch = "00000049-0000-1000-8000-0026BB765291", HMServiceTypeThermostat = "0000004A-0000-1000-8000-0026BB765291", HMServiceTypeGarageDoorOpener = "00000041-0000-1000-8000-0026BB765291", HMServiceTypeAccessoryInformation = "0000003E-0000-1000-8000-0026BB765291", HMServiceTypeFan = "00000040-0000-1000-8000-0026BB765291", HMServiceTypeOutlet = "00000047-0000-1000-8000-0026BB765291", HMServiceTypeLockMechanism = "00000045-0000-1000-8000-0026BB765291", HMServiceTypeDoor = "00000081-0000-1000-8000-0026BB765291", HMServiceTypeWindow = "0000008B-0000-1000-8000-0026BB765291", HMServiceTypeTemperatureSensor = "0000008A-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypePowerState = "00000025-0000-1000-8000-0026BB765291", HMCharacteristicTypeBrightness = "00000008-0000-1000-8000-0026BB765291", HMCharacteristicTypeHue = "00000013-0000-1000-8000-0026BB765291", HMCharacteristicTypeSaturation = "0000002F-0000-1000-8000-0026BB765291", HMCharacteristicTypeCurrentTemperature = "00000011-0000-1000-8000-0026BB765291", HMCharacteristicTypeTargetTemperature = "00000035-0000-1000-8000-0026BB765291", HMCharacteristicTypeName = "00000023-0000-1000-8000-0026BB765291", HMCharacteristicTypeCurrentDoorState = "0000000E-0000-1000-8000-0026BB765291", HMCharacteristicTypeTargetDoorState = "00000032-0000-1000-8000-0026BB765291"
open class HMService: NSObject, @unchecked Sendable { init(_ t: String, _ n: String) { (serviceType, name) = (t, n) }; public let uniqueIdentifier = UUID(), serviceType: String, name: String, isPrimaryService = false, isUserInteractive = true, characteristics: [HMCharacteristic] = []; open weak var accessory: HMAccessory?; open var localizedDescription: String { name } }
open class HMCharacteristicMetadata: NSObject, @unchecked Sendable { override init() {}; public let minimumValue: NSNumber? = nil, maximumValue: NSNumber? = nil, stepValue: NSNumber? = nil, format: String? = nil, units: String? = nil }
open class HMCharacteristic: NSObject, @unchecked Sendable {
    init(_ t: String) { characteristicType = t }
    public let uniqueIdentifier = UUID(), characteristicType: String, properties: [String] = [], metadata: HMCharacteristicMetadata? = nil, value: Any? = nil, isNotificationEnabled = false
    open weak var service: HMService?
    open var localizedDescription: String { characteristicType }
    open func readValue(completionHandler f: @escaping HMFails) { said(f, .accessoryNotReachable) }
    open func writeValue(_ v: Any?, completionHandler f: @escaping HMFails) { said(f, .accessoryNotReachable) }
    open func enableNotification(_ e: Bool, completionHandler f: @escaping HMFails) { said(f, .accessoryNotReachable) }
}
public protocol HMAccessoryBrowserDelegate: NSObjectProtocol { func accessoryBrowser(_ b: HMAccessoryBrowser, didFindNewAccessory a: HMAccessory); func accessoryBrowser(_ b: HMAccessoryBrowser, didRemoveNewAccessory a: HMAccessory) }
extension HMAccessoryBrowserDelegate { public func accessoryBrowser(_ b: HMAccessoryBrowser, didFindNewAccessory a: HMAccessory) {}; public func accessoryBrowser(_ b: HMAccessoryBrowser, didRemoveNewAccessory a: HMAccessory) {} }
open class HMAccessoryBrowser: NSObject, @unchecked Sendable { public override init() {}; open weak var delegate: (any HMAccessoryBrowserDelegate)?; public let discoveredAccessories: [HMAccessory] = []; open func startSearchingForNewAccessories() {}; open func stopSearchingForNewAccessories() {} }
