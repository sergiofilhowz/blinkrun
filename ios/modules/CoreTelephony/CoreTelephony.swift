@_exported import Foundation

// The mobile network. A simulator has no carrier and no radio.

public let CTRadioAccessTechnologyGPRS = "CTRadioAccessTechnologyGPRS", CTRadioAccessTechnologyEdge = "CTRadioAccessTechnologyEdge", CTRadioAccessTechnologyWCDMA = "CTRadioAccessTechnologyWCDMA", CTRadioAccessTechnologyHSDPA = "CTRadioAccessTechnologyHSDPA", CTRadioAccessTechnologyHSUPA = "CTRadioAccessTechnologyHSUPA", CTRadioAccessTechnologyCDMA1x = "CTRadioAccessTechnologyCDMA1x", CTRadioAccessTechnologyCDMAEVDORev0 = "CTRadioAccessTechnologyCDMAEVDORev0", CTRadioAccessTechnologyCDMAEVDORevA = "CTRadioAccessTechnologyCDMAEVDORevA", CTRadioAccessTechnologyCDMAEVDORevB = "CTRadioAccessTechnologyCDMAEVDORevB", CTRadioAccessTechnologyeHRPD = "CTRadioAccessTechnologyeHRPD", CTRadioAccessTechnologyLTE = "CTRadioAccessTechnologyLTE", CTRadioAccessTechnologyNRNSA = "CTRadioAccessTechnologyNRNSA", CTRadioAccessTechnologyNR = "CTRadioAccessTechnologyNR"
extension Notification.Name { public static let CTRadioAccessTechnologyDidChange = Self("CTRadioAccessTechnologyDidChangeNotification"), CTServiceRadioAccessTechnologyDidChange = Self("CTServiceRadioAccessTechnologyDidChangeNotification") }
open class CTCarrier: NSObject, @unchecked Sendable { public let carrierName: String? = nil, mobileCountryCode: String? = nil, mobileNetworkCode: String? = nil, isoCountryCode: String? = nil, allowsVOIP = true; public override init() {} }
public protocol CTTelephonyNetworkInfoDelegate: NSObjectProtocol { func dataServiceIdentifierDidChange(_ i: String) }
open class CTTelephonyNetworkInfo: NSObject, @unchecked Sendable {
    public override init() {}
    open weak var delegate: (any CTTelephonyNetworkInfoDelegate)?
    open var subscriberCellularProvider: CTCarrier? { nil }
    open var subscriberCellularProviderDidUpdateNotifier: ((CTCarrier) -> Void)?
    open var serviceSubscriberCellularProviders: [String: CTCarrier]? { nil }
    open var serviceSubscriberCellularProvidersDidUpdateNotifier: ((String) -> Void)?
    open var currentRadioAccessTechnology: String? { nil }
    open var serviceCurrentRadioAccessTechnology: [String: String]? { nil }
    open var dataServiceIdentifier: String? { nil }
}
@_foreign("CTCellularDataRestrictedState") public enum CTCellularDataRestrictedState: UInt, Sendable { case restrictedStateUnknown, restricted, notRestricted }
open class CTCellularData: NSObject, @unchecked Sendable { public override init() {}; open var cellularDataRestrictionDidUpdateNotifier: ((CTCellularDataRestrictedState) -> Void)? { didSet { nonisolated(unsafe) let f = cellularDataRestrictionDidUpdateNotifier; DispatchQueue.global().async { f?(.notRestricted) } } }; open var restrictedState: CTCellularDataRestrictedState { .notRestricted } }
open class CTSubscriber: NSObject, @unchecked Sendable { open var identifier: String { "" }; open var carrierToken: Data? { nil }; open var isSIMInserted: Bool { false } }
open class CTSubscriberInfo: NSObject, @unchecked Sendable { open class func subscribers() -> [CTSubscriber] { [] } }
@_foreign("CTCellularPlanProvisioningAddPlanResult") public enum CTCellularPlanProvisioningAddPlanResult: Int, Sendable { case unknown, fail, success, cancel }
open class CTCellularPlanProvisioning: NSObject, @unchecked Sendable { public override init() {}; open func supportsCellularPlan() -> Bool { false } }
