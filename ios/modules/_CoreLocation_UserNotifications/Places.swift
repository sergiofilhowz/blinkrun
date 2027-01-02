import CoreLocation
@_spi(Modules) import UserNotifications

/// Rings where the phone comes into a region or leaves it, as the region says.
public final class UNLocationNotificationTrigger: UNNotificationTrigger, WatchingTrigger, @unchecked Sendable {
    public let region: CLRegion
    public init(region r: CLRegion, repeats: Bool) { region = r.copy() as! CLRegion; super.init(repeats) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(region, forKey: "region") }
    public required init?(coder c: NSCoder) { guard let r = c.decodeObject(of: [CLCircularRegion.self, CLBeaconRegion.self], forKey: "region") as? CLRegion else { return nil }; region = r; super.init(coder: c) }
    private final class Ear: NSObject, CLLocationManagerDelegate {
        let manager = CLLocationManager(), rings: () -> Void, region: CLRegion, repeats: Bool
        init(_ r: CLRegion, _ again: Bool, _ f: @escaping () -> Void) { (region, rings, repeats) = (r, f, again); super.init(); manager.delegate = self; manager.startMonitoring(for: r) }
        private func heard(_ r: CLRegion, _ wanted: Bool) { guard wanted, r == region else { return }; rings(); if !repeats { manager.stopMonitoring(for: region) } }
        func locationManager(_ m: CLLocationManager, didEnterRegion r: CLRegion) { heard(r, region.notifyOnEntry) }
        func locationManager(_ m: CLLocationManager, didExitRegion r: CLRegion) { heard(r, region.notifyOnExit) }
    }
    private var ear: Ear?
    @_spi(Modules) public func watch(_ rings: @escaping () -> Void) { ear = Ear(region, repeats, rings) }
}
