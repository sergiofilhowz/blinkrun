let us = Locale(identifier: "en_US"), br = Locale(identifier: "pt_BR"), de = Locale(identifier: "de_DE")
topic = "bytes"
for v: Int64 in [0, 1, 2, 999, 1000, 1023, 1024, 1500, 99999, 999_500, 999_999, 1_000_000, 1_234_567, 12_345_678, 123_456_789, 1_234_567_890, 12_345_678_901, 1_234_567_890_123, -1500, 1_234_567_890_123_456] {
    let f = ByteCountFormatter()
    var s = [f.string(fromByteCount: v)]
    for c in [ByteCountFormatter.CountStyle.memory, .binary, .decimal] { s.append(ByteCountFormatter.string(fromByteCount: v, countStyle: c)) }
    s.append(v.formatted(.byteCount(style: .file).locale(us))); s.append(v.formatted(.byteCount(style: .memory).locale(us))); s.append(v.formatted(.byteCount(style: .file).locale(br)))
    say("\(v)", s)
}
let g = ByteCountFormatter()
g.includesActualByteCount = true; say("actual", [g.string(fromByteCount: 1_234_567), g.string(fromByteCount: 12), g.string(fromByteCount: 0)])
g.includesActualByteCount = false; g.isAdaptive = false; say("not adaptive", [g.string(fromByteCount: 1_234_567), g.string(fromByteCount: 1_200), g.string(fromByteCount: 1_234_567_890)])
g.isAdaptive = true; g.zeroPadsFractionDigits = true; say("padded", [g.string(fromByteCount: 1_000_000), g.string(fromByteCount: 1_200), g.string(fromByteCount: 1_200_000_000)])
g.zeroPadsFractionDigits = false; g.includesUnit = false; say("no unit", [g.string(fromByteCount: 1_000_000), g.string(fromByteCount: 0)])
g.includesUnit = true; g.includesCount = false; say("no count", [g.string(fromByteCount: 1_000_000), g.string(fromByteCount: 0)])
g.includesCount = true; g.allowedUnits = [.useMB]; say("MB", [g.string(fromByteCount: 1_000), g.string(fromByteCount: 0), g.string(fromByteCount: 1_234_567_890), g.string(fromByteCount: 50_000)])
g.allowedUnits = [.useKB, .useGB]; say("KB GB", [g.string(fromByteCount: 1), g.string(fromByteCount: 900_000_000), g.string(fromByteCount: 1_234_567_890)])
g.allowedUnits = .useAll; g.allowsNonnumericFormatting = false; say("0", g.string(fromByteCount: 0))
topic = "durations"
let ds: [Duration] = [.zero, .milliseconds(1), .milliseconds(1500), .seconds(59), .seconds(60), .seconds(61), .seconds(3599), .seconds(3600), .seconds(3661), .seconds(86400), .seconds(90061), .seconds(700000), .seconds(-61), .microseconds(2500), .milliseconds(59_999)]
for d in ds {
    var s = [d.formatted(), d.formatted(.time(pattern: .hourMinute)), d.formatted(.time(pattern: .minuteSecond)), d.formatted(.time(pattern: .minuteSecond(padMinuteToLength: 2, fractionalSecondsLength: 2))), d.formatted(.time(pattern: .hourMinuteSecond(padHourToLength: 2)))]
    for w in [Duration.UnitsFormatStyle.UnitWidth.wide, .abbreviated, .condensedAbbreviated, .narrow] { s.append(d.formatted(.units(width: w).locale(us))) }
    s.append(d.formatted(.units(allowed: [.days, .hours, .minutes, .seconds, .milliseconds], width: .narrow, maximumUnitCount: 2).locale(us)))
    s.append(d.formatted(.units(allowed: [.hours, .minutes, .seconds], width: .narrow, zeroValueUnits: .show(length: 2)).locale(us)))
    s.append(d.formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated, fractionalPart: .show(length: 1)).locale(us)))
    s.append(d.formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide, maximumUnitCount: 1).locale(br)))
    say("\(d)", s)
}
topic = "lists"
for w in [ListFormatStyle<StringStyle, [String]>.Width.standard, .short, .narrow] { for n in 0...4 { let a = Array(["a", "b", "c", "d"].prefix(n)); say("\(w) \(n)", [a.formatted(.list(type: .and, width: w).locale(us)), a.formatted(.list(type: .or, width: w).locale(us)), a.formatted(.list(type: .and, width: w).locale(br))]) } }
say("members", [1, 2, 3].formatted(.list(memberStyle: .number, type: .and).locale(us)))
say("plain", ["x", "y"].formatted())
