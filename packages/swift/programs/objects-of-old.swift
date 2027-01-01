import Foundation
let e = NSException(name: .genericException, reason: "Oops!", userInfo: ["a": 1])
print(e.name, e.name.rawValue, e.reason as Any, e.userInfo as Any, e.description, e)
print(NSException(name: .rangeException, reason: nil), NSException(name: NSExceptionName("Mine"), reason: nil, userInfo: nil).debugDescription)
for n in [NSExceptionName.genericException, .rangeException, .invalidArgumentException, .internalInconsistencyException, .mallocException, .objectInaccessibleException, .objectNotAvailableException, .destinationInvalidException, .portTimeoutException, .invalidSendPortException, .invalidReceivePortException, .portSendException, .portReceiveException, .oldStyleException, .decimalNumberExactnessException, .decimalNumberOverflowException, .decimalNumberUnderflowException, .decimalNumberDivideByZeroException, .fileHandleOperationException, .parseErrorException, .undefinedKeyException, .characterConversionException, .inconsistentArchiveException] { print(n.rawValue, terminator: " ") }
print(e == e.copy() as? NSException, e.callStackSymbols.count)
let q = NSURLQueryItem(name: "search", value: "a b")
print(q.name, q.value as Any, q as URLQueryItem, q == (URLQueryItem(name: "search", value: "a b") as NSURLQueryItem))
let m = NSMeasurement(doubleValue: 42, unit: UnitMass.kilograms)
print(m.doubleValue, m.unit.symbol, m as Measurement, m.canBeConverted(to: UnitMass.grams), m.canBeConverted(to: UnitLength.meters))
print(m.converting(to: UnitMass.grams), m.adding(Measurement(value: 1, unit: UnitMass.kilograms)), m.subtracting(Measurement(value: 2, unit: UnitMass.kilograms)))
print((Measurement(value: 3, unit: UnitLength.meters) as NSMeasurement).doubleValue, m.isEqual(NSMeasurement(doubleValue: 42, unit: UnitMass.kilograms)))
let c = NSCalendar(calendarIdentifier: .gregorian)!
c.timeZone = TimeZone(secondsFromGMT: 0)!; c.locale = Locale(identifier: "en_US"); c.firstWeekday = 2
print(c.calendarIdentifier.rawValue, c.timeZone.identifier, c.firstWeekday, c.minimumDaysInFirstWeek, (c as Calendar).firstWeekday, NSCalendar.Identifier.ISO8601.rawValue, NSCalendar.Identifier.republicOfChina.rawValue)
let d = Date(timeIntervalSinceReferenceDate: 800_000_000)
let k = c.components([.year, .month, .day, .hour, .weekday], from: d)
print(k.year as Any, k.month as Any, k.day as Any, k.hour as Any, k.weekday as Any, k.minute as Any)
print(c.component(.minute, from: d), c.date(from: k) as Any, c.startOfDay(for: d), c.isDate(d, inSameDayAs: d + 86400), c.compare(d, to: d + 60, toUnitGranularity: .hour).rawValue)
print(c.date(byAdding: .month, value: 2, to: d, options: []) as Any, c.date(byAdding: DateComponents(day: 3), to: d, options: []) as Any, c.components([.day, .hour], from: d, to: d + 100_000, options: []))
print(c.range(of: .day, in: .month, for: d), c.monthSymbols[0], c.weekdaySymbols[0], c.amSymbol, c.isDateInToday(d), c.isDate(d, equalTo: d + 1, toUnitGranularity: .day))
print(c.date(bySettingHour: 3, minute: 4, second: 5, of: d) as Any, c.copy() as! NSCalendar == c, type(of: NSCalendar.current), type(of: NSCalendar.autoupdatingCurrent))
print(NSIndexPath(index: 3) as IndexPath, (IndexPath(indexes: [1, 2]) as NSIndexPath).length)
let u = NSURLComponents(string: "https://a.b/c?d=e")!
print((u as URLComponents).host as Any, (URLComponents(string: "x:y")! as NSURLComponents).scheme as Any, ([q] as [Any])[0] is URLQueryItem)
print((DateInterval(start: d, duration: 5) as NSDateInterval).duration, (NSDateInterval(start: d, duration: 5) as DateInterval).duration)
