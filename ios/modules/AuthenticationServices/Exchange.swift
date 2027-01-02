import Foundation
import UIKit

// Passwords and passkeys on their way from one app to another: what is in them, as values. The phone itself carries them, and asks
// its owner to which app, so nothing goes out of this one or comes into it.

public let ASCredentialExchangeActivity = "ASCredentialExchangeActivity", ASCredentialImportToken = "ASCredentialImportToken"

public struct ASExportedCredentialData: Codable, Hashable, Sendable {
    public enum FormatVersion: Int, CaseIterable, Codable, Sendable { case v1 }
    public var accounts: [ASImportableAccount]
    public let formatVersion: FormatVersion, exporterRelyingPartyIdentifier: String, exporterDisplayName: String, timestamp: Date
    public init(accounts: [ASImportableAccount], formatVersion: FormatVersion, exporterRelyingPartyIdentifier: String, exporterDisplayName: String, timestamp: Date) { (self.accounts, self.formatVersion, self.exporterRelyingPartyIdentifier, self.exporterDisplayName, self.timestamp) = (accounts, formatVersion, exporterRelyingPartyIdentifier, exporterDisplayName, timestamp) }
}
public struct ASImportableAccount: Codable, Hashable, Sendable {
    public var id: Data, userName: String, email: String, fullName: String?, collections: [ASImportableCollection], items: [ASImportableItem]
    public init(id: Data, userName: String, email: String, fullName: String? = nil, collections: [ASImportableCollection], items: [ASImportableItem]) { (self.id, self.userName, self.email, self.fullName, self.collections, self.items) = (id, userName, email, fullName, collections, items) }
}
public struct ASImportableLinkedItem: Codable, Hashable, Sendable {
    public var item: Data, account: Data?
    public init(item: Data, account: Data? = nil) { (self.item, self.account) = (item, account) }
}
public struct ASImportableCollection: Codable, Hashable, Sendable {
    public var id: Data, created: Date?, lastModified: Date?, title: String, subtitle: String?, items: [ASImportableLinkedItem], subcollections: [ASImportableCollection]
    public init(id: Data, created: Date?, lastModified: Date?, title: String, subtitle: String? = nil, items: [ASImportableLinkedItem], subcollections: [ASImportableCollection] = []) { (self.id, self.created, self.lastModified, self.title, self.subtitle, self.items, self.subcollections) = (id, created, lastModified, title, subtitle, items, subcollections) }
}
public struct ASImportableItem: Codable, Hashable, Sendable {
    public var id: Data, created: Date?, lastModified: Date?, title: String, subtitle: String?, favorite: Bool, scope: ASImportableCredentialScope?, credentials: [ASImportableCredential], tags: [String], extensions: [ASImportableExtension]
    public init(id: Data, created: Date? = nil, lastModified: Date? = nil, title: String, subtitle: String? = nil, favorite: Bool = false, scope: ASImportableCredentialScope? = nil, credentials: [ASImportableCredential], tags: [String] = [], extensions: [ASImportableExtension] = []) { (self.id, self.created, self.lastModified, self.title, self.subtitle) = (id, created, lastModified, title, subtitle); (self.favorite, self.scope, self.credentials, self.tags, self.extensions) = (favorite, scope, credentials, tags, extensions) }
}
public struct ASImportableCredentialScope: Codable, Hashable, Sendable {
    public struct AndroidAppCertificationFingerprint: Codable, Hashable, Sendable {
        public var fingerprint: Data, hashAlgorithm: String
        public init(fingerprint: Data, hashAlgorithm: String) { (self.fingerprint, self.hashAlgorithm) = (fingerprint, hashAlgorithm) }
    }
    public struct AndroidAppID: Codable, Hashable, Sendable {
        public var bundleID: String, certificate: AndroidAppCertificationFingerprint?, name: String?
        public init(bundleID: String, certificate: AndroidAppCertificationFingerprint?, name: String?) { (self.bundleID, self.certificate, self.name) = (bundleID, certificate, name) }
    }
    public var urls: [URL], androidApps: [AndroidAppID]
    public init(urls: [URL], androidApps: [AndroidAppID] = []) { (self.urls, self.androidApps) = (urls, androidApps) }
}
public struct ASImportableEditableField: Codable, Hashable, Sendable {
    public enum FieldType: String, Codable, Sendable { case string, concealedString, email, number, boolean, date, yearMonth, wifiNetworkSecurityType, subdivisionCode, countryCode }
    public var id: Data?, fieldType: FieldType, value: String, label: String?
    public init(id: Data?, fieldType: FieldType, value: String, label: String? = nil) { (self.id, self.fieldType, self.value, self.label) = (id, fieldType, value, label) }
}
public struct ASImportableFIDO2HMACCredential: Codable, Hashable, Sendable {
    public enum Algorithm: String, Codable, Sendable { case sha256 }
    public var algorithm: Algorithm, credentialWithUV: Data, credentialWithoutUV: Data
    public init(algorithm: Algorithm, credentialWithUV: Data, credentialWithoutUV: Data) { (self.algorithm, self.credentialWithUV, self.credentialWithoutUV) = (algorithm, credentialWithUV, credentialWithoutUV) }
}
public struct ASImportableFIDO2LargeBlob: Codable, Hashable, Sendable {
    public var uncompressedSize: Int, data: Data
    public init(uncompressedSize: Int, data: Data) { (self.uncompressedSize, self.data) = (uncompressedSize, data) }
}
public struct ASImportableFIDO2Extensions: Codable, Hashable, Sendable {
    public var hmacCredentials: ASImportableFIDO2HMACCredential?, largeBlob: ASImportableFIDO2LargeBlob?
    public init(hmacCredentials: ASImportableFIDO2HMACCredential? = nil, largeBlob: ASImportableFIDO2LargeBlob? = nil) { (self.hmacCredentials, self.largeBlob) = (hmacCredentials, largeBlob) }
}
public enum ASImportableExtension: Codable, Hashable, Sendable {
    case shared(Shared)
    public struct Shared: Codable, Hashable, Sendable {
        public struct SharingAccessor: Codable, Hashable, Sendable {
            public enum AccessorType: String, Codable, Sendable { case user, group }
            public enum Permission: String, Codable, Sendable { case read, readSecret, update, create, delete, share, manage }
            public var type: AccessorType, accountID: Data, name: String, permissions: [Permission]
            public init(type: AccessorType, accountID: Data, name: String, permissions: [Permission]) { (self.type, self.accountID, self.name, self.permissions) = (type, accountID, name, permissions) }
        }
        public var accessors: [SharingAccessor]
        public init(accessors: [SharingAccessor]) { self.accessors = accessors }
    }
}
public enum ASImportableCredential: Codable, Hashable, Sendable {
    public typealias Field = ASImportableEditableField
    case basicAuthentication(BasicAuthentication), passkey(Passkey), totp(TOTP), note(Note), creditCard(CreditCard), address(Address), apiKey(APIKey), customFields(CustomFields), driversLicense(DriversLicense), generatedPassword(GeneratedPassword), identityDocument(IdentityDocument), itemReference(ItemReference), passport(Passport), personName(PersonName), sshKey(SSHKey), wifi(WiFi)
    public struct BasicAuthentication: Codable, Hashable, Sendable {
        public var userName: Field?, password: Field?
        public init(userName: Field? = nil, password: Field? = nil) { (self.userName, self.password) = (userName, password) }
    }
    public struct Passkey: Codable, Hashable, Sendable {
        public var credentialID: Data, relyingPartyIdentifier: String, userName: String, userDisplayName: String, userHandle: Data, key: Data, fido2Extensions: ASImportableFIDO2Extensions?
        public init(credentialID: Data, relyingPartyIdentifier: String, userName: String, userDisplayName: String, userHandle: Data, key: Data) { self.init(credentialID: credentialID, relyingPartyIdentifier: relyingPartyIdentifier, userName: userName, userDisplayName: userDisplayName, userHandle: userHandle, key: key, fido2Extensions: nil) }
        public init(credentialID: Data, relyingPartyIdentifier: String, userName: String, userDisplayName: String, userHandle: Data, key: Data, fido2Extensions: ASImportableFIDO2Extensions?) { (self.credentialID, self.relyingPartyIdentifier, self.userName, self.userDisplayName, self.userHandle, self.key, self.fido2Extensions) = (credentialID, relyingPartyIdentifier, userName, userDisplayName, userHandle, key, fido2Extensions) }
    }
    public struct TOTP: Codable, Hashable, Sendable {
        public enum Algorithm: String, Codable, Sendable { case sha1, sha256, sha512 }
        public var secret: Data, period: UInt16, digits: UInt16, userName: String?, algorithm: Algorithm, issuer: String?
        public init(secret: Data, period: UInt16, digits: UInt16, userName: String?, algorithm: Algorithm, issuer: String? = nil) { (self.secret, self.period, self.digits, self.userName, self.algorithm, self.issuer) = (secret, period, digits, userName, algorithm, issuer) }
    }
    public struct Note: Codable, Hashable, Sendable {
        public var content: Field
        public init(content: Field) { self.content = content }
    }
    public struct CreditCard: Codable, Hashable, Sendable {
        public var number: Field?, fullName: Field?, cardType: Field?, verificationNumber: Field?, pin: Field?, expiryDate: Field?, validFrom: Field?
        public init(number: Field?, fullName: Field?, cardType: Field?, verificationNumber: Field?, pin: Field?, expiryDate: Field?, validFrom: Field?) { (self.number, self.fullName, self.cardType, self.verificationNumber, self.pin, self.expiryDate, self.validFrom) = (number, fullName, cardType, verificationNumber, pin, expiryDate, validFrom) }
    }
    public struct Address: Codable, Hashable, Sendable {
        public var streetAddress: Field?, postalCode: Field?, city: Field?, territory: Field?, country: Field?, telephone: Field?
        public init(streetAddress: Field?, postalCode: Field?, city: Field?, territory: Field?, country: Field?, telephone: Field?) { (self.streetAddress, self.postalCode, self.city, self.territory, self.country, self.telephone) = (streetAddress, postalCode, city, territory, country, telephone) }
    }
    public struct APIKey: Codable, Hashable, Sendable {
        public var key: Field?, userName: Field?, keyType: Field?, url: Field?, validFrom: Field?, expiryDate: Field?
        public init(key: Field?, userName: Field?, keyType: Field?, url: Field?, validFrom: Field?, expiryDate: Field?) { (self.key, self.userName, self.keyType, self.url, self.validFrom, self.expiryDate) = (key, userName, keyType, url, validFrom, expiryDate) }
    }
    public struct CustomFields: Codable, Hashable, Sendable {
        public var id: Data?, label: String?, fields: [Field]
        public init(id: Data? = nil, label: String? = nil, fields: [Field]) { (self.id, self.label, self.fields) = (id, label, fields) }
    }
    public struct DriversLicense: Codable, Hashable, Sendable {
        public var fullName: Field?, birthDate: Field?, issueDate: Field?, expiryDate: Field?, issuingAuthority: Field?, territory: Field?, country: Field?, licenseNumber: Field?, licenseClass: Field?
        public init(fullName: Field?, birthDate: Field?, issueDate: Field?, expiryDate: Field?, issuingAuthority: Field?, territory: Field?, country: Field?, licenseNumber: Field?, licenseClass: Field?) { (self.fullName, self.birthDate, self.issueDate, self.expiryDate, self.issuingAuthority) = (fullName, birthDate, issueDate, expiryDate, issuingAuthority); (self.territory, self.country, self.licenseNumber, self.licenseClass) = (territory, country, licenseNumber, licenseClass) }
    }
    public struct GeneratedPassword: Codable, Hashable, Sendable {
        public var password: String
        public init(password: String) { self.password = password }
    }
    public struct IdentityDocument: Codable, Hashable, Sendable {
        public var issuingCountry: Field?, documentNumber: Field?, identificationNumber: Field?, nationality: Field?, fullName: Field?, birthDate: Field?, birthPlace: Field?, sex: Field?, issueDate: Field?, expiryDate: Field?, issuingAuthority: Field?
        public init(issuingCountry: Field?, documentNumber: Field?, identificationNumber: Field?, nationality: Field?, fullName: Field?, birthDate: Field?, birthPlace: Field?, sex: Field?, issueDate: Field?, expiryDate: Field?, issuingAuthority: Field?) { (self.issuingCountry, self.documentNumber, self.identificationNumber, self.nationality, self.fullName, self.birthDate) = (issuingCountry, documentNumber, identificationNumber, nationality, fullName, birthDate); (self.birthPlace, self.sex, self.issueDate, self.expiryDate, self.issuingAuthority) = (birthPlace, sex, issueDate, expiryDate, issuingAuthority) }
    }
    public struct ItemReference: Codable, Hashable, Sendable {
        public var reference: ASImportableLinkedItem
        public init(reference: ASImportableLinkedItem) { self.reference = reference }
    }
    public struct Passport: Codable, Hashable, Sendable {
        public var issuingCountry: Field?, passportType: Field?, passportNumber: Field?, nationalIdentificationNumber: Field?, nationality: Field?, fullName: Field?, birthDate: Field?, birthPlace: Field?, sex: Field?, issueDate: Field?, expiryDate: Field?, issuingAuthority: Field?
        public init(issuingCountry: Field?, passportType: Field?, passportNumber: Field?, nationalIdentificationNumber: Field?, nationality: Field?, fullName: Field?, birthDate: Field?, birthPlace: Field?, sex: Field?, issueDate: Field?, expiryDate: Field?, issuingAuthority: Field?) { (self.issuingCountry, self.passportType, self.passportNumber, self.nationalIdentificationNumber, self.nationality, self.fullName) = (issuingCountry, passportType, passportNumber, nationalIdentificationNumber, nationality, fullName); (self.birthDate, self.birthPlace, self.sex, self.issueDate, self.expiryDate, self.issuingAuthority) = (birthDate, birthPlace, sex, issueDate, expiryDate, issuingAuthority) }
    }
    public struct PersonName: Codable, Hashable, Sendable {
        public var title: Field?, given: Field?, givenInformal: Field?, given2: Field?, surnamePrefix: Field?, surname: Field?, surname2: Field?, credentials: Field?, generation: Field?
        public init(title: Field?, given: Field?, givenInformal: Field?, given2: Field?, surnamePrefix: Field?, surname: Field?, surname2: Field?, credentials: Field?, generation: Field?) { (self.title, self.given, self.givenInformal, self.given2, self.surnamePrefix) = (title, given, givenInformal, given2, surnamePrefix); (self.surname, self.surname2, self.credentials, self.generation) = (surname, surname2, credentials, generation) }
    }
    public struct SSHKey: Codable, Hashable, Sendable {
        public var keyType: String, privateKey: Data, keyComment: String?, creationDate: Field?, expiryDate: Field?, keyGenerationSource: Field?
        public init(keyType: String, privateKey: Data, keyComment: String?, creationDate: Field?, expiryDate: Field?, keyGenerationSource: Field?) { (self.keyType, self.privateKey, self.keyComment, self.creationDate, self.expiryDate, self.keyGenerationSource) = (keyType, privateKey, keyComment, creationDate, expiryDate, keyGenerationSource) }
    }
    public struct WiFi: Codable, Hashable, Sendable {
        public var ssid: Field?, networkSecurityType: Field?, passphrase: Field?, hidden: Field?
        public init(ssid: Field?, networkSecurityType: Field?, passphrase: Field?, hidden: Field? = nil) { (self.ssid, self.networkSecurityType, self.passphrase, self.hidden) = (ssid, networkSecurityType, passphrase, hidden) }
    }
}
public final class ASCredentialExportManager {
    public struct ExportOptions: Codable, Hashable { public let formatVersion: ASExportedCredentialData.FormatVersion }
    public init(presentationAnchor: ASPresentationAnchor) {}
    public func requestExport(for extensionBundleIdentifier: String? = nil) async throws -> ExportOptions { unready("asking which app an app's passwords go to") }
    public func exportCredentials(_ d: ASExportedCredentialData) async throws { unready("handing an app's passwords to another") }
}
/// The phone gives an app a token when another hands it something, and here none has.
public final class ASCredentialImportManager {
    public init() {}
    public func importCredentials(token: UUID) async throws -> ASExportedCredentialData { throw ASAuthorizationError(.credentialImport) }
}
