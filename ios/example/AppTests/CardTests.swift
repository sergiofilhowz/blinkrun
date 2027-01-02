import Contacts
import XCTest

/// What people's cards are made of.
final class CardTests: XCTestCase {
    private func again<T: NSObject & NSSecureCoding>(_ o: T) throws -> T { try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: NSKeyedArchiver.archivedData(withRootObject: o, requiringSecureCoding: true))) }
    func testACardIsKept() throws {
        let c = CNMutableContact(), a = CNMutablePostalAddress()
        (c.givenName, c.familyName, c.birthday) = ("Anna", "Haro", DateComponents(year: 1985, month: 8, day: 29))
        (a.street, a.city, a.isoCountryCode) = ("1001 Leavenworth Street", "Sausalito", "us")
        c.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: "555-522-8243"))]
        c.postalAddresses = [CNLabeledValue(label: CNLabelHome, value: a)]
        let two = try again(c.copy() as! CNContact)
        XCTAssertEqual([two.givenName, two.familyName, two.identifier], ["Anna", "Haro", c.identifier])
        XCTAssertEqual(two.birthday?.day, 29)
        XCTAssertEqual(two.phoneNumbers.first?.value, CNPhoneNumber(stringValue: "555-522-8243"))
        XCTAssertEqual(two.postalAddresses.first?.value.city, "Sausalito")
        let v = try again(CNLabeledValue(label: CNLabelContactRelationSister, value: CNContactRelation(name: "Kate")))
        XCTAssertEqual([v.label, v.value.name], [CNLabelContactRelationSister, "Kate"])
    }
    /// Each part of an address and of a name says which it is.
    func testPartsSayWhatTheyAre() throws {
        let a = CNMutablePostalAddress()
        (a.street, a.city, a.state, a.postalCode) = ("1 Main St", "Springfield", "IL", "62701")
        let t = CNPostalAddressFormatter().attributedString(from: a, withDefaultAttributes: [NSAttributedString.Key("own"): 1])
        func part(_ s: String, _ k: String) -> String? { t.attribute(NSAttributedString.Key(k), at: (t.string as NSString).range(of: s).location, effectiveRange: nil) as? String }
        XCTAssertEqual([part("Springfield", CNPostalAddressPropertyAttribute), part("62701", CNPostalAddressPropertyAttribute)], [CNPostalAddressCityKey, CNPostalAddressPostalCodeKey])
        XCTAssertEqual(t.attribute(NSAttributedString.Key("own"), at: 0, effectiveRange: nil) as? Int, 1)
        let c = CNMutableContact()
        (c.givenName, c.familyName) = ("Kate", "Bell")
        let n = try XCTUnwrap(CNContactFormatter().attributedString(from: c))
        XCTAssertEqual(n.string, "Kate Bell")
        XCTAssertEqual(n.attribute(NSAttributedString.Key(CNContactPropertyAttribute), at: 6, effectiveRange: nil) as? String, CNContactFamilyNameKey)
    }
    func testRelativesAndErrors() {
        XCTAssertEqual(CNLabelContactRelationYoungerSister, "_$!<YoungerSister>!$_")
        XCTAssertEqual(CNLabeledValue<NSString>.localizedString(forLabel: CNLabelContactRelationYoungerSister), "younger sister")
        let e = CNError(.recordDoesNotExist, userInfo: [CNErrorUserInfoAffectedRecordIdentifiersKey: ["a"], CNErrorUserInfoKeyPathsKey: ["givenName"]])
        XCTAssertEqual([e.affectedRecordIdentifiers, e.keyPaths], [["a"], ["givenName"]])
    }
}
