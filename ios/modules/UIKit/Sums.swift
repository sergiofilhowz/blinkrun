import Foundation

// Sums of money and measures that a text view finds in its text (`dataDetectorTypes` with `.money` and `.physicalValue`). An iPhone finds those that it could turn into what its owner counts in: euros in the United States,
// and not dollars. Which words and signs count was measured with few of them (ios-text-detect).

enum Sums {
    private static let amount = #"(?:\d{1,3}(?:[.,]\d{3})+|\d+)(?:[.,]\d{1,2})?"#
    /// The signs and words of a currency. Pounds are also a weight: of those only money is found.
    private static let moneys: [(code: String, signs: String, words: String)] = [
        ("USD", #"US\$|\$"#, "dollars?|bucks?"), ("EUR", "€", "euros?"), ("GBP", "£", "pounds?(?: sterling)?"), ("JPY", "¥|￥", "yen"), ("BRL", #"R\$"#, "reais|real"), ("CHF", "CHF", "francs?"), ("INR", "₹", "rupees?"), ("KRW", "₩", "won"), ("CAD", #"C\$|CA\$"#, "Canadian dollars?"),
        ("AUD", #"A\$|AU\$"#, "Australian dollars?"), ("CNY", "CN¥", "yuan|renminbi"), ("MXN", #"MX\$"#, "pesos?"), ("RUB", "₽", "rubles?"), ("SEK", "SEK", "kronor"), ("NOK", "NOK", "kroner"), ("DKK", "DKK", "kroner"), ("PLN", "zł", "zloty"), ("ILS", "₪", "shekels?"), ("TRY", "₺", "lira"),
    ]
    private static let units = [
        "km/h", "mph", "m/s", "kilometers?", "kilometres?", "km", "centimeters?", "centimetres?", "cm", "millimeters?", "millimetres?", "mm", "meters?", "metres?", "m", "miles?", "mi", "yards?", "yd", "feet", "foot", "ft", "inch(?:es)?", "kilograms?", "kilos?", "kg", "grams?", "g", "ounces?", "oz", "lbs?",
        "liters?", "litres?", "milliliters?", "ml", "mL", "L", "gallons?", "°\\s?[CF]", "degrees (?:Celsius|Fahrenheit)",
    ].joined(separator: "|")
    /// With `own`, the currency of the phone's region, which is not found.
    static func find(in s: String, money: Bool, measures: Bool, own: String? = Locale.current.currency?.identifier) -> [NSTextCheckingResult] {
        var all: [NSTextCheckingResult] = []
        let whole = NSRange(location: 0, length: (s as NSString).length)
        func look(_ p: String) { if let e = try? NSRegularExpression(pattern: p) { for m in e.matches(in: s, range: whole) where !all.contains(where: { NSIntersectionRange($0.range, m.range).length > 0 }) { all.append(m) } } }
        if money {
            let others = moneys.filter { $0.code != own }
            // A sign with letters before it is another one.
            look(#"(?<![\p{L}$])(?:"# + others.map { "\($0.code)|\($0.signs)" }.joined(separator: "|") + #")\s?"# + amount + #"(?![\d%])"#)
            look(#"(?<![\d.,$€£¥])"# + amount + #"\s?(?:"# + others.map { "\($0.code)|\($0.signs)|\($0.words)" }.joined(separator: "|") + #")(?!\p{L})"#)
        }
        if measures { look(#"(?<![\d.,\p{L}$€£¥])"# + amount + #"\s?(?:"# + units + #")(?![\p{L}\d/²³])"#) }
        return all.sorted { $0.range.location < $1.range.location }
    }
}
