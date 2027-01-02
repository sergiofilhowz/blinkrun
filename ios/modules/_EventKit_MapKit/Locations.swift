import EventKit
import MapKit

extension EKStructuredLocation {
    public convenience init(mapItem i: MKMapItem) { self.init(title: i.name ?? ""); geoLocation = i.placemark.location }
}
