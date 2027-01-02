import AppIntents
import BackgroundTasks
import Contacts
import CoreHaptics
import CoreMotion
import EventKit
import LocalAuthentication
import MessageUI
import TipKit
import WidgetKit
import XCTest

/// What the phone's own things say on a simulator, which has no hardware and no accounts, and what can be had of them without asking.
@MainActor final class SystemTests: XCTestCase {
    func testWhatIsntThereSaysSo() async throws {
        var e: NSError?
        let c = LAContext()
        XCTAssertFalse(c.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &e))
        XCTAssertEqual(e?.domain, LAErrorDomain)
        XCTAssertEqual(e?.code, LAError.biometryNotEnrolled.rawValue)
        XCTAssertFalse(CMMotionManager().isAccelerometerAvailable)
        XCTAssertFalse(CHHapticEngine.capabilitiesForHardware().supportsHaptics)
        XCTAssertFalse(MFMessageComposeViewController.canSendText())
        XCTAssertFalse(BGTaskScheduler.shared.register(forTaskWithIdentifier: "nobody.knows", using: nil) { _ in })
        let widgets = try await WidgetCenter.shared.currentConfigurations()
        XCTAssertEqual(widgets.count, 0)
        WidgetCenter.shared.reloadAllTimelines()
    }
    func testAContactIsWritten() throws {
        let c = CNMutableContact()
        (c.givenName, c.familyName, c.organizationName) = ("Ada", "Lovelace", "Engines")
        c.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: "+1 555 0100"))]
        c.birthday = DateComponents(year: 1815, month: 12, day: 10)
        XCTAssertEqual(CNContactFormatter.string(from: c, style: .fullName), "Ada Lovelace")
        XCTAssertEqual(CNLabeledValue<NSString>.localizedString(forLabel: CNLabelPhoneNumberMobile), "mobile")
        let again = try XCTUnwrap(CNContactVCardSerialization.contacts(with: CNContactVCardSerialization.data(with: [c])).first)
        XCTAssertEqual([again.givenName, again.familyName, again.organizationName], ["Ada", "Lovelace", "Engines"])
        XCTAssertEqual(again.phoneNumbers.first?.value.stringValue, "+1 555 0100")
        XCTAssertEqual(again.phoneNumbers.first?.label, CNLabelPhoneNumberMobile)
        XCTAssertEqual(again.birthday?.year, 1815)
    }
    func testAnEventIsMadeBeforeAnybodyAllowsIt() {
        let s = EKEventStore(), e = EKEvent(eventStore: s)
        (e.title, e.startDate) = ("Tea", Date(timeIntervalSinceReferenceDate: 0))
        e.endDate = e.startDate.addingTimeInterval(3600)
        e.addRecurrenceRule(EKRecurrenceRule(recurrenceWith: .weekly, interval: 2, daysOfTheWeek: [EKRecurrenceDayOfWeek(.monday)], daysOfTheMonth: nil, monthsOfTheYear: nil, weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: nil, end: EKRecurrenceEnd(occurrenceCount: 3)))
        XCTAssertTrue(e.hasRecurrenceRules)
        XCTAssertEqual(e.recurrenceRules?.first?.interval, 2)
        XCTAssertEqual(e.recurrenceRules?.first?.daysOfTheWeek?.first?.dayOfTheWeek, .monday)
        XCTAssertNil(e.calendar)
        XCTAssertEqual(e.availability, .notSupported)
        XCTAssertThrowsError(try s.save(e, span: .thisEvent)) { XCTAssertEqual(($0 as? EKError)?.code, .noCalendar) }
    }
    struct Greet: AppIntent {
        static let title: LocalizedStringResource = "Greet"
        @Parameter(title: "Name", default: "you") var name: String
        @Parameter(title: "Loud") var loud: Bool?
        func perform() async throws -> some IntentResult & ReturnsValue<String> { .result(value: loud == true ? name.uppercased() : name) }
    }
    func testAnIntentDoesWhatItDoes() async throws {
        var g = Greet()
        let first = try await g.perform().value
        XCTAssertEqual(first, "you")
        (g.name, g.loud) = ("Ada", true)
        let second = try await g.perform().value
        XCTAssertEqual(second, "ADA")
    }
}
