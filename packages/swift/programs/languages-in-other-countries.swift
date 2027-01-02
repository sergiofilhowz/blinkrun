// A language in a country that it has no form of its own for: numbers, money and dates in digits are as in the country, the rest as in the language.
// What is expected here is what an iPhone with iOS 27 says.
import Foundation

var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "UTC")!
let noon = Date(timeIntervalSince1970: 1_773_068_825)
for id in ["pt_US", "pt_DE", "en_BR", "en_PT", "de_US", "fr_US", "es_JP", "sv_CH", "ja_KR", "he_MA", "hi_US", "ko_SE", "uk_IN", "en_BA", "en_AR", "fr_GY"] {
    let l = Locale(identifier: id), n = NumberFormatter(), d = DateFormatter(); n.locale = l
    var said: [String] = []
    for s in [NumberFormatter.Style.decimal, .currency, .percent] { n.numberStyle = s; said.append(n.string(from: -1234567.891)!) }
    d.locale = l; d.calendar = calendar; d.timeZone = calendar.timeZone
    for s in [DateFormatter.Style.short, .medium] { d.dateStyle = s; d.timeStyle = s; said.append(d.string(from: noon)) }
    print(id, said.joined(separator: " | "))
}
