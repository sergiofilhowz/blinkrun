import Foundation

// What is put between words is kept apart from them by U+2068 and U+2069 where it is written the other way, as on an iPhone with iOS 27.

let latin = "Ana", arab = "\u{645}\u{631}\u{62D}", hebrew = "\u{5E9}\u{5DC}"
func say(_ name: String, _ s: String) { print(name + ":", s.unicodeScalars.map { $0.value > 0x7E ? "<\(String($0.value, radix: 16))>" : String($0) }.joined()) }

// From the left: only what goes to the left. From the right: everything, but no numbers.
say("latin", String(localized: "say \(latin) x"))
say("arab", String(localized: "say \(arab) x"))
say("only", String(localized: "\(arab)"))
say("two", String(localized: "\(arab) \(latin)"))
say("digits", String(localized: "say \("5") \(arab)"))
say("right", String(localized: "\u{645} \(latin) \(arab) \(5) \("")"))

// With a place, also by a format; without one, never.
say("format", String(format: "say %@ x", arab))
say("format right", String(format: "\u{645} %@", latin))
say("format here", String(format: "say %@ x", locale: .current, arab))
say("format there", String(format: "\u{645} %@ %d", locale: Locale(identifier: "ar_EG"), latin, 5))
say("localized format", String.localizedStringWithFormat("\u{645} %@ %@", latin, arab))
say("old format", NSString(format: "\u{645} %@", latin) as String)

// In a list, what goes another way than the language does.
for l in ["en_US", "ar_EG", "he_IL"] {
    let l = Locale(identifier: l)
    for (name, all) in [("latin", [latin, "b"]), ("arab", [arab, arab]), ("mixed", [latin, arab, "c"]), ("one", [arab]), ("digits", ["1", "2"])] { say("\(l.identifier) \(name)", all.formatted(.list(type: .and).locale(l))) }
    let f = ListFormatter()
    f.locale = l
    say("\(l.identifier) old", f.string(from: [latin, arab])!)
}
