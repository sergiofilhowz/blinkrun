// What C's languages are called, which of them there are, and how each writes a number
import Foundation
func everyLanguageOfC() {
    func said(_ p: UnsafeMutablePointer<CChar>?) -> String { p.map { String(cString: $0) } ?? "nil" }
    let names = "af_ZA am_ET ar_SA be_BY bg_BG ca_ES cs_CZ da_DK de_AT de_CH de_DE el_GR en_AU en_CA en_GB en_IE en_NZ en_US en_IN es_ES es_MX et_EE eu_ES fi_FI fr_BE fr_CA fr_CH fr_FR he_IL hi_IN hr_HR hu_HU hy_AM id_ID is_IS it_CH it_IT ja_JP kk_KZ ko_KR lt_LT lv_LV nb_NO nl_BE nl_NL no_NO pl_PL pt_BR pt_PT ro_RO ru_RU sk_SK sl_SI sr_YU sv_SE th_TH tr_TR uk_UA vi_VN zh_CN zh_HK zh_TW".split(separator: " ").map(String.init)
    for name in names {
        let found = setlocale(LC_NUMERIC, name) != nil, c = localeconv().pointee
        let point = said(c.decimal_point), by = said(c.thousands_sep), sizes = c.grouping.map { p in (0..<strlen(p)).map { Int(p[$0]) } } ?? []
        print("\(name) \(found) \(point)|\(by)|\(sizes)")
        setlocale(LC_NUMERIC, "C")
    }
    for name in ["UTF-8", "en_US.utf8", "fr_FR.ISO8859-1", "fr_FR.ISO8859-15", "fr-FR", "fr", "C.UTF-8", "FR_FR"] { print("\(name) \(said(setlocale(LC_NUMERIC, name)))"); setlocale(LC_NUMERIC, "C") }
    print(said(setlocale(LC_ALL, nil)), said(setlocale(LC_NUMERIC, nil)), said(setlocale(LC_CTYPE, nil)))
    print(said(setlocale(LC_ALL, "fr_FR.UTF-8")), said(setlocale(LC_ALL, nil)), said(setlocale(LC_TIME, nil)))
    print(said(setlocale(LC_NUMERIC, "de_DE.UTF-8")), said(setlocale(LC_ALL, nil)))
    print(said(setlocale(LC_ALL, "C/C/C/fr_FR.UTF-8/C/C")), said(setlocale(LC_NUMERIC, nil)))
    let a = strtod("1.5", nil), b = atof("2,5"), c = strtof("3,5", nil), d = strtod("1 234,5", nil)
    print(a, b, c, d, Double("1.5") as Any, Double("1,5") as Any, "\(2.5)", String(format: "%.2f", 2.5))
    var text = [CChar](repeating: 0, count: 40)
    withVaList([2.5, 1234567.25]) { _ = vsnprintf(&text, 40, "%.1f %g", $0) }
    print(String(cString: text))
    withVaList([1234567.25, 1234567]) { _ = vsnprintf(&text, 40, "%'.1f %'ld", $0) }
    print(String(cString: text))
    print(NSString(string: "1.5").doubleValue, NSString(string: "1,5").doubleValue, Scanner(string: "1.5").scanDouble() as Any, NumberFormatter.localizedString(from: 1.5, number: .decimal))
    setlocale(LC_ALL, "C")
    print(said(setlocale(LC_ALL, nil)))
}
everyLanguageOfC()
