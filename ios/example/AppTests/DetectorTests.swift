import UIKit
import XCTest

/// What NSDataDetector takes for something to touch.
final class DetectorTests: XCTestCase {
    private func found(_ t: NSTextCheckingResult.CheckingType, _ s: String) throws -> [String] {
        let days = Date.ISO8601FormatStyle(timeZone: .current).year().month().day().time(includingFractionalSeconds: false)
        return try NSDataDetector(types: t.rawValue).matches(in: s, range: NSRange(location: 0, length: s.utf16.count)).map { r in
            let more = r.url?.absoluteString ?? r.phoneNumber ?? r.date?.formatted(days) ?? r.components!.map { "\($0.key.rawValue)=\($0.value)" }.sorted().joined(separator: ";")
            return (s as NSString).substring(with: r.range) + " > " + more
        }
    }
    func testLinks() throws {
        for (s, want) in [
            ("See https://example.com/a, and (https://example.com/b).", ["https://example.com/a > https://example.com/a", "https://example.com/b > https://example.com/b"]),
            ("https://example.com/a_(b)", ["https://example.com/a_(b) > https://example.com/a_(b)"]), ("https://example.com/a(b", ["https://example.com/a > https://example.com/a"]),
            ("http://127.0.0.1:80/", ["http://127.0.0.1:80/ > http://127.0.0.1:80/"]), ("https://", []), ("1https://example.com", ["example.com > https://example.com"]),
            ("example.com", ["example.com > https://example.com"]), ("example.com?a=b", ["example.com > https://example.com"]), ("example.com/(a)", ["example.com/ > https://example.com/"]),
            ("readme.md", []), ("end.It begins", []), ("1.2.3.4", []), ("example.dev", []), ("👍example.com👍", ["example.com > https://example.com"]), ("münchen.de", ["münchen.de > https://xn--mnchen-3ya.de"]),
            ("Write to a@example.com.", ["a@example.com > mailto:a@example.com"]), ("a@example", []), ("a@@example.com", []), ("user@example.zz", ["user@example.zz > mailto:user@example.zz"]),
            ("tel:+15551234567", ["tel:+15551234567 > tel:+15551234567"]), ("myapp:open", []), ("myapp://open/this", ["myapp://open/this > myapp://open/this"]), ("nothing here", []),
        ] { XCTAssertEqual(try found(.link, s), want, s) }
    }
    func testTelephones() throws {
        for s in ["555-1234", "(555) 123-4567", "(555)123-4567", "+1 555 123 4567", "5551234567", "555.123.4567", "1-800-MY-APPLE", "+55 11 91234-5678", "(11) 91234-5678", "020 7946 0958", "1234567", "0011 1 555 123 4567"] { XCTAssertEqual(try found(.phoneNumber, s), ["\(s) > \(s)"]) }
        for s in ["911", "123456", "123456789012", "*123#", "1,234,567", "2027-01-01", "12/31/2027", "1.2.3.4", "$555.12", "tel:5551234"] { XCTAssertEqual(try found(.phoneNumber, s), [], s) }
        XCTAssertEqual(try found(.phoneNumber, "555-1234 ext. 12"), ["555-1234 ext. 12 > 555-1234;12"])
        XCTAssertEqual(try found(.phoneNumber, "555-123-4567 or 555-765-4321"), ["555-123-4567 > 555-123-4567", "555-765-4321 > 555-765-4321"])
    }
    func testDays() throws {
        for (s, want) in [
            ("January 5, 2027", "2027-01-05T12:00:00"), ("Jan 5 2027 at 3:30 PM", "2027-01-05T15:30:00"), ("5 January 2027", "2027-01-05T12:00:00"), ("2027-01-05", "2027-01-05T12:00:00"), ("1/5/27", "2027-01-05T12:00:00"),
            ("15:00 on 5 January 2027", "2027-01-05T15:00:00"), ("January 5, 2027 from 3 to 5 PM", "2027-01-05T15:00:00"),
        ] { XCTAssertEqual(try found(.date, s).map { String($0.prefix(s.count + 22)) }, ["\(s) > \(want)"]) }
        for s in ["1/5", "at 5", "noon", "2027", "January 2027", "one two three"] { XCTAssertEqual(try found(.date, s), [], s) }
        func first(_ s: String) throws -> NSTextCheckingResult? { try NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue).firstMatch(in: s, range: NSRange(location: 0, length: s.utf16.count)) }
        XCTAssertEqual(try first("January 5, 2027 from 3 to 5 PM")?.duration, 7200)
        XCTAssertEqual(try first("January 5, 2027 10:00 EST")?.timeZone?.identifier, "America/New_York")
        XCTAssertEqual(try first("2027-01-05T10:00:00Z")?.date, Date(timeIntervalSince1970: 1_799_143_200))
    }
    func testPlaces() throws {
        for (s, want) in [
            ("1 Infinite Loop, Cupertino, CA 95014", "City=Cupertino;State=CA;Street=1 Infinite Loop;ZIP=95014"), ("One Apple Park Way\nCupertino, CA 95014\nUSA", "City=Cupertino;Country=USA;State=CA;Street=One Apple Park Way;ZIP=95014"),
            ("10 Downing Street, London SW1A 2AA", "City=London;Street=10 Downing Street;ZIP=SW1A 2AA"), ("123 Main St", "Street=123 Main St"), ("Av. Paulista 1578, São Paulo", "City=São Paulo;Street=Av. Paulista 1578"), ("Cupertino, CA", "City=Cupertino;State=CA"),
        ] { XCTAssertEqual(try found(.address, s), ["\(s) > \(want)"]) }
        XCTAssertEqual(try found([.transitInformation, .date], "Flight UA 123 on one day"), ["UA 123 > Flight=123"])
    }
    func testAllTogether() throws {
        XCTAssertEqual(try found([.link, .phoneNumber, .address], "1 Infinite Loop, Cupertino, CA 95014, 555-123-4567, apple.com"), ["1 Infinite Loop, Cupertino, CA 95014 > City=Cupertino;State=CA;Street=1 Infinite Loop;ZIP=95014", "555-123-4567 > 555-123-4567", "apple.com > https://apple.com"])
    }
    /// What an app's own menus send along: names that UIResponder and who stands for it share.
    @MainActor func testWhatAMenuCanDoToATextHasNames() {
        XCTAssertEqual(#selector(UIResponderStandardEditActions.copy(_:)), #selector(UIResponder.copy(_:)))
        XCTAssertEqual(NSStringFromSelector(#selector(UIResponderStandardEditActions.toggleBoldface(_:))), "toggleBoldface:")
        XCTAssertEqual(NSStringFromSelector(#selector(UIResponderStandardEditActions.pasteAndMatchStyle(_:))), "pasteAndMatchStyle:")
        XCTAssertFalse(UIView().canPerformAction(#selector(UIResponderStandardEditActions.paste(_:)), withSender: nil))
    }
}
