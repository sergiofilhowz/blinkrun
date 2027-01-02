import Contacts
@_spi(Modules) import CoreLocation

// A place with an address as Contacts writes it.

extension CNPostalAddress {
    /// By the keys that a placemark is made with
    @_spi(Modules) public var parts: [String: String] { ["Street": street, "SubLocality": subLocality, "City": city, "SubAdministrativeArea": subAdministrativeArea, "State": state, "ZIP": postalCode, "Country": country, "CountryCode": isoCountryCode].filter { !$0.value.isEmpty } }
}
extension CLPlacemark {
    public convenience init(location: CLLocation, name: String?, postalAddress a: CNPostalAddress?) {
        var all = a?.parts ?? [:]
        all["Name"] = name
        self.init(location, all)
    }
    public var postalAddress: CNPostalAddress? {
        let a = CNMutablePostalAddress()
        a.street = [subThoroughfare, thoroughfare].compactMap { $0 }.joined(separator: " ")
        (a.subLocality, a.city, a.subAdministrativeArea, a.state, a.postalCode, a.country, a.isoCountryCode) = (subLocality ?? "", locality ?? "", subAdministrativeArea ?? "", administrativeArea ?? "", postalCode ?? "", country ?? "", isoCountryCode ?? "")
        return CNPostalAddressFormatter.string(from: a, style: .mailingAddress).isEmpty && a.isoCountryCode.isEmpty ? nil : (a.copy() as? CNPostalAddress)
    }
}
