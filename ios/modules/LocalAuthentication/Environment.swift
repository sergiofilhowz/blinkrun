// What of a phone could tell who holds it, as `LAContext` answers for it: a face that nobody has enrolled, no code, nothing that goes with it. And the numbers by C's names.

public final class LAEnvironment: NSObject, @unchecked Sendable {
    @objc(LAEnvironmentObserver) public protocol Observer: NSObjectProtocol {
        @objc optional func environment(_ environment: LAEnvironment, stateDidChangeFromOldState oldState: LAEnvironment.State)
    }
    public class Mechanism: NSObject, @unchecked Sendable {
        public let isUsable: Bool, localizedName: String, iconSystemName: String
        fileprivate init(_ u: Bool, _ n: String, _ i: String) { (isUsable, localizedName, iconSystemName) = (u, n, i) }
    }
    public final class MechanismBiometry: Mechanism, @unchecked Sendable {
        public var biometryType: LABiometryType { .faceID }
        public var isEnrolled: Bool { false }
        public var isLockedOut: Bool { false }
        public var builtInSensorInaccessible: Bool { false }
        public var stateHash: Data { LADomainState.ofNow.biometry.stateHash! }
    }
    public final class MechanismCompanion: Mechanism, @unchecked Sendable {
        public var type: LACompanionType { unready("a companion of this phone") }
        public var stateHash: Data? { nil }
    }
    public final class MechanismUserPassword: Mechanism, @unchecked Sendable { public var isSet: Bool { false } }
    public final class State: NSObject, NSCopying, @unchecked Sendable {
        fileprivate override init() {}
        public let biometry: MechanismBiometry? = MechanismBiometry(false, "Face ID", "faceid"), userPassword: MechanismUserPassword? = MechanismUserPassword(false, "Passcode", "lock")
        public var companions: [MechanismCompanion] { [] }
        public var allMechanisms: [Mechanism] { [biometry!, userPassword!] }
        public func copy(with z: NSZone?) -> Any { self }
    }
    private override init() {}
    public class var currentUser: LAEnvironment { one }
    private static let one = LAEnvironment()
    public let state = State()
    /// Nothing of it ever changes while an app runs: nobody has anything to hear.
    public func addObserver(_ o: any Observer) {}
    public func removeObserver(_ o: any Observer) {}
}

public let kLAErrorDomain = LAErrorDomain
public let kLAPolicyDeviceOwnerAuthenticationWithBiometrics: Int32 = 1, kLAPolicyDeviceOwnerAuthentication: Int32 = 2, kLAPolicyDeviceOwnerAuthenticationWithWatch: Int32 = 3, kLAPolicyDeviceOwnerAuthenticationWithCompanion: Int32 = 3, kLAPolicyDeviceOwnerAuthenticationWithBiometricsOrWatch: Int32 = 4
public let kLAPolicyDeviceOwnerAuthenticationWithBiometricsOrCompanion: Int32 = 4, kLAPolicyDeviceOwnerAuthenticationWithWristDetection: Int32 = 5, kLACredentialTypeApplicationPassword: Int32 = 0, kLACredentialSmartCardPIN: Int32 = -3, kLAErrorAuthenticationFailed: Int32 = -1
public let kLAErrorUserCancel: Int32 = -2, kLAErrorUserFallback: Int32 = -3, kLAErrorSystemCancel: Int32 = -4, kLAErrorPasscodeNotSet: Int32 = -5, kLAErrorTouchIDNotAvailable: Int32 = -6
public let kLAErrorTouchIDNotEnrolled: Int32 = -7, kLAErrorTouchIDLockout: Int32 = -8, kLAErrorBiometryNotAvailable: Int32 = -6, kLAErrorBiometryNotEnrolled: Int32 = -7, kLAErrorBiometryLockout: Int32 = -8
public let kLAErrorAppCancel: Int32 = -9, kLAErrorInvalidContext: Int32 = -10, kLAErrorWatchNotAvailable: Int32 = -11, kLAErrorCompanionNotAvailable: Int32 = -11, kLAErrorBiometryNotPaired: Int32 = -12
public let kLAErrorBiometryDisconnected: Int32 = -13, kLAErrorInvalidDimensions: Int32 = -14, kLAErrorNotInteractive: Int32 = -1004, kLABiometryTypeNone: Int32 = 0, kLABiometryTypeTouchID: Int32 = 1
public let kLABiometryTypeFaceID: Int32 = 2, kLABiometryTypeOpticID: Int32 = 4, kLAAccessControlOperationCreateItem: Int32 = 0, kLAAccessControlOperationUseItem: Int32 = 1, kLAAccessControlOperationCreateKey: Int32 = 2
public let kLAAccessControlOperationUseKeySign: Int32 = 3, kLAAccessControlOperationUseKeyDecrypt: Int32 = 4, kLAAccessControlOperationUseKeyKeyExchange: Int32 = 5, kLACompanionTypeNone: Int32 = 0, kLACompanionTypeWatch: Int32 = 1
public let kLACompanionTypeMac: Int32 = 2, kLACompanionTypeVision: Int32 = 3
