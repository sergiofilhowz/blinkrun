import Foundation

// The network without a wire that the phone is on. A simulator is on none: there are no interfaces to name and nobody who minds.

public let kCNNetworkInfoKeySSID = "SSID" as CFString, kCNNetworkInfoKeyBSSID = "BSSID" as CFString, kCNNetworkInfoKeySSIDData = "SSIDDATA" as CFString
public func CNCopySupportedInterfaces() -> CFArray? { nil }
public func CNCopyCurrentNetworkInfo(_ interface: CFString) -> CFDictionary? { nil }
public func CNSetSupportedSSIDs(_ names: CFArray) -> Bool { false }
public func CNMarkPortalOnline(_ interface: CFString) -> Bool { false }
public func CNMarkPortalOffline(_ interface: CFString) -> Bool { false }
