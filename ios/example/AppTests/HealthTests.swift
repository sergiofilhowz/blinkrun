import HealthKit
import XCTest

/// What can be said of health before anybody has allowed anything.
final class HealthTests: XCTestCase {
    private let perMinute = HKUnit.count().unitDivided(by: .minute())
    func testUnitsGoIntoEachOther() {
        XCTAssertEqual(HKUnit(from: "count/min"), perMinute)
        XCTAssertEqual(HKUnit(from: "mg/dL").unitString, "mg/dL")
        XCTAssertEqual(HKQuantity(unit: .pound(), doubleValue: 150).doubleValue(for: .gramUnit(with: .kilo)), 68.0388555, accuracy: 1e-9)
        XCTAssertEqual(HKQuantity(unit: .degreeFahrenheit(), doubleValue: 98.6).doubleValue(for: .degreeCelsius()), 37, accuracy: 1e-9)
        XCTAssertEqual(HKQuantity(unit: perMinute, doubleValue: 60).doubleValue(for: HKUnit(from: "count/s")), 1, accuracy: 1e-12)
        XCTAssertFalse(HKQuantity(unit: .meter(), doubleValue: 1).is(compatibleWith: .gram()))
        XCTAssertEqual(HKQuantity(unit: .mile(), doubleValue: 1).compare(HKQuantity(unit: .meterUnit(with: .kilo), doubleValue: 1)), .orderedDescending)
    }
    func testATypeKnowsHowManyBecomeOne() {
        XCTAssertEqual(HKQuantityType(.stepCount).aggregationStyle, .cumulative)
        XCTAssertEqual(HKQuantityType(.bodyMass).aggregationStyle, .discreteArithmetic)
        XCTAssertTrue(HKQuantityType(.heartRate).is(compatibleWith: perMinute))
        XCTAssertNil(HKObjectType.quantityType(forIdentifier: HKQuantityTypeIdentifier(rawValue: "nothing")))
        XCTAssertEqual(Set<HKObjectType>([HKQuantityType(.stepCount), HKQuantityType(.stepCount), .workoutType()]).count, 2)
    }
    func testASampleIsKeptAsItWas() throws {
        let t = Date(timeIntervalSinceReferenceDate: 800_000_000), s = HKQuantitySample(type: HKQuantityType(.bodyMass), quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: 70), start: t, end: t, metadata: [HKMetadataKeyWasUserEntered: true])
        let back = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: HKQuantitySample.self, from: NSKeyedArchiver.archivedData(withRootObject: s, requiringSecureCoding: true)))
        XCTAssertEqual(back.uuid, s.uuid)
        XCTAssertEqual(back.quantity, s.quantity)
        XCTAssertEqual(back.startDate, t)
        XCTAssertEqual(back.metadata?[HKMetadataKeyWasUserEntered] as? Bool, true)
        XCTAssertTrue(HKQuery.predicateForSamples(withStart: t, end: t.addingTimeInterval(1)).evaluate(with: s))
        XCTAssertFalse(HKQuery.predicateForSamples(withStart: t.addingTimeInterval(1), end: nil).evaluate(with: s))
    }
    func testPausesAreNoPartOfAWorkout() {
        let t = Date(timeIntervalSinceReferenceDate: 800_000_000)
        func event(_ k: HKWorkoutEventType, _ s: Double) -> HKWorkoutEvent { HKWorkoutEvent(type: k, dateInterval: DateInterval(start: t.addingTimeInterval(s), duration: 0), metadata: nil) }
        let w = HKWorkout(activityType: .running, start: t, end: t.addingTimeInterval(600), workoutEvents: [event(.pause, 100), event(.resume, 250)], totalEnergyBurned: HKQuantity(unit: .kilocalorie(), doubleValue: 80), totalDistance: nil, metadata: nil)
        XCTAssertEqual(w.duration, 450, accuracy: 1e-6)
        XCTAssertEqual(w.workoutActivityType, .running)
    }
}
