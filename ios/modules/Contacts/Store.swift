import Foundation

// The phone's address book: an empty one that is kept with the app, for no other app is here to share it.

@_foreign public enum CNAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized, limited }
@_foreign public enum CNEntityType: Int, Sendable { case contacts }
@_foreign public enum CNContainerType: Int, Sendable { case unassigned = 0, local = 1, exchange = 2, cardDAV = 3 }
extension Notification.Name { public static let CNContactStoreDidChange = Notification.Name("CNContactStoreDidChangeNotification") }
private struct Book: Codable { var people: [Person] = [], groups: [String: String] = [:], members: [String: [String]] = [:] }
private enum Kept {
    static let lock = NSRecursiveLock()
    private static var file: URL { URL(fileURLWithPath: NSHomeDirectory() + "/Library/.contacts") }
    nonisolated(unsafe) private static var held: Book?
    static var all: Book { get { lock.withLock { if held == nil { held = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Book.self, from: $0) } ?? Book() }; return held! } } set { lock.withLock { held = newValue; try? JSONEncoder().encode(newValue).write(to: file) } } }
}
public final class CNContainer: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable { public func copy(with: NSZone? = nil) -> Any { self }; public static var supportsSecureCoding: Bool { true }; public func encode(with: NSCoder) {}; public init?(coder: NSCoder) {}; public let identifier = "local", name = "", type = CNContainerType.local; override init() {}; public class func predicateForContainers(withIdentifiers i: [String]) -> NSPredicate { NSPredicate(value: i.contains("local")) }; public class func predicateForContainerOfContact(withIdentifier: String) -> NSPredicate { NSPredicate(value: true) }; public class func predicateForContainerOfGroup(withIdentifier: String) -> NSPredicate { NSPredicate(value: true) } }
open class CNGroup: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.keep([identifier, name]) }
    public required init?(coder c: NSCoder) { guard let a = c.kept([String].self), a.count == 2 else { return nil }; (identifier, name) = (a[0], a[1]) }
    public func copy(with: NSZone? = nil) -> Any { CNGroup(identifier, name) }
    public func mutableCopy(with: NSZone? = nil) -> Any { CNMutableGroup(identifier, name) }
    public let identifier: String
    open fileprivate(set) var name: String
    fileprivate init(_ i: String, _ n: String) { (identifier, name) = (i, n) }
    public convenience override init() { self.init(UUID().uuidString, "") }
    public class func predicateForGroups(withIdentifiers i: [String]) -> NSPredicate { NSPredicate { g, _ in (g as? CNGroup).map { i.contains($0.identifier) } ?? false } }
    public class func predicateForGroupsInContainer(withIdentifier c: String) -> NSPredicate { NSPredicate(value: c == "local") }
}
public final class CNMutableGroup: CNGroup, @unchecked Sendable { public override var name: String { get { super.name } set { super.name = newValue } } }
public final class CNContactFetchRequest: CNFetchRequest, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.keep(keysOf(keysToFetch), "keys"); c.keep([mutableObjects, unifyResults]); c.encode(sortOrder.rawValue, forKey: "order"); if predicate != nil { unready("keeping a request for contacts with its predicate") } }
    public convenience init?(coder c: NSCoder) { guard let k = c.kept([String].self, "keys"), let b = c.kept([Bool].self), b.count == 2 else { return nil }; self.init(keysToFetch: k); (mutableObjects, unifyResults, sortOrder) = (b[0], b[1], CNContactSortOrder(rawValue: c.decodeInteger(forKey: "order")) ?? .none) }
    public var predicate: NSPredicate?, keysToFetch: [CNKeyDescriptor], mutableObjects = false, unifyResults = true, sortOrder = CNContactSortOrder.none; public init(keysToFetch: [CNKeyDescriptor]) { self.keysToFetch = keysToFetch } }
public final class CNSaveRequest: NSObject, @unchecked Sendable {
    fileprivate var steps: [(inout Book) throws -> Void] = []
    public var transactionAuthor: String?, shouldRefetchContacts = true
    public override init() {}
    public func add(_ c: CNMutableContact, toContainerWithIdentifier: String?) { let c = c; steps.append { b in guard !b.people.contains(where: { $0.id == c.own.id }) else { throw CNError(.insertedRecordAlreadyExists) }; b.people.append(c.own) } }
    public func update(_ c: CNMutableContact) { let c = c; steps.append { b in guard let i = b.people.firstIndex(where: { $0.id == c.own.id }) else { throw CNError(.recordDoesNotExist) }; b.people[i] = c.own } }
    public func delete(_ c: CNMutableContact) { let id = c.own.id; steps.append { b in guard let i = b.people.firstIndex(where: { $0.id == id }) else { throw CNError(.recordDoesNotExist) }; b.people.remove(at: i); b.members = b.members.mapValues { $0.filter { $0 != id } } } }
    public func add(_ g: CNMutableGroup, toContainerWithIdentifier: String?) { steps.append { $0.groups[g.identifier] = g.name } }
    public func update(_ g: CNMutableGroup) { steps.append { $0.groups[g.identifier] = g.name } }
    public func delete(_ g: CNMutableGroup) { steps.append { $0.groups[g.identifier] = nil; $0.members[g.identifier] = nil } }
    public func addMember(_ c: CNContact, to g: CNGroup) { steps.append { $0.members[g.identifier, default: []].append(c.identifier) } }
    public func removeMember(_ c: CNContact, from g: CNGroup) { steps.append { $0.members[g.identifier]?.removeAll { $0 == c.identifier } } }
}
open class CNContactStore: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open class func authorizationStatus(for: CNEntityType) -> CNAuthorizationStatus { switch _Permissions.status("contacts") { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    open func requestAccess(for e: CNEntityType, completionHandler f: @escaping (Bool, (any Error)?) -> Void) { _Permissions.ask("contacts", "Allow “%@” to access your contacts?", reason: "NSContactsUsageDescription", otherwise: true) { yes in DispatchQueue.global().async { f(yes, yes ? nil : CNError(.authorizationDenied)) } } }
    open func requestAccess(for e: CNEntityType) async throws -> Bool { try await withCheckedThrowingContinuation { c in requestAccess(for: e) { yes, error in if let error { c.resume(throwing: error) } else { c.resume(returning: yes) } } } }
    private func may() throws { guard Self.authorizationStatus(for: .contacts) == .authorized else { throw CNError(.authorizationDenied) } }
    private func people(_ p: NSPredicate?) -> [Person] {
        let all = Kept.all
        guard let p else { return all.people }
        guard let m = p as? Meant else { unready("contacts by a predicate that isn't CNContact's own") }
        return all.people.filter { m.f($0) && m.group.map { g in all.members[g]?.contains($0.id) ?? false } != false }
    }
    open func unifiedContacts(matching p: NSPredicate, keysToFetch k: [CNKeyDescriptor]) throws -> [CNContact] { try may(); let keys = CNContact.all(k); return people(p).map { CNContact($0, keys) } }
    open func unifiedContact(withIdentifier i: String, keysToFetch k: [CNKeyDescriptor]) throws -> CNContact { try may(); guard let p = Kept.all.people.first(where: { $0.id == i }) else { throw CNError(.recordDoesNotExist) }; return CNContact(p, CNContact.all(k)) }
    open func unifiedMeContactWithKeys(toFetch: [CNKeyDescriptor]) throws -> CNContact { throw CNError(.recordDoesNotExist) }
    open func enumerateContacts(with r: CNContactFetchRequest, usingBlock f: (CNContact, UnsafeMutablePointer<ObjCBool>) -> Void) throws {
        try may()
        let keys = CNContact.all(r.keysToFetch), order = r.sortOrder == .userDefault ? CNContactSortOrder.familyName : r.sortOrder
        var all = people(r.predicate).map { CNContact($0, nil) }
        if order != .none { let c = CNContact.comparator(forNameSortOrder: order); all.sort { c($0, $1) == .orderedAscending } }
        var stop = ObjCBool(false)
        for c in all { f(r.mutableObjects ? CNMutableContact(c.own, keys) : CNContact(c.own, keys), &stop); if stop.boolValue { return } }
    }
    open func execute(_ r: CNSaveRequest) throws { try may(); var b = Kept.all; for s in r.steps { try s(&b) }; Kept.all = b; DispatchQueue.main.async { NotificationCenter.default.post(name: .CNContactStoreDidChange, object: nil) } }
    open func groups(matching p: NSPredicate?) throws -> [CNGroup] { try may(); return Kept.all.groups.map { CNGroup($0.key, $0.value) }.filter { p?.evaluate(with: $0) != false }.sorted { $0.name < $1.name } }
    open func containers(matching p: NSPredicate?) throws -> [CNContainer] { try may(); return p?.evaluate(with: nil) == false ? [] : [CNContainer()] }
    open func defaultContainerIdentifier() -> String { "local" }
    open var currentHistoryToken: Data? { nil }
}

/// For the screen of the system on which somebody is chosen, which asks nobody.
public func _everybody() -> [CNContact] { Kept.all.people.map { CNContact($0, nil) } }

// MARK: How they are written

@_foreign public enum CNContactFormatterStyle: Int, Sendable { case fullName, phoneticFullName }
open class CNContactFormatter: Formatter, @unchecked Sendable {
    open var style = CNContactFormatterStyle.fullName
    open class func descriptorForRequiredKeys(for s: CNContactFormatterStyle) -> CNKeyDescriptor { Several(["contactType", "namePrefix", "givenName", "middleName", "familyName", "nameSuffix", "nickname", "organizationName", "phoneticGivenName", "phoneticMiddleName", "phoneticFamilyName", "phoneticOrganizationName", "previousFamilyName"]) }
    open class func descriptorForRequiredKeysForNameOrder() -> CNKeyDescriptor { descriptorForRequiredKeys(for: .fullName) }
    open class func descriptorForRequiredKeysForDelimiter() -> CNKeyDescriptor { descriptorForRequiredKeys(for: .fullName) }
    open class func string(from c: CNContact, style s: CNContactFormatterStyle) -> String? {
        func w(_ k: String) -> String? { c.need(k); return c.own.words[k].flatMap { $0.isEmpty ? nil : $0 } }
        guard s == .fullName else { let all = [w("phoneticGivenName"), w("phoneticMiddleName"), w("phoneticFamilyName")].compactMap { $0 }; return all.isEmpty ? nil : all.joined(separator: " ") }
        if c.own.type == .organization, let o = w("organizationName") { return o }
        let name = PersonNameComponentsFormatter.localizedString(from: PersonNameComponents(namePrefix: w("namePrefix"), givenName: w("givenName"), middleName: w("middleName"), familyName: w("familyName"), nameSuffix: w("nameSuffix")), style: .long)
        return name.isEmpty ? w("nickname") ?? w("organizationName") : name
    }
    open func string(from c: CNContact) -> String? { Self.string(from: c, style: style) }
    /// Each part of the name says which one it is.
    open class func attributedString(from c: CNContact, style s: CNContactFormatterStyle, defaultAttributes a: [AnyHashable: Any]? = nil) -> NSAttributedString? { string(from: c, style: s).map { told($0, a, CNContactPropertyAttribute, (s == .fullName ? ["namePrefix", "givenName", "middleName", "familyName", "nameSuffix", "nickname", "organizationName"] : ["phoneticGivenName", "phoneticMiddleName", "phoneticFamilyName"]).map { ($0, c.own.words[$0] ?? "") }) } }
    open func attributedString(from c: CNContact, defaultAttributes a: [AnyHashable: Any]? = nil) -> NSAttributedString? { Self.attributedString(from: c, style: style, defaultAttributes: a) }
    private static func isEastern(_ c: CNContact) -> Bool { ((c.own.words["givenName"] ?? "") + (c.own.words["familyName"] ?? "")).unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) || (0x3400...0x9FFF).contains($0.value) || (0xAC00...0xD7AF).contains($0.value) } }
    open class func nameOrder(for c: CNContact) -> CNContactDisplayNameOrder { isEastern(c) ? .familyNameFirst : .givenNameFirst }
    open class func delimiter(for c: CNContact) -> String { isEastern(c) ? "" : " " }
    open override func string(for o: Any?) -> String? { (o as? CNContact).flatMap { string(from: $0) } }
}
@_foreign public enum CNPostalAddressFormatterStyle: Int, Sendable { case mailingAddress }
open class CNPostalAddressFormatter: Formatter, @unchecked Sendable {
    open var style = CNPostalAddressFormatterStyle.mailingAddress
    open class func string(from a: CNPostalAddress, style: CNPostalAddressFormatterStyle) -> String { [a.street, [[a.city, a.state].filter { !$0.isEmpty }.joined(separator: " "), a.postalCode].filter { !$0.isEmpty }.joined(separator: " "), a.country].filter { !$0.isEmpty }.joined(separator: "\n") }
    open func string(from a: CNPostalAddress) -> String { Self.string(from: a, style: style) }
    open class func attributedString(from a: CNPostalAddress, style: CNPostalAddressFormatterStyle, withDefaultAttributes d: [AnyHashable: Any] = [:]) -> NSAttributedString {
        told(string(from: a, style: style), d, CNPostalAddressPropertyAttribute, [("street", a.street), ("city", a.city), ("state", a.state), ("postalCode", a.postalCode), ("country", a.country)]) { [CNPostalAddressLocalizedPropertyNameAttribute: CNPostalAddress.localizedString(forKey: $0)] }
    }
    open func attributedString(from a: CNPostalAddress, withDefaultAttributes d: [AnyHashable: Any] = [:]) -> NSAttributedString { Self.attributedString(from: a, style: style, withDefaultAttributes: d) }
    open override func string(for o: Any?) -> String? { (o as? CNPostalAddress).map { string(from: $0) } }
}
/// A text whose parts say where they are from, one after the other.
private func told(_ s: String, _ usual: [AnyHashable: Any]?, _ name: String, _ parts: [(String, String)], _ more: (String) -> [String: Any] = { _ in [:] }) -> NSAttributedString {
    let t = NSMutableAttributedString(string: s, attributes: Dictionary(uniqueKeysWithValues: (usual ?? [:]).compactMap { k, v in ((k.base as? NSAttributedString.Key) ?? (k.base as? String).map { NSAttributedString.Key($0) }).map { ($0, v) } }))
    var from = 0
    for (k, v) in parts where !v.isEmpty {
        let r = (s as NSString).range(of: v, range: NSRange(location: from, length: (s as NSString).length - from))
        guard r.location != NSNotFound else { continue }
        t.addAttributes(Dictionary(uniqueKeysWithValues: more(k).merging([name: k]) { $1 }.map { (NSAttributedString.Key($0.key), $0.value) }), range: r)
        from = NSMaxRange(r)
    }
    return t
}
/// Cards as other programs read and write them.
open class CNContactVCardSerialization: NSObject {
    private static let kinds = ["phoneNumbers": "TEL", "emailAddresses": "EMAIL", "urlAddresses": "URL", "postalAddresses": "ADR"], labels = ["Home": "HOME", "Work": "WORK", "Mobile": "CELL", "Main": "MAIN", "Other": "OTHER", "Pager": "PAGER"]
    open class func descriptorForRequiredKeys() -> CNKeyDescriptor { Several(["identifier", "contactType", "namePrefix", "givenName", "middleName", "familyName", "nameSuffix", "nickname", "organizationName", "departmentName", "jobTitle", "note", "birthday", "phoneNumbers", "emailAddresses", "urlAddresses", "postalAddresses", "imageData", "imageDataAvailable", "phoneticGivenName", "phoneticFamilyName"]) }
    private static func safe(_ s: String) -> String { s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: ";", with: "\\;").replacingOccurrences(of: ",", with: "\\,").replacingOccurrences(of: "\n", with: "\\n") }
    private static func plain(_ s: String) -> String { var out = "", it = s.makeIterator(); while let c = it.next() { if c == "\\", let n = it.next() { out.append(n == "n" || n == "N" ? "\n" : n) } else { out.append(c) } }; return out }
    private static func parts(_ s: String) -> [String] { var out = [""], it = s.makeIterator(); while let c = it.next() { if c == "\\", let n = it.next() { out[out.count - 1] += "\\" + String(n) } else if c == ";" { out.append("") } else { out[out.count - 1].append(c) } }; return out.map(plain) }
    open class func data(with all: [CNContact]) throws -> Data {
        var out = ""
        func line(_ s: String) { out += s + "\r\n" }
        let v = ProcessInfo.processInfo.operatingSystemVersion
        for c in all {
            let p = c.own
            func w(_ k: String) -> String { safe(p.words[k] ?? "") }
            line("BEGIN:VCARD"); line("VERSION:3.0"); line("PRODID:-//Apple Inc.//iPhone OS \(v.majorVersion).\(v.minorVersion)//EN")
            line("N:\(w("familyName"));\(w("givenName"));\(w("middleName"));\(w("namePrefix"));\(w("nameSuffix"))")
            line("FN:\(safe(CNContactFormatter.string(from: CNContact(p, nil), style: .fullName) ?? ""))")
            if !w("nickname").isEmpty { line("NICKNAME:\(w("nickname"))") }
            if !w("organizationName").isEmpty || !w("departmentName").isEmpty { line("ORG:\(w("organizationName"));\(w("departmentName"))") }
            if !w("jobTitle").isEmpty { line("TITLE:\(w("jobTitle"))") }
            for k in ["emailAddresses", "phoneNumbers", "postalAddresses", "urlAddresses"] { for (i, v) in (p.lists[k] ?? []).enumerated() {
                let label = v.label.map { $0.hasPrefix("_$!<") ? String($0.dropFirst(4).dropLast(4)) : $0 }
                let type = (k == "emailAddresses" ? ";type=INTERNET" : "") + (label.flatMap { labels[$0] }.map { ";type=\($0)" } ?? "") + (k == "phoneNumbers" ? ";type=VOICE" : "") + (i == 0 ? ";type=pref" : "")
                line("\(kinds[k]!)\(type):" + (k == "postalAddresses" ? ";;" + ["street", "city", "state", "postalCode", "country"].map { safe(v.value[$0] ?? "") }.joined(separator: ";") : safe(v.value["v"] ?? "")))
            } }
            if let b = p.birthday, let m = b.month, let d = b.day { line(b.year.map { String(format: "BDAY:%04d-%02d-%02d", $0, m, d) } ?? String(format: "BDAY;X-APPLE-OMIT-YEAR=1604:1604-%02d-%02d", m, d)) }
            if !w("note").isEmpty { line("NOTE:\(w("note"))") }
            if let d = p.image { line("PHOTO;ENCODING=b;TYPE=JPEG:\(d.base64EncodedString())") }
            line("END:VCARD")
        }
        return Data(out.utf8)
    }
    open class func contacts(with d: Data) throws -> [CNContact] {
        // A line that begins with a space goes on with the one before it.
        let text = String(decoding: d, as: UTF8.self).replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\n ", with: "").replacingOccurrences(of: "\n\t", with: "")
        var out: [CNContact] = [], now: Person?
        for l in text.split(separator: "\n") {
            guard let colon = l.firstIndex(of: ":") else { continue }
            let head = l[..<colon].split(separator: ";").map(String.init), value = String(l[l.index(after: colon)...])
            guard let first = head.first else { continue }
            let name = (first.split(separator: ".").last.map(String.init) ?? "").uppercased(), marks = head.dropFirst().flatMap { $0.uppercased().replacingOccurrences(of: "TYPE=", with: "").split(separator: ",").map(String.init) }
            if name == "BEGIN" { now = Person(); continue }
            if name == "END" { if let now { out.append(CNMutableContact(now, nil).copy() as! CNContact) }; now = nil; continue }
            guard now != nil else { continue }
            func put(_ k: String, _ v: String?) { if let v, !v.isEmpty { now!.words[k] = v } }
            let label = labels.first { marks.contains($0.value) }.map { "_$!<\($0.key)>!$_" } ?? (marks.contains("IPHONE") ? "iPhone" : nil)
            let all = parts(value)
            func at(_ i: Int) -> String? { all.indices.contains(i) ? all[i] : nil }
            switch name {
            case "N": put("familyName", at(0)); put("givenName", at(1)); put("middleName", at(2)); put("namePrefix", at(3)); put("nameSuffix", at(4))
            case "NICKNAME": put("nickname", plain(value))
            case "ORG": put("organizationName", at(0)); put("departmentName", at(1))
            case "TITLE": put("jobTitle", plain(value))
            case "NOTE": put("note", plain(value))
            case "TEL", "EMAIL", "URL": now!.lists[kinds.first { $0.value == name }!.key, default: []].append(Person.Labeled(id: UUID().uuidString, label: label, value: ["v": plain(value)]))
            case "ADR": now!.lists["postalAddresses", default: []].append(Person.Labeled(id: UUID().uuidString, label: label, value: ["street": at(2) ?? "", "city": at(3) ?? "", "state": at(4) ?? "", "postalCode": at(5) ?? "", "country": at(6) ?? ""]))
            case "BDAY": let n = value.prefix(10).filter(\.isNumber); if n.count == 8 { let y = Int(n.prefix(4))!; now!.birthday = DateComponents(year: y == 1604 ? nil : y, month: Int(n.dropFirst(4).prefix(2)), day: Int(n.suffix(2))) }
            case "PHOTO": now!.image = Data(base64Encoded: value.filter { !$0.isWhitespace })
            default: break
            }
        }
        guard now == nil, !out.isEmpty || text.isEmpty else { throw CNError(.vCardMalformed) }
        return out
    }
}

/// What is chosen in Settings
open class CNContactsUserDefaults: NSObject, @unchecked Sendable {
    nonisolated(unsafe) private static let only = CNContactsUserDefaults()
    open class func shared() -> CNContactsUserDefaults { only }
    open var sortOrder: CNContactSortOrder { .familyName }
    /// The country of the phone, in small letters
    open var countryCode: String { (Locale.current.region?.identifier ?? "US").lowercased() }
}
