import Foundation
let paris = TimeZone(identifier: "Europe/Paris")!, tokyo = TimeZone(identifier: "Asia/Tokyo")!
var c = Calendar(identifier: .gregorian); c.timeZone = tokyo
func say(_ d: DateComponents) { print(d.timeZone?.identifier ?? "-", d.calendar?.timeZone.identifier ?? "-") }
say(DateComponents(calendar: c)); say(DateComponents(calendar: c, timeZone: paris)); say(DateComponents(timeZone: paris))
var d = DateComponents(); d.calendar = c; say(d); d.timeZone = paris; say(d); d.calendar = c; say(d); d.timeZone = nil; say(d); d.calendar = nil; d.timeZone = paris; say(d); d.calendar = c; say(d)
print(DateComponents(calendar: c, timeZone: paris) == DateComponents(calendar: { var x = c; x.timeZone = paris; return x }(), timeZone: paris))
