// What a request says of who asks, and what an answer is when nobody said it: by a file's name, or by its first bytes.

enum Kinds {
    // MARK: Who asks

    /// The app's name and build, as Apple's systems send them; a program without a bundle has none.
    static let agent: String = {
        let info = Bundle.main.infoDictionary ?? [:], name = (info["CFBundleName"] as? String) ?? (info["CFBundleExecutable"] as? String) ?? ProcessInfo.processInfo.processName
        let version = (info["CFBundleVersion"] as? String) ?? "(unknown version)"
        return (name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name) + (version.hasPrefix("(") ? " " : "/") + version + " CFNetwork/3896.200.61 Darwin/27.2.0"
    }()
    /// The first of the user's languages, with what it falls back to; the others aren't told.
    static var languages: String {
        let parts = (Locale.preferredLanguages.first ?? "en-US").split(separator: "-").map(String.init), l = parts[0].lowercased()
        let region = parts.dropFirst().last { $0.count == 2 || $0.count == 3 }?.uppercased(), all: [String]
        switch l {
        case "en":
            switch region {
            case nil, "US", "JP", "PH": all = ["en-US", "en"]
            case "AU", "CA", "IN": all = ["en-\(region!)", "en"]
            case "NZ": all = ["en-NZ", "en-AU", "en"]
            case "SG": all = ["en-SG", "en-GB", "en"]
            case "BR", "IL": all = ["en-GB", "en-US", "en"]
            default: all = ["en-GB", "en"]
            }
        case "es": all = region == nil || region == "ES" ? ["es-ES", "es"] : region == "MX" || region == "US" ? ["es-\(region!)", "es-419", "es"] : ["es-419", "es"]
        case "pt": all = [region == nil || region == "BR" ? "pt-BR" : "pt-PT", "pt"]
        case "fr": all = [region == "CA" ? "fr-CA" : "fr-FR", "fr"]
        case "zh":
            let old = parts.contains("Hant") || ["TW", "HK", "MO"].contains(region ?? "")
            all = old ? (region == "HK" ? ["zh-HK", "zh-Hant"] : region == "MO" ? ["zh-MO", "zh-HK", "zh-Hant"] : ["zh-TW", "zh-Hant"]) : region == "SG" ? ["zh-SG", "zh-CN", "zh-Hans"] : ["zh-CN", "zh-Hans"]
        default:
            // A language that the system isn't shown in has English after it.
            let home = ["de": "DE", "it": "IT", "ko": "KR", "nb": "NO", "nl": "NL", "tr": "TR", "pl": "PL", "uk": "UA", "cs": "CZ", "sv": "SE", "da": "DK", "fi": "FI", "el": "GR", "he": "IL", "hi": "IN", "hu": "HU", "id": "ID", "ms": "MY", "ro": "RO", "sk": "SK", "th": "TH", "vi": "VN", "ca": "ES", "hr": "HR", "sl": "SI"], far = ["bg": "BG", "sr": "RS", "lv": "LV", "et": "EE", "ta": "IN", "te": "IN"]
            all = home[l].map { ["\(l)-\($0)", l] } ?? (["ja", "ru", "ar"].contains(l) ? [l] : (far[l].map { ["\(l)-\($0)"] } ?? []) + [l, "en-US", "en"])
        }
        return all.enumerated().map { $0.offset == 0 ? $0.element : "\($0.element);q=0.\(10 - $0.offset)" }.joined(separator: ",")
    }
    /// An app may not send what anybody can read, but to its own network and where its Info.plist has it. A program without a bundle may.
    static func needsSecurity(_ host: String) -> Bool {
        guard Bundle.main.bundleIdentifier != nil else { return false }
        func yes(_ a: Any?) -> Bool { (a as? Bool) ?? (a as? NSNumber)?.boolValue ?? false }
        let h = host.lowercased(), rules = Bundle.main.infoDictionary?["NSAppTransportSecurity"] as? [String: Any] ?? [:]
        // What is said of one name holds for that one, near or not. A name in capitals is nobody's.
        for (k, v) in rules["NSExceptionDomains"] as? [String: Any] ?? [:] {
            guard let v = v as? [String: Any] else { continue }
            if h == k || yes(v["NSIncludesSubdomains"]) && h.hasSuffix("." + k) { return !yes(v["NSExceptionAllowsInsecureHTTPLoads"]) && !yes(v["NSTemporaryExceptionAllowsInsecureHTTPLoads"]) }
        }
        // Unless it is said to be as strict there
        if isNear(h) { return rules["NSAllowsLocalNetworking"].map { !yes($0) } ?? false }
        // That everything may be loaded doesn't hold where a finer rule is there, whatever that says.
        return !yes(rules["NSAllowsArbitraryLoads"]) || ["NSAllowsLocalNetworking", "NSAllowsArbitraryLoadsInWebContent", "NSAllowsArbitraryLoadsForMedia"].contains { rules[$0] != nil }
    }
    /// Whether a name or an address is of the network that the phone is in: a name of one word or of `.local`, an address that isn't handed out to the world
    private static func isNear(_ h: String) -> Bool {
        guard let a = _Address(h)?.host else { return !h.contains(".") && !h.contains(":") || h.hasSuffix(".local") || h.hasSuffix(".local.") }
        func old(_ b: ArraySlice<UInt8>) -> Bool { let (x, y) = (b.first!, b.dropFirst().first!); return x == 10 || x == 127 || x == 172 && y & 0xf0 == 16 || x == 192 && y == 168 || x == 169 && y == 254 }
        if a.count == 4 { return old(a[...]) }
        if a[0] == 0xfe && a[1] & 0xc0 == 0x80 || a[0] & 0xfe == 0xfc { return true }
        guard a[..<10].allSatisfy({ $0 == 0 }) else { return false }
        return a[10] == 255 && a[11] == 255 ? old(a[12...]) : a[10..<15].allSatisfy { $0 == 0 } && a[15] == 1
    }
    /// Whether this machine has a way to anywhere but itself
    static var isOffline: Bool {
        if _isOffline { return true }
        guard let all = try? String(contentsOfFile: "/proc/net/route", encoding: .utf8) else { return false }
        return all.split(separator: "\n").count < 2 && ((try? String(contentsOfFile: "/proc/net/ipv6_route", encoding: .utf8)) ?? "").split(separator: "\n").allSatisfy { $0.hasSuffix(" lo") }
    }

    // MARK: What has come

    /// How many bytes an answer's head has, with the empty line after it; 0 while it isn't all there. Lines may end without a return.
    static func headEnd(_ b: UnsafeRawBufferPointer, from: inout Int) -> Int {
        var i = from
        while i < b.count {
            if b[i] == 10 {
                if i + 1 < b.count, b[i + 1] == 10 { return i + 2 }
                if i + 2 < b.count, b[i + 1] == 13, b[i + 2] == 10 { return i + 3 }
                if i + 2 >= b.count { break }
            }
            i += 1
        }
        from = i
        return 0
    }
    /// The bytes that `%41` and the like stand for; what isn't one of them stays.
    static func unescaped(_ s: String) -> [UInt8] {
        let b = Array(s.utf8)
        var out: [UInt8] = [], i = 0
        out.reserveCapacity(b.count)
        func digit(_ c: UInt8) -> UInt8? { c >= 48 && c < 58 ? c - 48 : (c | 32) >= 97 && (c | 32) < 103 ? (c | 32) - 87 : nil }
        while i < b.count {
            if b[i] == 37, i + 2 < b.count, let h = digit(b[i + 1]), let l = digit(b[i + 2]) { out.append(h << 4 | l); i += 3 } else { out.append(b[i]); i += 1 }
        }
        return out
    }

    /// By what a file's name ends with; nil when that says nothing.
    static func type(ofFile path: String) -> String? { files[Paths.ext(path).lowercased()] }
    private static let files: [String: String] = {
        var all: [String: String] = [:]
        for line in """
        application/epub+zip epub|application/java-archive jar|application/json json|application/macbinary bin|application/msword doc dot|application/pdf pdf|application/postscript ps|application/rss+xml rss|application/vnd.ms-excel xls|application/vnd.ms-powerpoint pps ppt|application/vnd.oasis.opendocument.presentation odp|application/vnd.oasis.opendocument.spreadsheet ods|application/vnd.oasis.opendocument.text odt|application/vnd.openxmlformats-officedocument.presentationml.presentation pptx|application/vnd.openxmlformats-officedocument.spreadsheetml.sheet xlsx|application/vnd.openxmlformats-officedocument.wordprocessingml.document docx|application/x-7z-compressed 7z|application/x-apple-aspen-config mobileconfig|application/x-apple-diskimage dmg|application/x-bzip2 bz2|application/x-compress z|application/x-gzip gz gzip|application/x-iwork-keynote-sffkey key|application/x-iwork-numbers-sffnumbers numbers|application/x-iwork-pages-sffpages pages|application/x-msdownload exe|application/x-pkcs12 p12 pfx|application/x-tar tar|application/x-webarchive webarchive|application/x-x509-ca-cert cer crt pem|application/x-xz xz|application/x-yaml yaml yml|application/xhtml+xml xhtml|application/xml xml|application/zip zip|audio/aac aac|audio/ac3 ac3|audio/aiff aif aiff|audio/amr amr|audio/basic au|audio/flac flac|audio/midi mid midi|audio/mpeg mp3 mpga|audio/mpegurl m3u m3u8|audio/ogg oga ogg opus|audio/vnd.rn-realaudio ra|audio/vnd.wave wav|audio/x-m4a m4a|audio/x-m4r m4r|font/otf otf|font/ttf ttf|image/avif avif|image/bmp bmp|image/gif gif|image/heic heic|image/heif heif|image/jpeg jpe jpeg jpg|image/png png|image/svg+xml svg svgz|image/tiff tif tiff|image/vnd.adobe.photoshop psd|image/vnd.microsoft.icon ico|image/webp webp|message/rfc822 eml|model/vnd.usdz+zip usdz|multipart/related mht|text/calendar ics|text/css css|text/csv csv|text/html htm html|text/javascript js mjs|text/markdown markdown md|text/php php|text/plain txt|text/rtf rtf|text/tab-separated-values tsv|text/vcard vcard vcf|text/vtt vtt|text/x-perl-script pl|text/x-python-script py|text/x-ruby-script rb|video/3gpp 3gp|video/3gpp2 3g2|video/avi avi|video/mp4 mp4|video/mpeg mpeg mpg|video/ogg ogv|video/quicktime mov qt|video/webm webm|video/x-flv flv|video/x-m4v m4v|video/x-ms-wma wma|video/x-ms-wmv wmv
        """.split(separator: "|") {
            let parts = line.split(separator: " ")
            for p in parts.dropFirst() { all[String(p)] = String(parts[0]) }
        }
        return all
    }()

    /// What is to be looked for in an answer's first bytes: any kind (""), only what isn't text ("text/plain"), or nothing.
    static func guess(_ r: HTTPURLResponse) -> String? {
        if r.value(forHTTPHeaderField: "X-Content-Type-Options")?.lowercased() == "nosniff" { return nil }
        guard let type = r.mimeType, type.contains("/"), type != "unknown/unknown", type != "*/*" else { return "" }
        return type == "text/plain" ? type : nil
    }
    static func type(of b: [UInt8], _ said: String) -> String {
        func has(_ s: String, _ at: Int = 0) -> Bool { let u = Array(s.utf8); return b.count >= at + u.count && b[at..<(at + u.count)].elementsEqual(u) }
        func starts(_ u: [UInt8]) -> Bool { b.starts(with: u) }
        if said.isEmpty {
            // A tag of a page's, after any spaces
            let t = b.drop { $0 == 32 || $0 >= 9 && $0 <= 13 }
            if t.first == 60 {
                let word = String(decoding: t.prefix(16), as: UTF8.self).lowercased()
                if word.hasPrefix("<!--") { return "text/html" }
                if word.hasPrefix("<?xml") { return "text/xml" }
                for tag in ["!doctype html", "html", "head", "title", "body", "script", "iframe", "div", "font", "table", "a", "style", "b", "br", "p", "meta"] where word.hasPrefix("<\(tag) ") || word.hasPrefix("<\(tag)>") { return "text/html" }
            }
            if has("%PDF-") { return "application/pdf" }
            if has("%!PS-Adobe-") { return "application/postscript" }
        }
        if starts([0x89, 80, 78, 71, 13, 10, 26, 10]) { return "image/png" }
        if starts([0xFF, 0xD8, 0xFF]) { return "image/jpeg" }
        if has("GIF87a") || has("GIF89a") { return "image/gif" }
        if has("BM") { return "image/bmp" }
        if starts([0, 0, 1, 0]) { return "image/vnd.microsoft.icon" }
        if has("RIFF"), has("WAVE", 8) { return "audio/wav" }
        if has("FORM"), has("AIFF", 8) { return "audio/aiff" }
        if has("ID3") { return "audio/mpeg" }
        if has("ftyp", 4) {
            if has("mp42", 8) || has("isom", 8) || has("iso2", 8) { return "video/mp4" }
            if has("M4A ", 8) { return "audio/mp4" }
            if has("M4V ", 8) { return "video/m4v" }
            if has("3gp", 8) { return "video/3gpp" }
        }
        if starts([0x1F, 0x8B, 8]) { return "application/x-gzip" }
        if has("PK\u{3}\u{4}") { return "application/zip" }
        // Two bytes that say how a text is written, or nothing that a text hasn't
        if starts([0xFE, 0xFF]) || starts([0xFF, 0xFE]) || starts([0xEF, 0xBB, 0xBF]) { return "text/plain" }
        return b.contains { $0 < 9 || $0 == 11 || $0 > 13 && $0 < 32 && $0 != 27 } ? "application/octet-stream" : "text/plain"
    }
}
