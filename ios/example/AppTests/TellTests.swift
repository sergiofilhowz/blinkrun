import Intents
import LinkPresentation
import WeatherKit
import XCTest

/// What an app tells the system of itself, and asks servers for.
final class TellTests: XCTestCase {
    private final class Sender: NSObject, INSendMessageIntentHandling {
        func handle(intent: INSendMessageIntent, completion: @escaping (INSendMessageIntentResponse) -> Void) { completion(INSendMessageIntentResponse(code: intent.content == nil ? .failure : .success, userActivity: nil)) }
        func resolveContent(for intent: INSendMessageIntent, with completion: @escaping (INStringResolutionResult) -> Void) { completion(intent.content.map { .success(with: $0) } ?? .needsValue()) }
    }
    private func ana() -> INPerson { INPerson(personHandle: INPersonHandle(value: "ana@example.com", type: .emailAddress), nameComponents: nil, displayName: "Ana", image: nil, contactIdentifier: nil, customIdentifier: "ana") }
    func testAHandlerAnswersAnIntent() {
        let i = INSendMessageIntent(recipients: [ana()], outgoingMessageType: .outgoingMessageText, content: "Hi", speakableGroupName: nil, conversationIdentifier: "1", serviceName: nil, sender: nil, attachments: nil), s = Sender()
        s.handle(intent: i) { XCTAssertEqual($0.code, .success) }
        s.resolveContent(for: i) { XCTAssertEqual($0, .success(with: "Hi")); XCTAssertNotEqual($0, .needsValue()) }
        XCTAssertEqual(i.recipients?.first, ana())
        XCTAssertEqual(i.recipients?.first?.displayName, "Ana")
        let n = INInteraction(intent: i, response: nil)
        XCTAssertEqual(n.direction, .unspecified)
        XCTAssertFalse(n.identifier.isEmpty)
    }
    func testAnActivityIsAShortcut() {
        let a = NSUserActivity(activityType: "dev.blinkrun.read")
        XCTAssertTrue(a.isEligibleForHandoff)
        XCTAssertFalse(a.isEligibleForSearch)
        XCTAssertFalse(a.isEligibleForPrediction)
        a.addUserInfoEntries(from: ["page": 3])
        a.suggestedInvocationPhrase = "Read on"
        a.becomeCurrent()
        XCTAssertEqual(a.userInfo?["page"] as? Int, 3)
        XCTAssertEqual(INShortcut(userActivity: a).userActivity?.suggestedInvocationPhrase, "Read on")
        XCTAssertNil(INShortcut(userActivity: a).intent)
        a.invalidate()
    }
    func testALinkKeepsWhatItSays() throws {
        let m = LPLinkMetadata()
        (m.originalURL, m.url, m.title) = (URL(string: "https://example.com"), URL(string: "https://example.com/a"), "An example")
        let back = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: LPLinkMetadata.self, from: NSKeyedArchiver.archivedData(withRootObject: m, requiringSecureCoding: true)))
        XCTAssertEqual(back.title, "An example")
        XCTAssertEqual(back.url, m.url)
        XCTAssertEqual(back.originalURL, m.originalURL)
    }
    func testNobodyAnswersAtAnAddressThatIsNowhere() async {
        do { _ = try await LPMetadataProvider().startFetchingMetadata(for: URL(string: "https://nowhere.invalid")!); XCTFail("it was found") } catch { XCTAssertEqual((error as? LPError)?.code, .metadataFetchFailed) }
    }
    func testWeatherInWords() {
        XCTAssertEqual(WeatherCondition.mostlyCloudy.description, "Mostly Cloudy")
        XCTAssertEqual(Wind.CompassDirection.northNortheast.abbreviation, "NNE")
        XCTAssertTrue(UVIndex.ExposureCategory.high > .moderate)
    }
}
