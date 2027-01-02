// Addresses as they are written on an envelope or in a line, and flights: `1 Infinite Loop, Cupertino, CA 95014`, `UA 123`.

struct PlaceFinder {
    private let p: TextPieces
    var found: [NSTextCheckingResult] = []
    init(_ p: TextPieces) { self.p = p }

    /// What a street is called, after its name
    private static let ways: Set<String> = [
        "st", "street", "ave", "av", "avenue", "rd", "road", "blvd", "boulevard", "dr", "drive", "ln", "lane", "ct", "court", "pl", "place", "sq", "square", "ter", "terrace", "way", "loop", "pkwy", "parkway", "hwy", "highway",
        "cir", "circle", "trl", "trail", "plaza", "row", "alley", "walk", "close", "crescent", "cres", "gardens", "mews", "quay", "expressway", "expy", "turnpike", "pike", "path",
    ]
    /// And before it
    private static let before: Set<String> = ["av", "avenida", "rua", "r", "travessa", "alameda", "rodovia", "praça", "estrada", "largo", "calle", "carrera", "paseo", "plaza", "rue", "avenue", "boulevard", "via", "viale", "piazza", "corso"]
    private static let numbers: Set<String> = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
    private static let sides: Set<String> = ["n", "s", "e", "w", "ne", "nw", "se", "sw", "north", "south", "east", "west"]
    private static let units: Set<String> = ["apt", "apartment", "suite", "ste", "unit", "floor", "fl", "room", "rm", "bldg", "building"]
    private static let states: [String: String] = [
        "AL": "alabama", "AK": "alaska", "AZ": "arizona", "AR": "arkansas", "CA": "california", "CO": "colorado", "CT": "connecticut", "DE": "delaware", "DC": "district of columbia", "FL": "florida", "GA": "georgia", "HI": "hawaii",
        "ID": "idaho", "IL": "illinois", "IN": "indiana", "IA": "iowa", "KS": "kansas", "KY": "kentucky", "LA": "louisiana", "ME": "maine", "MD": "maryland", "MA": "massachusetts", "MI": "michigan", "MN": "minnesota",
        "MS": "mississippi", "MO": "missouri", "MT": "montana", "NE": "nebraska", "NV": "nevada", "NH": "new hampshire", "NJ": "new jersey", "NM": "new mexico", "NY": "new york", "NC": "north carolina", "ND": "north dakota",
        "OH": "ohio", "OK": "oklahoma", "OR": "oregon", "PA": "pennsylvania", "RI": "rhode island", "SC": "south carolina", "SD": "south dakota", "TN": "tennessee", "TX": "texas", "UT": "utah", "VT": "vermont", "VA": "virginia",
        "WA": "washington", "WV": "west virginia", "WI": "wisconsin", "WY": "wyoming", "PR": "puerto rico",
        "AB": "alberta", "BC": "british columbia", "MB": "manitoba", "NB": "new brunswick", "NL": "newfoundland and labrador", "NS": "nova scotia", "ON": "ontario", "PE": "prince edward island", "QC": "quebec", "SK": "saskatchewan",
        "NSW": "new south wales", "VIC": "victoria", "QLD": "queensland", "TAS": "tasmania", "ACT": "australian capital territory",
    ]
    private static let stateNames = Set(states.values)
    private static let countries: Set<String> = [
        "usa", "u.s.a.", "us", "u.s.", "united states", "united states of america", "uk", "u.k.", "united kingdom", "england", "scotland", "wales", "ireland", "canada", "australia", "new zealand", "brazil", "brasil", "mexico", "méxico",
        "germany", "deutschland", "france", "spain", "españa", "italy", "italia", "portugal", "netherlands", "belgium", "switzerland", "austria", "sweden", "norway", "denmark", "finland", "poland", "japan", "china", "india", "singapore",
    ]

    private func written(_ r: Range<Int>) -> String { p.written(r) }
    /// A comma or the end of a line, or nothing, before what comes next
    private func past(_ i: Int) -> Int { p.sign(i) == "," && p.joined(i) ? i + 1 : i }
    private func isPart(_ i: Int) -> Bool { i < p.all.count && (i == 0 || p.sign(i - 1) == "," || p.all[i].line) }
    private func point(_ i: inout Int) { if p.sign(i) == ".", p.joined(i) { i += 1 } }

    /// The street with its number, and the flat in it
    private func street(_ i: inout Int) -> Range<Int>? {
        let from = i
        var k = i
        if p.isOneOf(k, PlaceFinder.before), p.all[k].capital {
            k += 1; point(&k)
            let name = k
            while k < p.all.count, k < name + 6, p.all[k].kind == .word, p.all[k].gap, !p.all[k].line { k += 1 }
            guard k > name else { return nil }
            if let n = p.number(past(k)), n.digits <= 5 { i = past(k) + 1; return from..<i }
            return nil
        }
        guard p.number(k).map({ $0.digits <= 6 }) ?? (p.isOneOf(k, PlaceFinder.numbers) && p.all[k].capital) else { return nil }
        k += 1
        if p.joined(k), p.all[k].kind == .word, p.all[k].digits == 1 { k += 1 }
        let name = k
        var end: Int?
        while k < p.all.count, k < name + 7, !p.all[k].line, p.all[k].gap || end == nil && p.all[k].kind == .word && k > name && p.number(k - 1) != nil {
            let one = p.all[k]
            if one.kind == .word, one.capital, k > name, PlaceFinder.ways.contains(one.text) { end = k + 1 } else if end != nil { break }
            guard one.kind == .word && (one.capital || p.number(k - 1) != nil && !one.gap) || one.kind == .number && one.digits <= 3 else { break }
            k += 1
        }
        guard var e = end else { return nil }
        point(&e)
        if p.isOneOf(e, PlaceFinder.sides), !p.all[e].line { e += 1; point(&e) }
        i = e
        let u = past(e)
        if p.isOneOf(u, PlaceFinder.units) {
            var j = u + 1
            point(&j)
            if p.number(j) != nil || p.all.indices.contains(j) && p.all[j].digits == 1 { j += 1; if p.joined(j), p.all[j].kind == .word { j += 1 }; i = j }
        } else if p.sign(u) == "#", p.number(u + 1) != nil { i = u + 2; if p.joined(i), p.all[i].kind == .word { i += 1 } }
        else if p.number(u) != nil, p.joined(u + 1), p.isOneOf(u + 2, ["floor"]) { i = u + 3 }
        return from..<i
    }
    /// `CA`, `D.C.`, `Illinois`
    private func state(_ i: inout Int) -> Range<Int>? {
        let from = i
        guard i < p.all.count, p.all[i].kind == .word else { return nil }
        if PlaceFinder.states[written(i..<i + 1)] != nil { i += 1; return from..<i }
        if p.word(i) == "d", p.sign(i + 1) == ".", p.word(i + 2) == "c", p.sign(i + 3) == "." { i += 4; return from..<i }
        for n in (1...3).reversed() where i + n <= p.all.count && p.all[i].capital && PlaceFinder.stateNames.contains(written(i..<i + n).lowercased()) { i += n; return from..<i }
        return nil
    }
    private func zip(_ i: inout Int) -> Range<Int>? {
        let from = i
        if let n = p.number(i) {
            guard n.digits == 5 || n.digits == 4, !p.joined(i + 1) || p.all[i + 1].kind == .sign else { return nil }
            i += 1
            if p.sign(i) == "-", p.joined(i), let m = p.number(i + 1), p.joined(i + 1), m.digits == 4 { i += 2 }
            return from..<i
        }
        // `SW1A 2AA`, `M5E 1W7`: letters and digits by turns in two groups
        func group(_ i: inout Int, _ starts: TextPieces.Kind) -> Int? {
            guard i < p.all.count, p.all[i].kind == starts, p.all[i].digits <= 2, p.all[i].kind != .word || p.all[i].capital else { return nil }
            let s = i
            i += 1
            while p.joined(i), p.all[i].kind != .sign, p.all[i].digits <= 2 { i += 1 }
            return p.all[i - 1].at.upperBound - p.all[s].at.lowerBound
        }
        var k = i
        guard let a = group(&k, .word), (2...4).contains(a), k > i + 1, !p.joined(k), let b = group(&k, .number), b == 3, !p.joined(k) || p.all[k].kind == .sign else { return nil }
        i = k
        return from..<i
    }
    private func city(_ i: inout Int) -> Range<Int>? {
        let from = i
        while i < p.all.count, i < from + 4, p.all[i].kind == .word, p.all[i].capital || i > from && p.isOneOf(i, ["de", "do", "da", "dos", "of", "upon", "la", "del"]), i == from || p.all[i].gap && !p.all[i].line {
            // What is the state's or the code's isn't the city's.
            var k = i
            if i > from, state(&k) != nil || zip(&k) != nil { break }
            i += 1
            if p.sign(i) == ".", p.joined(i), p.all[i - 1].digits <= 2 { i += 1 }
        }
        return i > from ? from..<i : nil
    }
    private func country(_ i: inout Int) -> Range<Int>? {
        let from = i
        for n in (1...6).reversed() where i + n <= p.all.count && PlaceFinder.countries.contains(written(i..<i + n).lowercased()) { i += n; return from..<i }
        return nil
    }
    private mutating func address(_ i: inout Int) -> Bool {
        let from = i
        var k = i, parts: [NSTextCheckingKey: String] = [:], box = false
        if p.word(k) == "po" && p.word(k + 1) == "box" || p.word(k) == "p" && p.sign(k + 1) == "." && p.word(k + 2) == "o" && p.word(k + 4) == "box" {
            k += p.word(k) == "po" ? 2 : 5
            guard p.number(k) != nil else { return false }
            k += 1; box = true
            parts[.street] = written(from..<k)
        } else if let s = street(&k) { parts[.street] = written(s) } else { k = from }
        let hasStreet = k > from
        var end = k, j = past(k)
        if hasStreet ? j > k || p.all.indices.contains(k) && (p.all[k].line || p.all[k].capital) : isPart(from) || p.all[from].gap {
            if let c = city(&j) {
                var e = j
                j = past(j)
                let s = state(&j), z = { j = s == nil ? past(e) : j; return zip(&j) }()
                guard hasStreet && (past(k) > k || p.all[k].line || s != nil) || s != nil && (z != nil || p.sign(e) == ",") else { if hasStreet, !box { found.append(NSAddressCheckingResult(p.place(from..<k), parts)); i = k; return true }; return false }
                parts[.city] = written(c)
                if let s { parts[.state] = written(s); e = s.upperBound }
                if let z { parts[.zip] = written(z); e = z.upperBound }
                end = e
                j = past(e)
                if let n = country(&j) { parts[.country] = written(n); end = j }
            }
        }
        guard end > from, hasStreet || parts[.state] != nil else { return false }
        found.append(NSAddressCheckingResult(p.place(from..<end), parts))
        i = end
        return true
    }
    mutating func findAddresses() {
        var i = 0
        while i < p.all.count {
            if p.all[i].gap || p.all[i].kind != .sign && p.all[i - 1].kind == .sign && !["/", "@", ".", "-"].contains(p.all[i - 1].text), address(&i) { continue }
            i += 1
        }
    }

    // MARK: Flights

    /// IATA's letters for the airlines that one flies with most
    private static let lines: Set<String> = [
        "AA", "UA", "DL", "WN", "B6", "AS", "NK", "F9", "HA", "AC", "WS", "BA", "VS", "LH", "AF", "KL", "IB", "AZ", "LX", "OS", "SK", "AY", "TP", "EI", "FR", "U2", "TK", "EK", "QR", "EY", "SQ", "CX", "QF", "NZ", "JL", "NH", "KE", "OZ",
        "CA", "MU", "CZ", "AI", "6E", "LA", "G3", "AD", "AM", "AV", "CM", "AR", "ET", "SA", "MS", "SV", "LY", "TG", "MH", "GA", "VN", "PR", "CI", "BR",
    ]
    mutating func findFlights() {
        var i = 0
        while i < p.all.count {
            defer { i += 1 }
            guard p.all[i].kind == .word, p.all[i].digits == 2, p.all[i].gap, let n = p.number(i + 1), n.digits <= 4, !p.joined(i + 2) || p.all[i + 2].kind == .sign, PlaceFinder.lines.contains(written(i..<i + 1)) else { continue }
            found.append(NSTransitInformationCheckingResult(p.place(i..<i + 2), [.flight: n.text]))
            i += 1
        }
    }
}
