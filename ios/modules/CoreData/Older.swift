// Names that are there for apps of long ago: numbers that tell one Core Data from another, files beside a store for a search that is gone,
// and the iCloud of before CloudKit, which Apple's has given up too: a store that asks for it is one of this phone alone.

public let NSCoreDataVersionNumber = 1526.0
public let NSCoreDataVersionNumber10_4 = 46.0, NSCoreDataVersionNumber10_4_3 = 77.0, NSCoreDataVersionNumber10_5 = 185.0, NSCoreDataVersionNumber10_5_3 = 190.0, NSCoreDataVersionNumber10_6 = 246.0, NSCoreDataVersionNumber10_6_2 = 250.0, NSCoreDataVersionNumber10_6_3 = 251.0, NSCoreDataVersionNumber10_7 = 358.4, NSCoreDataVersionNumber10_7_2 = 358.12, NSCoreDataVersionNumber10_7_3 = 358.13, NSCoreDataVersionNumber10_7_4 = 358.14, NSCoreDataVersionNumber10_8 = 407.5, NSCoreDataVersionNumber10_8_2 = 407.7, NSCoreDataVersionNumber10_9 = 481.0, NSCoreDataVersionNumber10_9_2 = 481.1, NSCoreDataVersionNumber10_9_3 = 481.3, NSCoreDataVersionNumber10_10 = 526.0, NSCoreDataVersionNumber10_10_2 = 526.1, NSCoreDataVersionNumber10_10_3 = 526.2, NSCoreDataVersionNumber10_11 = 640.0, NSCoreDataVersionNumber10_11_3 = 641.3
public let NSCoreDataVersionNumber_iPhoneOS_3_0 = 241.0, NSCoreDataVersionNumber_iPhoneOS_3_1 = 248.0, NSCoreDataVersionNumber_iPhoneOS_3_2 = 310.2, NSCoreDataVersionNumber_iPhoneOS_4_0 = 320.5, NSCoreDataVersionNumber_iPhoneOS_4_1 = 320.11, NSCoreDataVersionNumber_iPhoneOS_4_2 = 320.15, NSCoreDataVersionNumber_iPhoneOS_4_3 = 320.17, NSCoreDataVersionNumber_iPhoneOS_5_0 = 386.1, NSCoreDataVersionNumber_iPhoneOS_5_1 = 386.5, NSCoreDataVersionNumber_iPhoneOS_6_0 = 419.0, NSCoreDataVersionNumber_iPhoneOS_6_1 = 419.0, NSCoreDataVersionNumber_iPhoneOS_7_0 = 479.1, NSCoreDataVersionNumber_iPhoneOS_7_1 = 479.3, NSCoreDataVersionNumber_iPhoneOS_8_0 = 519.0, NSCoreDataVersionNumber_iPhoneOS_8_3 = 519.15, NSCoreDataVersionNumber_iPhoneOS_9_0 = 640.0, NSCoreDataVersionNumber_iPhoneOS_9_2 = 641.4, NSCoreDataVersionNumber_iPhoneOS_9_3 = 641.6

public let NSExternalRecordsDirectoryOption = "NSExternalRecordsDirectoryOption", NSExternalRecordExtensionOption = "NSExternalRecordExtensionOption", NSExternalRecordsFileFormatOption = "NSExternalRecordsFileFormatOption", NSXMLExternalRecordType = "XML", NSBinaryExternalRecordType = "Binary"
public let NSEntityNameInPathKey = "NSEntityNameInPathKey", NSStoreUUIDInPathKey = "NSStoreUUIDInPathKey", NSStorePathKey = "NSStorePathKey", NSModelPathKey = "NSModelPathKey", NSObjectURIKey = "NSObjectURIKey"
public let NSPersistentStoreUbiquitousContentNameKey = "NSPersistentStoreUbiquitousContentNameKey", NSPersistentStoreUbiquitousContentURLKey = "NSPersistentStoreUbiquitousContentURLKey", NSPersistentStoreUbiquitousPeerTokenOption = "NSPersistentStoreUbiquitousPeerTokenOption", NSPersistentStoreRemoveUbiquitousMetadataOption = "NSPersistentStoreRemoveUbiquitousMetadataOption"
public let NSPersistentStoreUbiquitousContainerIdentifierKey = "NSPersistentStoreUbiquitousContainerIdentifierKey", NSPersistentStoreRebuildFromUbiquitousContentOption = "NSPersistentStoreRebuildFromUbiquitousContentOption", NSPersistentStoreUbiquitousTransitionTypeKey = "NSPersistentStoreUbiquitousTransitionTypeKey"
public enum NSPersistentStoreUbiquitousTransitionType: UInt, Sendable { case accountAdded = 1, accountRemoved, contentRemoved, initialImportCompleted }
extension NSNotification.Name { public static let NSPersistentStoreDidImportUbiquitousContentChanges = Self("com.apple.coredata.ubiquity.importer.didfinishimport") }

extension NSPersistentStoreCoordinator {
    public final class func elementsDerived(fromExternalRecordAt u: URL) -> [AnyHashable: Any] { unready("NSPersistentStoreCoordinator.elementsDerived(fromExternalRecordAt:)") }
    public final func importStore(withIdentifier i: String?, fromExternalRecordsDirectoryAt from: URL, to: URL, options: [AnyHashable: Any]? = nil, ofType t: String) throws -> NSPersistentStore { unready("NSPersistentStoreCoordinator.importStore(withIdentifier:fromExternalRecordsDirectoryAt:to:options:ofType:)") }
    /// Only what is here can be taken away.
    public final class func removeUbiquitousContentAndPersistentStore(at u: URL, options: [AnyHashable: Any]? = nil) throws { for end in [""] + _Shelf.besides { let f = URL(fileURLWithPath: u.path + end); if FileManager.default.fileExists(atPath: f.path) { try FileManager.default.removeItem(at: f) } }; _Shelf.forget(u.standardizedFileURL.path) }
    public final func lock() { _lock.lock() }
    public final func tryLock() -> Bool { _lock.try() }
    public final func unlock() { _lock.unlock() }
}
extension NSManagedObjectContext {
    public final func lock() { _lock.lock() }
    public final func tryLock() -> Bool { _lock.try() }
    public final func unlock() { _lock.unlock() }
}
extension NSPropertyDescription {
    /// What Apple's wrote beside the store for it was for the Mac's Spotlight.
    public final var isStoredInExternalRecord: Bool { get { _isBeside } set { _isBeside = newValue } }
}
