@_spi(Modules) import DataDetection
import Foundation

// What somebody could take out of the words on the clipboard, asked for by the names of a value's members

extension UIPasteboard {
    public struct DetectedValues: @unchecked Sendable {
        public fileprivate(set) var patterns: Set<PartialKeyPath<DetectedValues>> = []
        public fileprivate(set) var probableWebURL = "", probableWebSearch = "", number: Double?
        public fileprivate(set) var links: [DDMatchLink] = [], phoneNumbers: [DDMatchPhoneNumber] = [], emailAddresses: [DDMatchEmailAddress] = [], postalAddresses: [DDMatchPostalAddress] = [], calendarEvents: [DDMatchCalendarEvent] = []
        public fileprivate(set) var shipmentTrackingNumbers: [DDMatchShipmentTrackingNumber] = [], flightNumbers: [DDMatchFlightNumber] = [], moneyAmounts: [DDMatchMoneyAmount] = []
    }
    public typealias Patterns = Set<PartialKeyPath<DetectedValues>>
    private func found(_ all: Patterns, in one: Int) -> DetectedValues {
        var out = DetectedValues()
        let item = items.indices.contains(one) ? items[one] : [:]
        guard let s = ((item["public.utf8-plain-text"] ?? item["public.text"]) as? String ?? (item["public.url"] as? URL)?.absoluteString)?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return out }
        let had = found(in: s)
        if all.contains(\.number), let n = had[.number] as? NSNumber { out.number = n.doubleValue; out.patterns.insert(\.number) }
        if all.contains(\.probableWebURL), let u = had[.probableWebURL] as? String { out.probableWebURL = u; out.patterns.insert(\.probableWebURL) }
        if all.contains(\.probableWebSearch), let u = had[.probableWebSearch] as? String { out.probableWebSearch = u; out.patterns.insert(\.probableWebSearch) }
        if all.contains(\.moneyAmounts) || all.contains(\.shipmentTrackingNumbers) { unready("sums of money and the numbers of parcels in what is on the clipboard") }
        let kinds: NSTextCheckingResult.CheckingType = [.link, .phoneNumber, .address, .date, .transitInformation]
        guard !all.isDisjoint(with: [\.links, \.phoneNumbers, \.emailAddresses, \.postalAddresses, \.calendarEvents, \.flightNumbers]), let finds = try? NSDataDetector(types: kinds.rawValue) else { return out }
        for m in finds.matches(in: s, range: NSRange(location: 0, length: s.utf16.count)) {
            let words = (s as NSString).substring(with: m.range)
            switch m.resultType {
            case .link where m.url?.scheme == "mailto": out.emailAddresses.append(DDMatchEmailAddress(words, String(m.url!.absoluteString.dropFirst(7)), nil))
            case .link: if let u = m.url { out.links.append(DDMatchLink(words, u)) }
            case .phoneNumber: out.phoneNumbers.append(DDMatchPhoneNumber(words, m.phoneNumber ?? words, nil))
            case .address: let a = m.addressComponents ?? [:]; out.postalAddresses.append(DDMatchPostalAddress(words, [a[.street], a[.city], a[.state], a[.zip], a[.country]]))
            case .date: out.calendarEvents.append(DDMatchCalendarEvent(words, false, m.date, m.date?.addingTimeInterval(m.duration)))
            case .transitInformation: let c = m.components ?? [:]; out.flightNumbers.append(DDMatchFlightNumber(words, c[.airline] ?? "", c[.flight] ?? ""))
            default: break
            }
        }
        func say(_ k: PartialKeyPath<DetectedValues>, _ has: Bool) { if has, all.contains(k) { out.patterns.insert(k) } }
        say(\.links, !out.links.isEmpty); say(\.phoneNumbers, !out.phoneNumbers.isEmpty); say(\.emailAddresses, !out.emailAddresses.isEmpty)
        say(\.postalAddresses, !out.postalAddresses.isEmpty); say(\.calendarEvents, !out.calendarEvents.isEmpty); say(\.flightNumbers, !out.flightNumbers.isEmpty)
        return out
    }
    private func all(_ k: Patterns, _ s: IndexSet?) -> [DetectedValues] { (s ?? IndexSet(items.indices)).map { found(k, in: $0) } }
    public func detectedPatterns(for k: Patterns) async throws -> Patterns { found(k, in: 0).patterns }
    public func detectedPatterns(for k: Patterns, inItemSet s: IndexSet?) async throws -> [Patterns] { all(k, s).map(\.patterns) }
    public func detectedValues(for k: Patterns) async throws -> DetectedValues { found(k, in: 0) }
    public func detectedValues(for k: Patterns, inItemSet s: IndexSet?) async throws -> [DetectedValues] { all(k, s) }
    public func detectPatterns(for k: Patterns, completionHandler done: @escaping (Result<Patterns, any Error>) -> Void) { later(found(k, in: 0).patterns, done) }
    public func detectPatterns(for k: Patterns, inItemSet s: IndexSet?, completionHandler done: @escaping (Result<[Patterns], any Error>) -> Void) { later(all(k, s).map(\.patterns), done) }
    public func detectValues(for k: Patterns, completionHandler done: @escaping (Result<DetectedValues, any Error>) -> Void) { later(found(k, in: 0), done) }
    public func detectValues(for k: Patterns, inItemSet s: IndexSet?, completionHandler done: @escaping (Result<[DetectedValues], any Error>) -> Void) { later(all(k, s), done) }
    private func later<T>(_ v: T, _ done: @escaping (Result<T, any Error>) -> Void) { nonisolated(unsafe) let (v, done) = (v, done); DispatchQueue.global().async { done(.success(v)) } }
}
