let all = ["en_US","pt_BR","en","ja_JP","en_US@hours=h23","en-GB","zh_Hant_TW","zh-Hans-CN","sr_Latn_RS","en_US_POSIX","pt-br","en_US@calendar=iso8601;currency=EUR","es_419","EN_us","xx_YY","en-US-u-hc-h23","en_DE","de_AT","fr_CA","ar_EG","he_IL","ko_KR","it_IT","ru_RU","hi_IN","pt","pt_PT","nl_NL","sv_SE","pl_PL","tr_TR","en_AU","en_IN","en_CA","es_ES","es_MX","fr_FR","de_DE","zh_CN","uk_UA"]
for l in all {
    let l = Locale(identifier: l); topic = l.identifier + " "
    say("ids", [l.identifier(.bcp47), l.identifier(.cldr), l.identifier(.icu), l.language.maximalIdentifier, l.language.minimalIdentifier])
    say("parts", [l.languageCode, l.regionCode, l.scriptCode, l.variantCode, l.language.languageCode?.identifier, l.language.script?.identifier, l.language.region?.identifier, l.region?.identifier].map { $0 ?? "nil" })
    say("time", [l.hourCycle.rawValue, l.firstDayOfWeek.rawValue, l.measurementSystem.identifier, "\(l.usesMetricSystem)"])
    say("direction", ["\(l.language.characterDirection == .rightToLeft)"])
    if ["sr", "ar", "he", "hi"].contains(l.languageCode) { continue }
    say("money", [l.currencyCode ?? "nil", l.currencySymbol ?? "nil", l.currency?.identifier ?? "nil"])
    say("marks", [l.decimalSeparator, l.groupingSeparator, l.quotationBeginDelimiter, l.quotationEndDelimiter, l.alternateQuotationBeginDelimiter, l.alternateQuotationEndDelimiter].map { $0 ?? "nil" })
}
for l in ["en_US","pt_BR","ja_JP","de_DE","en_US_POSIX","es_ES"] {
    let l = Locale(identifier: l); topic = "names in " + l.identifier + " "
    for i in ["pt_BR","zh_Hant_TW","en","en_GB","es_419","xx","pt_PT","zh_Hans","de_DE","en_US_POSIX","ca_ES"] { say(i, l.localizedString(forIdentifier: i)) }
    say("languages", ["de","pt","xx","ja","yue","pt_BR"].map { l.localizedString(forLanguageCode: $0) ?? "nil" })
    say("regions", ["US","BR","XX","001","419","GB","HK","CI"].map { l.localizedString(forRegionCode: $0) ?? "nil" })
    say("money", ["BRL","USD","XXX","JPY","EUR","ZZZ"].map { l.localizedString(forCurrencyCode: $0) ?? "nil" })
    say("scripts", ["Latn","Hans","Hant","Cyrl"].map { l.localizedString(forScriptCode: $0) ?? "nil" })
}
topic = "written "
for s in ["zh_Hant_TW","zh-Hant-TW","zh_Hans_CN","zh_Hant_HK","zh-Hant","zh_Hant","sr_Latn_RS","sr-Latn-RS","sr_Latn","en_US_POSIX","en-US-POSIX","pt-br","PT-BR","EN","en-gb","no","nb_NO","iw_IL","in_ID","zh-tw","zh","zh_CN","en_US@calendar=iso8601","en-US@hours=h23","en-US-u-hc-h23","pt_BR@currency=EUR","xx-yy","","es-419","ES_419","ja_JP@calendar=japanese","de@collation=phonebook;currency=DEM"] {
    say(s, [Locale(identifier: s).identifier, Locale.canonicalLanguageIdentifier(from: s), NSLocale(localeIdentifier: s).localeIdentifier, Locale(identifier: s).identifier(.bcp47)])
}
topic = "which "
say("same", [Locale(identifier: "en_US") == Locale(identifier: "en-US"), Locale(identifier: "en_us").identifier == "en_US"])
say("canonical", ["en-us","EN_US","pt-BR","zh-tw","iw","no","en_US_posix","zh_Hant-HK"].map { Locale.canonicalIdentifier(from: $0) })
say("canonical language", ["en-us","EN_US","pt_BR","iw","zh_hant_tw"].map { Locale.canonicalLanguageIdentifier(from: $0) })
say("components", Locale.components(fromIdentifier: "zh_Hant_TW@calendar=roc").sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" })
say("identifier", Locale.identifier(fromComponents: ["kCFLocaleLanguageCodeKey": "pt", "kCFLocaleCountryCodeKey": "BR"]))
say("direction", [Locale.characterDirection(forLanguage: "ar") == .rightToLeft, Locale.characterDirection(forLanguage: "en") == .leftToRight])
say("regions", [Locale.Region("BR").identifier, Locale.LanguageCode("pt").identifier, "\(Locale.Region("BR").isISORegion)", "\(Locale.Region("XQ").isISORegion)"])
say("equivalent", [Locale.Language(identifier: "zh-TW").isEquivalent(to: .init(identifier: "zh-Hant-TW")), Locale.Language(identifier: "en").isEquivalent(to: .init(identifier: "pt"))])
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
trying("coded") { String(decoding: try e.encode(Locale(identifier: "pt_BR")), as: UTF8.self) }
trying("read") { try JSONDecoder().decode(Locale.self, from: Data("{\"identifier\":\"pt_BR\"}".utf8)).identifier }
