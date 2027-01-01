import CoreLocation

/// Where a test has the phone be.
public final class XCUILocation: NSObject, @unchecked Sendable { public let location: CLLocation; public init(location: CLLocation) { self.location = location } }
extension XCUIDevice {
    private static var held: XCUILocation?
    public var location: XCUILocation? {
        get { Self.held }
        set { Self.held = newValue; XCUIApplication._askAll("place \(Self.words)"); XCUIApplication._askAll("rest") }
    }
    /// As `_WhereItIs` reads it
    static var words: String {
        guard let l = held?.location else { return "" }
        return [l.coordinate.latitude, l.coordinate.longitude, l.altitude, l.horizontalAccuracy, l.verticalAccuracy, l.course, l.courseAccuracy, l.speed, l.speedAccuracy].map { "\($0)" }.joined(separator: ",")
    }
}
