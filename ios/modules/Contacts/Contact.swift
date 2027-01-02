@_exported import Foundation

// People, and what is known of them.

public typealias CNKeyDescriptor = Any
public let CNErrorDomain = "CNErrorDomain"
public struct CNError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CNErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CNError; case communicationError = 1, dataAccessError = 2, authorizationDenied = 100, noAccessableWritableContainers = 101, unauthorizedKeys = 102, featureDisabledByUser = 103, featureNotAvailable = 104, recordDoesNotExist = 200, insertedRecordAlreadyExists = 201, containmentCycle = 202, containmentScope = 203, parentRecordDoesNotExist = 204, recordIdentifierInvalid = 205, recordNotWritable = 206, parentContainerNotWritable = 207, validationMultipleErrors = 300, validationTypeMismatch = 301, validationConfigurationError = 302, predicateInvalid = 400, policyViolation = 500, clientIdentifierInvalid = 600, clientIdentifierDoesNotExist = 601, clientIdentifierCollision = 602, changeHistoryExpired = 603, changeHistoryInvalidAnchor = 604, changeHistoryInvalidFetchRequest = 605, vCardMalformed = 700, vCardSummarizationError = 701 }
    public init(_ c: Code, userInfo: [String: Any] = [:]) { self.init(_nsError: NSError(domain: Self.errorDomain, code: Int(c.rawValue), userInfo: Self.info(c).merging(userInfo) { $1 })) }
    public static var errorDomain: String { CNErrorDomain }
    public static let communicationError = Code.communicationError, dataAccessError = Code.dataAccessError, noAccessableWritableContainers = Code.noAccessableWritableContainers, unauthorizedKeys = Code.unauthorizedKeys, featureDisabledByUser = Code.featureDisabledByUser, featureNotAvailable = Code.featureNotAvailable, insertedRecordAlreadyExists = Code.insertedRecordAlreadyExists, containmentCycle = Code.containmentCycle, containmentScope = Code.containmentScope, parentRecordDoesNotExist = Code.parentRecordDoesNotExist, recordIdentifierInvalid = Code.recordIdentifierInvalid, recordNotWritable = Code.recordNotWritable, parentContainerNotWritable = Code.parentContainerNotWritable, validationMultipleErrors = Code.validationMultipleErrors, validationTypeMismatch = Code.validationTypeMismatch, validationConfigurationError = Code.validationConfigurationError, predicateInvalid = Code.predicateInvalid, policyViolation = Code.policyViolation, clientIdentifierInvalid = Code.clientIdentifierInvalid, clientIdentifierDoesNotExist = Code.clientIdentifierDoesNotExist, clientIdentifierCollision = Code.clientIdentifierCollision, changeHistoryExpired = Code.changeHistoryExpired, changeHistoryInvalidAnchor = Code.changeHistoryInvalidAnchor, changeHistoryInvalidFetchRequest = Code.changeHistoryInvalidFetchRequest, vCardSummarizationError = Code.vCardSummarizationError
    private static func info(_ code: Code) -> [String: Any] { switch code { case .authorizationDenied: [NSLocalizedDescriptionKey: "Access Denied", NSLocalizedFailureReasonErrorKey: "This application has not been granted permission to access Contacts."]; case .recordDoesNotExist: [NSLocalizedDescriptionKey: "Updated Record Does Not Exist", NSLocalizedFailureReasonErrorKey: "The save request failed because it updates a record that does not exist or has already been deleted."]; default: [:] } }
    public static let authorizationDenied = Code.authorizationDenied, recordDoesNotExist = Code.recordDoesNotExist, vCardMalformed = Code.vCardMalformed
}
@_foreign public enum CNContactType: Int, Sendable, Codable { case person, organization }
@_foreign public enum CNContactSortOrder: Int, Sendable { case none, userDefault, givenName, familyName }
@_foreign public enum CNContactDisplayNameOrder: Int, Sendable { case userDefault, givenNameFirst, familyNameFirst }
public let CNContactIdentifierKey = "identifier", CNContactNamePrefixKey = "namePrefix", CNContactGivenNameKey = "givenName", CNContactMiddleNameKey = "middleName", CNContactFamilyNameKey = "familyName", CNContactPreviousFamilyNameKey = "previousFamilyName", CNContactNameSuffixKey = "nameSuffix", CNContactNicknameKey = "nickname", CNContactOrganizationNameKey = "organizationName", CNContactDepartmentNameKey = "departmentName", CNContactJobTitleKey = "jobTitle", CNContactPhoneticGivenNameKey = "phoneticGivenName", CNContactPhoneticMiddleNameKey = "phoneticMiddleName", CNContactPhoneticFamilyNameKey = "phoneticFamilyName", CNContactPhoneticOrganizationNameKey = "phoneticOrganizationName", CNContactBirthdayKey = "birthday", CNContactNonGregorianBirthdayKey = "nonGregorianBirthday", CNContactNoteKey = "note", CNContactImageDataKey = "imageData", CNContactThumbnailImageDataKey = "thumbnailImageData", CNContactImageDataAvailableKey = "imageDataAvailable", CNContactTypeKey = "contactType", CNContactPhoneNumbersKey = "phoneNumbers", CNContactEmailAddressesKey = "emailAddresses", CNContactPostalAddressesKey = "postalAddresses", CNContactDatesKey = "dates", CNContactUrlAddressesKey = "urlAddresses", CNContactRelationsKey = "contactRelations", CNContactSocialProfilesKey = "socialProfiles", CNContactInstantMessageAddressesKey = "instantMessageAddresses", CNContactPropertyNotFetchedExceptionName = "CNContactPropertyNotFetchedException"
public let CNLabelHome = "_$!<Home>!$_", CNLabelWork = "_$!<Work>!$_", CNLabelSchool = "_$!<School>!$_", CNLabelOther = "_$!<Other>!$_", CNLabelEmailiCloud = "iCloud", CNLabelURLAddressHomePage = "_$!<HomePage>!$_", CNLabelDateAnniversary = "_$!<Anniversary>!$_", CNLabelPhoneNumberiPhone = "iPhone", CNLabelPhoneNumberAppleWatch = "APPLEWATCH", CNLabelPhoneNumberMobile = "_$!<Mobile>!$_", CNLabelPhoneNumberMain = "_$!<Main>!$_", CNLabelPhoneNumberHomeFax = "_$!<HomeFAX>!$_", CNLabelPhoneNumberWorkFax = "_$!<WorkFAX>!$_", CNLabelPhoneNumberOtherFax = "_$!<OtherFAX>!$_", CNLabelPhoneNumberPager = "_$!<Pager>!$_", CNLabelContactRelationMother = "_$!<Mother>!$_", CNLabelContactRelationFather = "_$!<Father>!$_", CNLabelContactRelationParent = "_$!<Parent>!$_", CNLabelContactRelationBrother = "_$!<Brother>!$_", CNLabelContactRelationSister = "_$!<Sister>!$_", CNLabelContactRelationChild = "_$!<Child>!$_", CNLabelContactRelationFriend = "_$!<Friend>!$_", CNLabelContactRelationSpouse = "_$!<Spouse>!$_", CNLabelContactRelationPartner = "_$!<Partner>!$_", CNLabelContactRelationAssistant = "_$!<Assistant>!$_", CNLabelContactRelationManager = "_$!<Manager>!$_", CNLabelContactRelationSon = "_$!<Son>!$_", CNLabelContactRelationDaughter = "_$!<Daughter>!$_"

public final class CNPhoneNumber: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let stringValue: String; public init(stringValue: String) { self.stringValue = stringValue }
    public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { c.keep(stringValue) }; public convenience init?(coder c: NSCoder) { guard let s = c.kept(String.self) else { return nil }; self.init(stringValue: s) }
    public func copy(with: NSZone? = nil) -> Any { self }; var digits: String { String(stringValue.filter(\.isNumber)) }; public override func isEqual(_ o: Any?) -> Bool { (o as? CNPhoneNumber)?.stringValue == stringValue }; public override var hash: Int { stringValue.hash }; public override var description: String { "<CNPhoneNumber: stringValue=\(stringValue)>" } }
public final class CNContactRelation: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let name: String; public init(name: String) { self.name = name }
    public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { c.keep(name) }; public convenience init?(coder c: NSCoder) { guard let s = c.kept(String.self) else { return nil }; self.init(name: s) }
    public func copy(with: NSZone? = nil) -> Any { self }; public override func isEqual(_ o: Any?) -> Bool { (o as? CNContactRelation)?.name == name }; public override var hash: Int { name.hash } }
public let CNSocialProfileServiceFacebook = "Facebook", CNSocialProfileServiceFlickr = "Flickr", CNSocialProfileServiceLinkedIn = "LinkedIn", CNSocialProfileServiceMySpace = "MySpace", CNSocialProfileServiceSinaWeibo = "SinaWeibo", CNSocialProfileServiceTencentWeibo = "TencentWeibo", CNSocialProfileServiceTwitter = "Twitter", CNSocialProfileServiceYelp = "Yelp", CNSocialProfileServiceGameCenter = "GameCenter"
public final class CNSocialProfile: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { c.keep(all) }; public convenience init?(coder c: NSCoder) { guard let a = c.kept([String].self), a.count == 4 else { return nil }; self.init(urlString: a[0], username: a[1], userIdentifier: a[2], service: a[3]) }
    public class func localizedString(forKey k: String) -> String { k == "urlString" ? "URL" : inWords(k.first!.uppercased() + k.dropFirst()) }
    public let urlString: String, username: String, userIdentifier: String, service: String; public init(urlString: String?, username: String?, userIdentifier: String?, service: String?) { (self.urlString, self.username, self.userIdentifier, self.service) = (urlString ?? "", username ?? "", userIdentifier ?? "", service ?? "") }; public func copy(with: NSZone? = nil) -> Any { self }; private var all: [String] { [urlString, username, userIdentifier, service] }; public override func isEqual(_ o: Any?) -> Bool { (o as? CNSocialProfile)?.all == all }; public override var hash: Int { all.hashValue }; public class func localizedString(forService s: String) -> String { s } }
public final class CNInstantMessageAddress: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { c.keep([username, service]) }; public convenience init?(coder c: NSCoder) { guard let a = c.kept([String].self), a.count == 2 else { return nil }; self.init(username: a[0], service: a[1]) }
    public class func localizedString(forKey k: String) -> String { inWords(k.first!.uppercased() + k.dropFirst()) }
    public let username: String, service: String; public init(username: String, service: String) { (self.username, self.service) = (username, service) }; public func copy(with: NSZone? = nil) -> Any { self }; public override func isEqual(_ o: Any?) -> Bool { (o as? CNInstantMessageAddress).map { $0.username == username && $0.service == service } ?? false }; public override var hash: Int { username.hash }; public class func localizedString(forService s: String) -> String { s } }

public let CNPostalAddressStreetKey = "street", CNPostalAddressSubLocalityKey = "subLocality", CNPostalAddressCityKey = "city", CNPostalAddressSubAdministrativeAreaKey = "subAdministrativeArea", CNPostalAddressStateKey = "state", CNPostalAddressPostalCodeKey = "postalCode", CNPostalAddressCountryKey = "country", CNPostalAddressISOCountryCodeKey = "ISOCountryCode"
open class CNPostalAddress: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.keep(parts) }
    public required init?(coder c: NSCoder) { parts = c.kept([String: String].self) ?? [:] }
    fileprivate var parts: [String: String] = [:]
    public override init() { super.init() }
    fileprivate func of(_ k: String) -> String { parts[k] ?? "" }
    open var street: String { of("street") }
    open var subLocality: String { of("subLocality") }
    open var city: String { of("city") }
    open var subAdministrativeArea: String { of("subAdministrativeArea") }
    open var state: String { of("state") }
    open var postalCode: String { of("postalCode") }
    open var country: String { of("country") }
    open var isoCountryCode: String { of("ISOCountryCode") }
    open func copy(with: NSZone? = nil) -> Any { let a = CNPostalAddress(); a.parts = parts; return a }
    open func mutableCopy(with: NSZone? = nil) -> Any { let a = CNMutablePostalAddress(); a.parts = parts; return a }
    open override func isEqual(_ o: Any?) -> Bool { (o as? CNPostalAddress)?.parts.filter { !$0.value.isEmpty } == parts.filter { !$0.value.isEmpty } }
    open override var hash: Int { street.hash ^ city.hash }
    open class func localizedString(forKey k: String) -> String { switch k { case "street": "Street"; case "city": "City"; case "state": "State"; case "postalCode": "ZIP"; case "country": "Country"; default: k } }
    var kept: [String: String] { get { parts } set { parts = newValue } }
}
public final class CNMutablePostalAddress: CNPostalAddress, @unchecked Sendable {
    public override var street: String { get { of("street") } set { parts["street"] = newValue } }
    public override var subLocality: String { get { of("subLocality") } set { parts["subLocality"] = newValue } }
    public override var city: String { get { of("city") } set { parts["city"] = newValue } }
    public override var subAdministrativeArea: String { get { of("subAdministrativeArea") } set { parts["subAdministrativeArea"] = newValue } }
    public override var state: String { get { of("state") } set { parts["state"] = newValue } }
    public override var postalCode: String { get { of("postalCode") } set { parts["postalCode"] = newValue } }
    public override var country: String { get { of("country") } set { parts["country"] = newValue } }
    public override var isoCountryCode: String { get { of("ISOCountryCode") } set { parts["ISOCountryCode"] = newValue } }
}
public final class CNLabeledValue<ValueType: NSObject>: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(identifier, forKey: "identifier"); c.encode(label, forKey: "label"); c.encode(value, forKey: "value") }
    public convenience init?(coder c: NSCoder) {
        guard let v = c.decodeObject(of: [CNPhoneNumber.self, NSString.self, CNPostalAddress.self, CNContactRelation.self, CNSocialProfile.self, CNInstantMessageAddress.self, NSDateComponents.self], forKey: "value") as? ValueType else { return nil }
        self.init((c.decodeObject(of: NSString.self, forKey: "identifier") as String?) ?? UUID().uuidString, c.decodeObject(of: NSString.self, forKey: "label") as String?, v)
    }
    public let identifier: String, label: String?, value: ValueType
    init(_ i: String, _ l: String?, _ v: ValueType) { (identifier, label, value) = (i, l, v) }
    public convenience init(label: String?, value: ValueType) { self.init(UUID().uuidString, label, value) }
    public func settingLabel(_ l: String?) -> Self { Self(identifier, l, value) }
    public func settingValue(_ v: ValueType) -> Self { Self(identifier, label, v) }
    public func settingLabel(_ l: String?, value v: ValueType) -> Self { Self(identifier, l, v) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public class func localizedString(forLabel l: String) -> String {
        guard l.hasPrefix("_$!<"), l.hasSuffix(">!$_") else { return l }
        let own = String(l.dropFirst(4).dropLast(4))
        return switch own { case "HomeFAX": "home fax"; case "WorkFAX": "work fax"; case "OtherFAX": "other fax"; case "HomePage": "homepage"; default: inWords(own) }
    }
    public override func isEqual(_ o: Any?) -> Bool { (o as? CNLabeledValue<ValueType>).map { $0.identifier == identifier && $0.label == label && $0.value.isEqual(value) } ?? false }
    public override var hash: Int { identifier.hash }
}

/// Everything of somebody; a contact that came out of a store knows only what was asked for.
struct Person: Codable, Equatable {
    struct Labeled: Codable, Equatable { var id: String, label: String?, value: [String: String] }
    var id = UUID().uuidString + ":ABPerson", type = CNContactType.person, words: [String: String] = [:], birthday: DateComponents?, other: DateComponents?, image: Data?, thumbnail: Data?, lists: [String: [Labeled]] = [:], dates: [String: [String]] = [:]
}
open class CNContact: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.keep(own); c.keep(keys.map { $0.sorted() }, "keys") }
    public required init?(coder c: NSCoder) { guard let p = c.kept(Person.self) else { return nil }; (own, keys) = (p, (c.kept([String]?.self, "keys") ?? nil).map { Set($0) }) }
    public var shortDebugDescription: String { "<\(type(of: self)): \(own.id)>" }
    var own = Person(), keys: Set<String>?
    public override init() { super.init() }
    init(_ p: Person, _ k: Set<String>?) { (own, keys) = (p, k) }
    func need(_ k: String) { if let keys, !keys.contains(k) { fatalError("CNContactPropertyNotFetchedException: A property was not requested when contact was fetched. (\(k))") } }
    fileprivate func word(_ k: String) -> String { need(k); return own.words[k] ?? "" }
    fileprivate func list<V: NSObject>(_ k: String, _ f: ([String: String]) -> V) -> [CNLabeledValue<V>] { need(k); return (own.lists[k] ?? []).map { CNLabeledValue($0.id, $0.label, f($0.value)) } }
    open var identifier: String { own.id }
    open var id: String { own.id }
    open var contactType: CNContactType { need("contactType"); return own.type }
    open var namePrefix: String { word("namePrefix") }
    open var givenName: String { word("givenName") }
    open var middleName: String { word("middleName") }
    open var familyName: String { word("familyName") }
    open var previousFamilyName: String { word("previousFamilyName") }
    open var nameSuffix: String { word("nameSuffix") }
    open var nickname: String { word("nickname") }
    open var organizationName: String { word("organizationName") }
    open var departmentName: String { word("departmentName") }
    open var jobTitle: String { word("jobTitle") }
    open var phoneticGivenName: String { word("phoneticGivenName") }
    open var phoneticMiddleName: String { word("phoneticMiddleName") }
    open var phoneticFamilyName: String { word("phoneticFamilyName") }
    open var phoneticOrganizationName: String { word("phoneticOrganizationName") }
    open var note: String { word("note") }
    open var imageData: Data? { need("imageData"); return own.image }
    open var thumbnailImageData: Data? { need("thumbnailImageData"); return own.thumbnail ?? own.image }
    open var imageDataAvailable: Bool { need("imageDataAvailable"); return own.image != nil }
    open var birthday: DateComponents? { need("birthday"); return own.birthday }
    open var nonGregorianBirthday: DateComponents? { need("nonGregorianBirthday"); return own.other }
    open var phoneNumbers: [CNLabeledValue<CNPhoneNumber>] { list("phoneNumbers") { CNPhoneNumber(stringValue: $0["v"] ?? "") } }
    open var emailAddresses: [CNLabeledValue<NSString>] { list("emailAddresses") { NSString(string: $0["v"] ?? "") } }
    open var urlAddresses: [CNLabeledValue<NSString>] { list("urlAddresses") { NSString(string: $0["v"] ?? "") } }
    open var postalAddresses: [CNLabeledValue<CNPostalAddress>] { list("postalAddresses") { let a = CNPostalAddress(); a.kept = $0; return a } }
    open var contactRelations: [CNLabeledValue<CNContactRelation>] { list("contactRelations") { CNContactRelation(name: $0["v"] ?? "") } }
    open var socialProfiles: [CNLabeledValue<CNSocialProfile>] { list("socialProfiles") { CNSocialProfile(urlString: $0["url"], username: $0["name"], userIdentifier: $0["id"], service: $0["service"]) } }
    open var instantMessageAddresses: [CNLabeledValue<CNInstantMessageAddress>] { list("instantMessageAddresses") { CNInstantMessageAddress(username: $0["name"] ?? "", service: $0["service"] ?? "") } }
    open var dates: [CNLabeledValue<NSDateComponents>] { list("dates") { v in let d = NSDateComponents(); if let n = v["year"].flatMap({ Int($0) }) { d.year = n }; if let n = v["month"].flatMap({ Int($0) }) { d.month = n }; if let n = v["day"].flatMap({ Int($0) }) { d.day = n }; return d } }
    static func names(_ k: [CNKeyDescriptor]) -> Set<String> { Set(k.flatMap { ($0 as? Several)?.keys ?? [($0 as? String) ?? ($0 as? NSString).map { String($0) } ?? ""] }) }
    static func all(_ k: [CNKeyDescriptor]) -> Set<String> { names(k).union(["identifier"]) }
    open func isKeyAvailable(_ k: String) -> Bool { keys?.contains(k) ?? true }
    open func areKeysAvailable(_ k: [CNKeyDescriptor]) -> Bool { keys.map { Self.names(k).isSubset(of: $0) } ?? true }
    open class func localizedString(forKey k: String) -> String { switch k { case "givenName": "First name"; case "familyName": "Last name"; case "phoneNumbers": "phone"; case "emailAddresses": "email"; case "organizationName": "Company"; default: k } }
    open class func comparator(forNameSortOrder o: CNContactSortOrder) -> Comparator { { a, b in let (a, b) = (a as! CNContact, b as! CNContact); let k = o == .givenName ? ["givenName", "familyName"] : ["familyName", "givenName"]; let (x, y) = (k.map { a.own.words[$0] ?? "" }.joined(separator: " "), k.map { b.own.words[$0] ?? "" }.joined(separator: " ")); return x.localizedStandardCompare(y) } }
    open class func descriptorForAllComparatorKeys() -> CNKeyDescriptor { Several(["givenName", "familyName", "middleName", "organizationName", "contactType", "nickname", "phoneticGivenName", "phoneticFamilyName"]) }
    open func isUnifiedWithContact(withIdentifier i: String) -> Bool { i == own.id }
    open func copy(with: NSZone? = nil) -> Any { CNContact(own, keys) }
    open func mutableCopy(with: NSZone? = nil) -> Any { CNMutableContact(own, keys) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? CNContact)?.own == own }
    open override var hash: Int { own.id.hash }

    // MARK: Who is meant

    open class func predicateForContacts(matchingName s: String) -> NSPredicate { Meant { p in s.split(separator: " ").allSatisfy { w in ["givenName", "middleName", "familyName", "nickname", "organizationName", "phoneticGivenName", "phoneticFamilyName"].contains { (p.words[$0] ?? "").split(separator: " ").contains { $0.range(of: w, options: [.caseInsensitive, .diacriticInsensitive, .anchored]) != nil } } } } }
    open class func predicateForContacts(matchingEmailAddress s: String) -> NSPredicate { Meant { ($0.lists["emailAddresses"] ?? []).contains { $0.value["v"]?.caseInsensitiveCompare(s) == .orderedSame } } }
    /// With or without the code of its country.
    open class func predicateForContacts(matching n: CNPhoneNumber) -> NSPredicate { let w = n.digits; return Meant { ($0.lists["phoneNumbers"] ?? []).contains { let d = CNPhoneNumber(stringValue: $0.value["v"] ?? "").digits; return d == w || min(d.count, w.count) >= 7 && (d.hasSuffix(w) || w.hasSuffix(d)) } } }
    open class func predicateForContacts(withIdentifiers i: [String]) -> NSPredicate { Meant { i.contains($0.id) } }
    open class func predicateForContactsInGroup(withIdentifier g: String) -> NSPredicate { Meant(group: g) { _ in true } }
    open class func predicateForContactsInContainer(withIdentifier c: String) -> NSPredicate { Meant { _ in c == "local" } }
}
extension CNContact: Identifiable {}
final class Several: NSObject, @unchecked Sendable { let keys: [String]; init(_ k: [String]) { keys = k } }
final class Meant: NSPredicate, @unchecked Sendable { let group: String?, f: (Person) -> Bool; init(group: String? = nil, _ f: @escaping (Person) -> Bool) { (self.group, self.f) = (group, f); super.init(value: true) }; required init?(coder: NSCoder) { (group, f) = (nil, { _ in false }); super.init(coder: coder) } }
public final class CNMutableContact: CNContact, @unchecked Sendable {
    private func put<V: NSObject>(_ k: String, _ v: [CNLabeledValue<V>], _ f: (V) -> [String: String]) { own.lists[k] = v.map { Person.Labeled(id: $0.identifier, label: $0.label, value: f($0.value)) } }
    public override var contactType: CNContactType { get { super.contactType } set { own.type = newValue } }
    public override var namePrefix: String { get { super.namePrefix } set { own.words["namePrefix"] = newValue } }
    public override var givenName: String { get { super.givenName } set { own.words["givenName"] = newValue } }
    public override var middleName: String { get { super.middleName } set { own.words["middleName"] = newValue } }
    public override var familyName: String { get { super.familyName } set { own.words["familyName"] = newValue } }
    public override var previousFamilyName: String { get { super.previousFamilyName } set { own.words["previousFamilyName"] = newValue } }
    public override var nameSuffix: String { get { super.nameSuffix } set { own.words["nameSuffix"] = newValue } }
    public override var nickname: String { get { super.nickname } set { own.words["nickname"] = newValue } }
    public override var organizationName: String { get { super.organizationName } set { own.words["organizationName"] = newValue } }
    public override var departmentName: String { get { super.departmentName } set { own.words["departmentName"] = newValue } }
    public override var jobTitle: String { get { super.jobTitle } set { own.words["jobTitle"] = newValue } }
    public override var phoneticGivenName: String { get { super.phoneticGivenName } set { own.words["phoneticGivenName"] = newValue } }
    public override var phoneticMiddleName: String { get { super.phoneticMiddleName } set { own.words["phoneticMiddleName"] = newValue } }
    public override var phoneticFamilyName: String { get { super.phoneticFamilyName } set { own.words["phoneticFamilyName"] = newValue } }
    public override var phoneticOrganizationName: String { get { super.phoneticOrganizationName } set { own.words["phoneticOrganizationName"] = newValue } }
    public override var note: String { get { super.note } set { own.words["note"] = newValue } }
    public override var imageData: Data? { get { super.imageData } set { (own.image, own.thumbnail) = (newValue, nil) } }
    public override var birthday: DateComponents? { get { super.birthday } set { own.birthday = newValue } }
    public override var nonGregorianBirthday: DateComponents? { get { super.nonGregorianBirthday } set { own.other = newValue } }
    public override var phoneNumbers: [CNLabeledValue<CNPhoneNumber>] { get { super.phoneNumbers } set { put("phoneNumbers", newValue) { ["v": $0.stringValue] } } }
    public override var emailAddresses: [CNLabeledValue<NSString>] { get { super.emailAddresses } set { put("emailAddresses", newValue) { ["v": String($0)] } } }
    public override var urlAddresses: [CNLabeledValue<NSString>] { get { super.urlAddresses } set { put("urlAddresses", newValue) { ["v": String($0)] } } }
    public override var postalAddresses: [CNLabeledValue<CNPostalAddress>] { get { super.postalAddresses } set { put("postalAddresses", newValue) { $0.kept } } }
    public override var contactRelations: [CNLabeledValue<CNContactRelation>] { get { super.contactRelations } set { put("contactRelations", newValue) { ["v": $0.name] } } }
    public override var socialProfiles: [CNLabeledValue<CNSocialProfile>] { get { super.socialProfiles } set { put("socialProfiles", newValue) { ["url": $0.urlString, "name": $0.username, "id": $0.userIdentifier, "service": $0.service] } } }
    public override var instantMessageAddresses: [CNLabeledValue<CNInstantMessageAddress>] { get { super.instantMessageAddresses } set { put("instantMessageAddresses", newValue) { ["name": $0.username, "service": $0.service] } } }
    public override var dates: [CNLabeledValue<NSDateComponents>] { get { super.dates } set { put("dates", newValue) { d in var v: [String: String] = [:]; if d.year != NSDateComponentUndefined { v["year"] = "\(d.year)" }; if d.month != NSDateComponentUndefined { v["month"] = "\(d.month)" }; if d.day != NSDateComponentUndefined { v["day"] = "\(d.day)" }; return v } } }
}
