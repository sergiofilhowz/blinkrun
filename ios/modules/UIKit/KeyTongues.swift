@_spi(Modules) import Foundation

/// The keys of a language. A phone has the keyboard of the language that it speaks, and beside one that doesn't write Latin letters the English one, which
/// its globe goes to. Keys, their places and what they offer are what Apple's simulator shows; where a comment says so they are what is known of an iPhone.
struct KeyTongue {
    /// The letters of each row
    var rows: [String]
    /// How wide the keys beside the last row are: none as the letters are
    var side: CGFloat? = 45.334
    /// How many keys a whole row has, and after how many keys' widths each row begins, if it isn't in the middle
    var wide = 10, starts: [CGFloat]?
    /// There are large letters, or others that are on the same keys.
    var shifts = true, second: [String]?
    /// The row that what takes letters away is in, the last one
    var erases: Int?
    /// How large the letters are
    var size: CGFloat = 25
    /// What the space bar says of the language, and what the keys to the digits and back from them say
    var sign = "", digits = "123", letters = "ABC"
    /// The digits, and the signs beside them, and those that are behind them
    var numbers = KeyTongue.plain, more = ["[]{}#%^*+=", "_\\|~<>\u{20AC}\u{A3}\u{A5}\u{2022}", ".,?!'"]
    /// What a key offers that is held down, from left to right
    var kin: [String: [[String]]] = [:]
    /// What stands under the digits of a pad
    var under: [String] = ["", "ABC", "DEF", "GHI", "JKL", "MNO", "PQRS", "TUV", "WXYZ"]
    /// There is a key for the signs that stand over letters.
    var marks: String?
    /// Writes from right to left
    var turns = false
    /// The English keyboard is beside it, or it is the one beside another.
    var isPair = false
    /// Its keys are called in English.
    var isEnglish = false

    static let plain = ["1234567890", "-/:;()$&@\"", ".,?!'"]
    static let english = KeyTongue(rows: ["qwertyuiop", "asdfghjkl", "zxcvbnm"], isEnglish: true)
    /// The English one beside another: in most places it is the British one.
    static let second: KeyTongue = {
        var k = english
        k.isPair = own.isPair
        if isBritish { (k.numbers[1], k.more[1]) = ("-/:;()\u{A3}&@\"", "_\\|~<>$\u{20AC}\u{20C1}\u{2022}") }
        return k
    }()
    static let isBritish = own.isPair && !["th", "vi"].contains(code)
    private static let code = Locale(identifier: Locale.preferredLanguages.first ?? "en").language.languageCode?.identifier ?? "en"
    /// The one of the phone's language
    static let own = all[code] ?? english
    static let modes: [String] = {
        let l = Locale(identifier: Locale.preferredLanguages.first ?? "en"), name = l.identifier(.bcp47)
        guard own.isPair else { return [own.isEnglish ? "en-US" : name] }
        return [code == "ar" ? code : name, isBritish ? "en-GB" : "en-US", "emoji"]
    }()
    /// What a voice says that it is
    static var name: String { Locale(identifier: code).localizedString(forLanguageCode: code) ?? code }

    /// Languages that write as in English aren't here; nor are Japanese, Korean and Chinese, whose keys only begin a word that is then chosen.
    private static let all: [String: KeyTongue] = {
        func coin(_ s: String) -> [String] { ["1234567890", "-/:;()\\(s)&@\"", ".,?!'"] }
        func latin(_ a: String, _ b: String, _ c: String, side: CGFloat? = 45.334) -> KeyTongue { KeyTongue(rows: [a, b, c], side: side, wide: max(a.count, b.count)) }
        func pair(_ rows: [String], _ wide: Int = 10, side: CGFloat? = nil, sign: String = "", letters: String, size: CGFloat = 25, _ coin: [String] = plain, _ kin: [String: [[String]]] = [:]) -> KeyTongue {
            KeyTongue(rows: rows, side: side, wide: wide, size: size, sign: sign, letters: letters, numbers: coin, kin: kin, isPair: true)
        }
        let north = latin("qwertyuiopå", "asdfghjklöä", "zxcvbnm", side: 40.667), norse = latin("qwertyuiopå", "asdfghjkløæ", "zxcvbnm", side: 40.667)
        var arabic = pair(["ضصثقفغعهخحج", "شسيبلاتنمكة", "ءظطذدزروى"], 11, side: 44, sign: "ع", letters: "ابج", size: 24, ["١٢٣٤٥٦٧٨٩٠", "-/:؛()£&@”", ".،؟!’"], [
            "ء": [["ء", "أ", "إ", "ئ", "ؤ"]], "ا": [["آ", "إ", "أ", "ا"]], "ب": [["ب", "پ"]], "ج": [["چ", "ج"]], "ز": [["ز", "ژ"]], "ف": [["ف", "ڤ"]], "ك": [["گ", "ك"]], "ل": [["لا", "ل"]], "ه": [["هـ", "ه"]], "و": [["ؤ", "و"]], "ى": [["ئ", "ى"]], "ي": [["ي", "ئ"]],
        ])
        (arabic.starts, arabic.shifts, arabic.digits, arabic.marks, arabic.turns) = ([0, 0, 0], false, "١٢٣", "\u{64B}", true)
        arabic.under = ["", "بتةث", "اء", "سشصض", "دذرز", "جحخ", "نهوي", "فقكلم", "طظعغ"]
        var hebrew = pair(["קראטוןםפ", "שדגכעיחלךף", "זסבהנמצתץ"], side: 43.334, sign: "א", letters: "אבג", size: 24, ["1234567890", "-/:;()₪&@״", ".,?!׳"], [
            "א": [["אָ", "אַ", "א"]], "ב": [["ב", "בּ", "בֿ"]], "ג": [["ג", "ג׳", "גּ"]], "ה": [["ה", "הּ"]], "ו": [["ו", "וֹ", "וֺ", "וּ"]], "י": [["ײַ", "יִ", "יּ", "י"]], "כ": [["כ", "כּ", "כֿ"]], "פ": [["פֿ", "פּ", "פ"]], "ש": [["ש", "שׂ", "שּׂ", "שׁ", "שּׁ"]], "ת": [["תּ", "ת׳", "ת"]],
        ])
        (hebrew.starts, hebrew.shifts, hebrew.erases, hebrew.turns) = ([0.5, 0, 0.5], false, 0, true)
        hebrew.under = ["", "דהו", "אבג", "מנ", "יכל", "זחט", "רשת", "צק", "סעפ"]
        // The second letters of its keys, its money and the letters that lead back to them are what is known of an iPhone; so are the money and the letters that lead back of the others.
        var thai = pair(["ๅ/_ภถุึคตจขช", "ๆไำพะัีรนยบล", "ฟหกดเ้่าสวงฃ", "ผปแอิืทมใฝ"], 12, sign: "ก", letters: "กขค", size: 20, coin("฿"))
        thai.second = ["+๑๒๓๔ู฿๕๖๗๘๙", "๐\"ฎฑธํ๊ณฯญฐ,", "ฤฆฏโฌ็๋ษศซ.ฅ", "()ฉฮฺ์?ฒฬฦ"]
        return [
            "ar": arabic, "he": hebrew, "th": thai,
            "ru": pair(["йцукенгшщзх", "фывапролджэ", "ячсмитьбю"], 11, letters: "АБВ", coin("₽"), ["е": [["е", "ё"]], "ь": [["ь", "ъ"]]]),
            "uk": pair(["йцукенгшщзхї", "фівапролджєʼ", "ячсмитьбюґ"], 12, letters: "АБВ", coin("₴")),
            "el": pair(["ερτυθιοπ´", "ασδφγηξκλ", "ζχψωβνμ"], side: 43.334, letters: "ΑΒΓ", coin("€")),
            "vi": KeyTongue(rows: english.rows, isPair: true), "hi": KeyTongue(rows: english.rows, sign: "EN HI", isEnglish: true),
            "de": latin("qwertzuiopü", "asdfghjklöä", "yxcvbnm"), "fr": latin("azertyuiop", "qsdfghjklm", "wxcvbn´"), "es": latin("qwertyuiop", "asdfghjklñ", "zxcvbnm"),
            "cs": latin("qwertzuiop", "asdfghjkl´", "yxcvbnmˇ", side: nil), "tr": latin("qwertyuıopğü", "asdfghjklşi", "zxcvbnmöç", side: 43.334),
            "sv": north, "fi": north, "nb": norse, "no": norse, "nn": norse, "da": latin("qwertyuiopå", "asdfghjklæø", "zxcvbnm", side: 40.667),
        ]
    }()
}
