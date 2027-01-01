import Foundation

/// Which letter of the side index a name goes under, in the language of the app. Only alphabets of Latin letters are known: what begins otherwise goes under #.
@MainActor @preconcurrency open class UILocalizedIndexedCollation: NSObject {
    private static let one = UILocalizedIndexedCollation()
    public class func current() -> Self { one as! Self }
    public required override init() { super.init() }
    open var sectionTitles: [String] { (65...90).map { String(UnicodeScalar($0)) } + ["#"] }
    open var sectionIndexTitles: [String] { sectionTitles }
    open func section(forSectionIndexTitle i: Int) -> Int { i }
    private func name(_ o: Any, _ s: Selector) -> String { ((o as AnyObject) as? NSObject)?.perform(s)?.takeUnretainedValue() as? String ?? "" }
    open func section(for o: Any, collationStringSelector s: Selector) -> Int {
        guard let c = name(o, s).folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: .current).unicodeScalars.first?.value, 97...122 ~= c else { return 26 }
        return Int(c) - 97
    }
    open func sortedArray(from all: [Any], collationStringSelector s: Selector) -> [Any] { all.map { ($0, name($0, s)) }.sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }.map(\.0) }
}
