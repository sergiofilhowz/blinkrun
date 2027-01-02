import Foundation
import Testing

/// Which word goes with a number, as Apple's has it (measured in December 2026 and January 2027): the last one, or the last before "of" and
/// the like, by the first number that was put into the text.
struct InflectTests {
    private func said(_ s: String.LocalizationValue) -> String { String(AttributedString(localized: s).characters) }
    @Test func theWordThatGoesWithTheNumber() {
        #expect(said("^[\(2) red cup](inflect: true)") == "2 red cups")
        #expect(said("^[\(0) new message in this folder](inflect: true)") == "0 new messages in this folder")
        #expect(said("^[\(2) cup and saucer](inflect: true)") == "2 cup and saucers")
        #expect(said("^[\(2) hour \(1) minute](inflect: true)") == "2 hour 1 minutes")
        #expect(said("^[\(1) cup, \(2) plate](inflect: true)") == "1 cup, 2 plate")
        #expect(said("^[\(2) day ago](inflect: true)") == "2 day ago")
        #expect(said("^[\(2) person is here](inflect: true)") == "2 person is here")
        #expect(said("^[There are \(2) person](inflect: true)") == "There are 2 people")
        #expect(said("^[\(2) box of chocolate](inflect: true)") == "2 boxes of chocolate")
    }
    @Test func numbersThatCount() {
        #expect([0.0, 0.5, 1.0, -1.0, -2.0].map { said("^[\($0, specifier: "%.1f") cup](inflect: true)") } == ["0.0 cups", "0.5 cups", "1.0 cup", "-1.0 cup", "-2.0 cups"])
        #expect(said("^[\(0.5, format: .percent) cup](inflect: true)") == "50% cups")
        // Only one that was put there
        #expect(said("^[3 cup](inflect: true)") == "3 cup")
        #expect(said("^[\("2") cup](inflect: true)") == "2 cup")
        #expect(said("\(2) ^[cup](inflect: true)") == "2 cup")
    }
    @Test func wordsThatStayOrChangeInTheirOwnWay() {
        let all = ["ox": "oxen", "soliloquy": "soliloquies", "matrix": "matrixes", "cactus": "cactuses", "TV": "TV", "iPhone": "iPhone", "CUP": "CUPS", "min": "min", "yen": "yen", "information": "informations", "sister-in-law": "sister-in-law", "passerby": "passersby", "gâteau": "gâteaux", "people": "people"]
        for (one, many) in all { #expect(said("^[\(2) \(one)](inflect: true)") == "2 \(many)") }
    }
    /// Beside one, what is written of many goes back; words that were put in stay as they are.
    @Test func oneOfMany() {
        #expect(said("^[\(1) cups](inflect: true)") == "1 cup")
        #expect(said("^[\(1) boxes](inflect: true)") == "1 box")
        #expect(said("^[\(1) people](inflect: true)") == "1 person")
        #expect(said("^[\(1) new messages in these folders](inflect: true)") == "1 new message in these folders")
        #expect(said("^[\(1) \("cups")](inflect: true)") == "1 cups")
    }
    @Test func aNumberIsKnownAsOne() {
        let s = AttributedString(localized: "You have ^[\(3) **new** cup](inflect: true) and \(7) more")
        #expect(s.runs.map { String(s[$0.range].characters) } == ["You have ", "3 new cups", " and ", "7", " more"])
        #expect(s.runs.allSatisfy { $0.languageIdentifier == "en" && $0.inlinePresentationIntent == nil })
        #expect(InflectionRule.canInflect(language: "pt-BR") && !InflectionRule.canInflect(language: "ja"))
    }
}
