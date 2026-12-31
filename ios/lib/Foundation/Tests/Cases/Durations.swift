let us = Locale(identifier: "en_US")
var any = Seeded(s: 77)
let all: [Duration.UnitsFormatStyle.Unit] = [.weeks, .days, .hours, .minutes, .seconds, .milliseconds, .microseconds, .nanoseconds]
let widths: [Duration.UnitsFormatStyle.UnitWidth] = [.wide, .abbreviated, .condensedAbbreviated, .narrow]
let near: [Int64] = [59_900, 59_499, 3_599_900, 3_599_499, 3_599_500, 86_399_900, 3_600_000, 3_660_000, 61_500, 90_000, 500, 1_500, 2_500, 604_799_999, 0]
for i in 0..<400 {
    let ms = i < 60 ? near[i % 15] * (i % 7 == 6 ? -1 : 1) : Int64.random(in: -10...1_000_000_000, using: &any) >> Int64.random(in: 0...28, using: &any)
    let d = Duration.milliseconds(ms) + .nanoseconds(i % 3 == 0 ? Int64.random(in: 0...999_999, using: &any) : 0)
    let units = Set((0..<Int.random(in: 1...4, using: &any)).map { _ in all[Int.random(in: 0...(i % 4 == 0 ? 7 : 5), using: &any)] })
    let most: Int? = i % 2 == 0 ? Int.random(in: 1...3, using: &any) : nil, width = widths[i % 4]
    let zero: Duration.UnitsFormatStyle.ZeroValueUnitsDisplayStrategy = i % 5 == 0 ? .show(length: i % 3 + 1) : .hide
    let part: Duration.UnitsFormatStyle.FractionalPartDisplayStrategy = i % 3 == 1 ? .show(length: i % 4) : i % 3 == 2 ? .init(lengthLimits: 1...3) : i % 7 == 0 ? .hide(rounded: .down) : .hide
    let names = all.filter { units.contains($0) }.map { "\(all.firstIndex(of: $0)!)" }.joined()
    say("\(ms) \(names) \(most ?? 0) \(i % 5 == 0 ? i % 3 + 1 : 0) \(i % 3)\(i % 4)", d.formatted(.units(allowed: units, width: width, maximumUnitCount: most, zeroValueUnits: zero, fractionalPart: part).locale(us)))
    say("\(ms) time", [d.formatted(.time(pattern: .hourMinute(padHourToLength: i % 3, roundSeconds: i % 2 == 0 ? .down : .toNearestOrEven)).locale(us)), d.formatted(.time(pattern: .minuteSecond(padMinuteToLength: i % 4, fractionalSecondsLength: i % 5)).locale(us)), d.formatted(.time(pattern: .hourMinuteSecond(padHourToLength: i % 2, fractionalSecondsLength: i % 3)).locale(us))])
}
say("lengths", [Duration.seconds(65).formatted(.units(allowed: [.minutes, .seconds], width: .narrow, valueLength: 2).locale(us)), Duration.seconds(4000).formatted(.units(allowed: [.minutes, .seconds], width: .narrow, valueLength: 3).locale(us))])
