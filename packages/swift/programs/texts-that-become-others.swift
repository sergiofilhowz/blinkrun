// Styles that know when their text becomes another.
// What is expected here is what an iPhone with iOS 27 says.
import Foundation

var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "UTC")!
let noon = Date(timeIntervalSince1970: 1_773_068_825)
let clock = Duration.TimeFormatStyle(pattern: .minuteSecond, locale: Locale(identifier: "en_US"))
print(clock.discreteInput(after: .seconds(61.2)) ?? .zero, clock.discreteInput(before: .seconds(61.2)) ?? .zero)
let units = Duration.UnitsFormatStyle(allowedUnits: [.hours, .minutes], width: .abbreviated).locale(Locale(identifier: "en_US"))
print(units.format(.seconds(3700)), units.discreteInput(after: .seconds(3700)) ?? .zero)
var day = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: Locale(identifier: "en_US"), calendar: calendar, timeZone: calendar.timeZone)
print(day.discreteInput(after: noon)!.timeIntervalSince1970, day.discreteInput(before: noon)!.timeIntervalSince1970.rounded())
let hours = Date.RelativeFormatStyle(allowedFields: [.hour], presentation: .numeric, unitsStyle: .abbreviated, locale: Locale(identifier: "en_US"), calendar: calendar)
print(hours.format(Date(timeIntervalSinceNow: 1801)), hours.format(Date(timeIntervalSinceNow: -5500)))
