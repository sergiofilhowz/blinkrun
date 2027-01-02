@_exported import Foundation

// What a text has that can be tapped: links, numbers, dates, places. `NSDataDetector` finds them; these are the kinds that VisionKit and others hand out.

open class DDMatch: NSObject, @unchecked Sendable { public let matchedString: String; @_spi(Modules) public init(_ s: String) { matchedString = s } }
open class DDMatchLink: DDMatch, @unchecked Sendable { public let url: URL; @_spi(Modules) public init(_ s: String, _ u: URL) { url = u; super.init(s) } }
open class DDMatchPhoneNumber: DDMatch, @unchecked Sendable { public let phoneNumber: String, label: String?; @_spi(Modules) public init(_ s: String, _ n: String, _ l: String?) { (phoneNumber, label) = (n, l); super.init(s) } }
open class DDMatchEmailAddress: DDMatch, @unchecked Sendable { public let emailAddress: String, label: String?; @_spi(Modules) public init(_ s: String, _ e: String, _ l: String?) { (emailAddress, label) = (e, l); super.init(s) } }
open class DDMatchPostalAddress: DDMatch, @unchecked Sendable { public let street: String?, city: String?, state: String?, postalCode: String?, country: String?; @_spi(Modules) public init(_ s: String, _ p: [String?]) { (street, city, state, postalCode, country) = (p[0], p[1], p[2], p[3], p[4]); super.init(s) } }
open class DDMatchCalendarEvent: DDMatch, @unchecked Sendable { public let isAllDay: Bool, startDate: Date?, endDate: Date?, startTimeZone: TimeZone?, endTimeZone: TimeZone?; @_spi(Modules) public init(_ s: String, _ a: Bool, _ b: Date?, _ e: Date?) { (isAllDay, startDate, endDate, startTimeZone, endTimeZone) = (a, b, e, nil, nil); super.init(s) } }
open class DDMatchShipmentTrackingNumber: DDMatch, @unchecked Sendable { public let carrier: String, trackingNumber: String; @_spi(Modules) public init(_ s: String, _ c: String, _ n: String) { (carrier, trackingNumber) = (c, n); super.init(s) } }
open class DDMatchFlightNumber: DDMatch, @unchecked Sendable { public let airline: String, flightNumber: String; @_spi(Modules) public init(_ s: String, _ a: String, _ n: String) { (airline, flightNumber) = (a, n); super.init(s) } }
open class DDMatchMoneyAmount: DDMatch, @unchecked Sendable { public let currency: String, amount: Double; @_spi(Modules) public init(_ s: String, _ c: String, _ a: Double) { (currency, amount) = (c, a); super.init(s) } }
