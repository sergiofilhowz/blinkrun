import Foundation
for z in ["UTC", "GMT", "Europe/Paris", "America/Sao_Paulo"] { let t = TimeZone(identifier: z)!; print(t, String(describing: t), t.debugDescription, "\(t)") }
var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; print(c); c.locale = Locale(identifier: "en_US"); print(c); c.firstWeekday = 2; print(c, c.debugDescription)
print(Date(timeIntervalSinceReferenceDate: 0), DateInterval(start: Date(timeIntervalSinceReferenceDate: 0), duration: 3))

