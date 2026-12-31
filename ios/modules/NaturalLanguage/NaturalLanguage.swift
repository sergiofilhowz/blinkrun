@_exported import BlinkrunFoundation
public struct NLLanguage: Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let undetermined = Self("und"), english = Self("en"), portuguese = Self("pt"), spanish = Self("es"), french = Self("fr"), german = Self("de"), italian = Self("it"), japanese = Self("ja"), korean = Self("ko"), simplifiedChinese = Self("zh-Hans"), traditionalChinese = Self("zh-Hant"), russian = Self("ru"), arabic = Self("ar"), dutch = Self("nl"), hindi = Self("hi") }
public final class NLLanguageRecognizer: NSObject {
    private var text = ""
    public var languageHints: [NLLanguage: Double] = [:], languageConstraints: [NLLanguage] = []
    public override init() { super.init() }
    public func processString(_ s: String) { text += s }
    public func reset() { text = "" }
    public var dominantLanguage: NLLanguage? { text.isEmpty ? nil : unready("telling which language a text is in") }
    public func languageHypotheses(withMaximum: Int) -> [NLLanguage: Double] { text.isEmpty ? [:] : unready("telling which language a text is in") }
    public class func dominantLanguage(for s: String) -> NLLanguage? { s.isEmpty ? nil : unready("telling which language a text is in") }
}
