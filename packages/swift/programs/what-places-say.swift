// Dates, intervals, lengths of time, numbers in a row and in words, and money, as places of many languages write them.
import Foundation
let zone = TimeZone(identifier: "Europe/Berlin")!, day = Date(timeIntervalSince1970: 1_709_645_045)
var row: [String] = []
func add(_ s: String?) { row.append(s ?? "nil") }
func done(_ name: String) { print(name + "|" + row.joined(separator: "|")); row = [] }
for id in ["en_US", "pt_BR", "ar_SA", "fa_IR", "hi_IN", "vi_VN", "zh_Hant_TW", "ja_JP", "ko_KR", "th_TH", "da_DK", "fi_FI", "el_GR", "ro_RO", "hr_HR", "it_IT", "id_ID", "es_MX", "ta_IN", "ur_Arab_PK", "en_CL", "sv"] {
    print("# " + id)
    let l = Locale(identifier: id), n = NumberFormatter(), f = DateFormatter(), i = DateIntervalFormatter()
    n.locale = l; n.numberStyle = .ordinal
    if !["ur_Arab_PK"].contains(id) { for v in [1, 2, 3, 4, 8, 11, 21, 22, 23, 80, 101, 1000] { add(n.string(from: NSNumber(value: v))) }; done("ordinal") }
    f.locale = l; f.timeZone = zone
    for s in [DateFormatter.Style.short, .medium, .long, .full] {
        f.dateStyle = s; f.timeStyle = .none; add(f.dateFormat); add(f.string(from: day)); add(f.string(from: Date(timeIntervalSince1970: 1_767_222_000)))
        f.dateStyle = .none; f.timeStyle = s; add(f.dateFormat); add(f.string(from: day))
        f.dateStyle = s; add(f.dateFormat); add(f.string(from: day)); f.dateStyle = .full; f.timeStyle = .short; add(f.string(from: day)); done("date \(s.rawValue)")
    }
    var c = Calendar(identifier: .gregorian); c.timeZone = zone; c.locale = l
    i.locale = l; i.timeZone = zone; i.calendar = c
    let hour = 3600.0, d = 86400.0
    for s in [DateIntervalFormatter.Style.short, .medium, .long, .full] {
        i.dateStyle = s; i.timeStyle = .none
        for x in [d, 40 * d, 400 * d, hour] { add(i.string(from: day, to: day + x)) }
        i.timeStyle = .short
        for x in [hour, 10 * hour, d] { add(i.string(from: day, to: day + x)) }
        i.dateStyle = .none
        for x in [hour, 10 * hour, d] { add(i.string(from: day, to: day + x)) }
        done("between \(s.rawValue)")
    }
    for t in ["yMMMd", "MMMd", "yMMM", "jm", "d", "yMMMEd"] { i.dateTemplate = t; for x in [hour / 2, d, 40 * d, 400 * d] { add(i.string(from: day, to: day + x)) } }
    done("between templates")
    let p = DateComponentsFormatter(); p.calendar = c; p.allowedUnits = [.year, .month, .weekOfMonth, .day, .hour, .minute, .second]; p.unitsStyle = .positional
    add(p.string(from: DateComponents(year: 1, month: 2, day: 5, hour: 1, minute: 5, second: 30, weekOfMonth: 1))); add(p.string(from: DateComponents(hour: 5))); add(p.string(from: 3661)); done("parts 0")
    let x = Duration.seconds(3725.5)
    for w in [Duration.UnitsFormatStyle.UnitWidth.wide, .abbreviated, .narrow] { let s = Duration.UnitsFormatStyle(allowedUnits: [.hours, .minutes, .seconds], width: w).locale(l); add(s.format(x)) }
    add(Duration.TimeFormatStyle(pattern: .hourMinuteSecond, locale: l).format(x)); done("lengths")
    let m = NumberFormatter(); m.locale = l; m.currencyCode = "KWD"
    m.numberStyle = .currency; add(m.string(from: 1234.5)); add(m.string(from: -0.5)); m.numberStyle = .currencyAccounting; add(m.string(from: -1234.5))
    m.numberStyle = .currencyPlural; add(m.string(from: 1)); add(m.string(from: 2)); add(m.string(from: 1234.5)); m.numberStyle = .currencyISOCode; add(m.string(from: 1234.5)); done("money KWD")
}
