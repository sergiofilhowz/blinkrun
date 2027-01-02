import Contacts
@_spi(Modules) import _Contacts_CoreLocation
import MapKit

extension MKPlacemark {
    public convenience init(coordinate c: CLLocationCoordinate2D, postalAddress a: CNPostalAddress) { self.init(coordinate: c, addressDictionary: a.parts) }
}
