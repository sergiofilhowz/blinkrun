// Thousandths of a second: a DateFormatter and an ISO8601DateFormatter round them, the styles of a date cut them.
let f = DateFormatter()
f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(secondsFromGMT: 0)
f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS A"
let style = Date.VerbatimFormatStyle(format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits):\(second: .twoDigits).\(secondFraction: .fractional(3))", timeZone: TimeZone(secondsFromGMT: 0)!, calendar: Calendar(identifier: .gregorian))
let iso = ISO8601DateFormatter(); iso.formatOptions.insert(.withFractionalSeconds)
for base in [0.0, 820_555_428, -189_542_430, 64_092_211_200] {
    for part in [0.0004, 0.0005, 0.0006, 0.1234, 0.1236, 0.12349, 0.1239999, 0.8779, 0.87799, 0.877999, 0.8779999, 0.99949, 0.9996, 0.99999, 0.999999, 0.9999999] {
        let d = Date(timeIntervalSinceReferenceDate: base + part)
        say("\(base) + \(part)", "\(f.string(from: d)) | \(d.formatted(style)) | \(iso.string(from: d)) | \(d.formatted(.iso8601.time(includingFractionalSeconds: true)))")
    }
}
f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(secondsFromGMT: 0)!
var texts: [Int] = [], parts: [Int] = [], since: [Int] = [], sums: [Int] = [], moments: [(Int, String)] = []
for ms in 0..<1000 {
    let text = "2027-01-02 04:03:48." + String(1000 + ms).dropFirst()
    let read = f.date(from: text)!
    if f.string(from: read) != text { texts.append(ms) }
    let made = calendar.date(from: DateComponents(year: 2027, month: 1, day: 2, hour: 4, minute: 3, second: 48, nanosecond: ms * 1_000_000))!
    if f.string(from: made) != text { parts.append(ms) }
    if f.string(from: Date(timeIntervalSince1970: 1_798_862_628 + Double(ms) / 1000)) != text { since.append(ms) }
    if f.string(from: Date(timeIntervalSinceReferenceDate: 820_555_428 + Double(ms) / 1000)) != text { sums.append(ms) }
    if ms % 37 == 0 { moments.append((ms, "\(read.timeIntervalSinceReferenceDate) \(made.timeIntervalSinceReferenceDate)")) }
}
for (name, all) in [("read", texts), ("made of parts", parts), ("since 1970", since), ("since 2001", sums)] { say("\(name), other after the way back", "\(all.count) \(all.prefix(40))") }
for (ms, all) in moments { say("\(ms)", all) }
