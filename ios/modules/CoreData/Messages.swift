// The notifications of Core Data as messages, which have a type each.

/// Who is told of: objects that are here, or only their names, which may be taken anywhere
private func told<T: Hashable>(_ n: Notification, _ k: String) -> Set<T> {
    switch n.userInfo?[k] { case let s as Set<T>: s; case let s as NSSet: Set(s.allObjects.compactMap { $0 as? T }); case let a as [T]: Set(a); default: [] }
}
private func says(_ name: Notification.Name, _ from: Any?, _ all: [String: Any?]) -> Notification { Notification(name: name, object: from, userInfo: all.compactMapValues { $0 }) }

extension NSManagedObjectContext {
    public struct WillSaveMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = NSManagedObjectContext
        public static var name: Notification.Name { .NSManagedObjectContextWillSave }
        public let context: NSManagedObjectContext
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSManagedObjectContext).map { Self(context: $0) } }
        public static func makeNotification(_ m: Self) -> Notification { says(name, m.context, [:]) }
    }
    public struct DidSaveMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = NSManagedObjectContext
        public static var name: Notification.Name { .NSManagedObjectContextDidSave }
        public let context: NSManagedObjectContext, historyToken: NSPersistentHistoryToken?, queryGeneration: NSQueryGenerationToken?
        private let own: Notification
        public var inserted: Set<NSManagedObject> { told(own, NSInsertedObjectsKey) }
        public var updated: Set<NSManagedObject> { told(own, NSUpdatedObjectsKey) }
        public var deleted: Set<NSManagedObject> { told(own, NSDeletedObjectsKey) }
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSManagedObjectContext).map { Self(context: $0, historyToken: n.userInfo?[NSPersistentHistoryTokenKey] as? NSPersistentHistoryToken, queryGeneration: n.userInfo?[NSManagedObjectContextQueryGenerationKey] as? NSQueryGenerationToken, own: n) } }
        public static func makeNotification(_ m: Self) -> Notification { m.own }
    }
    public struct ObjectsDidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = NSManagedObjectContext
        public static var name: Notification.Name { .NSManagedObjectContextObjectsDidChange }
        public let context: NSManagedObjectContext, invalidatedAll: Bool?
        private let own: Notification
        public var inserted: Set<NSManagedObject> { told(own, NSInsertedObjectsKey) }
        public var updated: Set<NSManagedObject> { told(own, NSUpdatedObjectsKey) }
        public var deleted: Set<NSManagedObject> { told(own, NSDeletedObjectsKey) }
        public var refreshed: Set<NSManagedObject> { told(own, NSRefreshedObjectsKey) }
        public var invalidated: Set<NSManagedObject> { told(own, NSInvalidatedObjectsKey) }
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSManagedObjectContext).map { Self(context: $0, invalidatedAll: n.userInfo?[NSInvalidatedAllObjectsKey].map { _ in true }, own: n) } }
        public static func makeNotification(_ m: Self) -> Notification { m.own }
    }
    public struct DidSaveObjectIDsMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = NSManagedObjectContext
        public static var name: Notification.Name { .NSManagedObjectContextDidSaveObjectIDs }
        public let context: NSManagedObjectContext, insertedIDs: Set<NSManagedObjectID>, updatedIDs: Set<NSManagedObjectID>, deletedIDs: Set<NSManagedObjectID>, refreshedIDs: Set<NSManagedObjectID>, invalidatedIDs: Set<NSManagedObjectID>, historyToken: NSPersistentHistoryToken?, queryGeneration: NSQueryGenerationToken?
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSManagedObjectContext).map { Self(context: $0, insertedIDs: told(n, NSInsertedObjectIDsKey), updatedIDs: told(n, NSUpdatedObjectIDsKey), deletedIDs: told(n, NSDeletedObjectIDsKey), refreshedIDs: told(n, NSRefreshedObjectIDsKey), invalidatedIDs: told(n, NSInvalidatedObjectIDsKey), historyToken: n.userInfo?[NSPersistentHistoryTokenKey] as? NSPersistentHistoryToken, queryGeneration: n.userInfo?[NSManagedObjectContextQueryGenerationKey] as? NSQueryGenerationToken) } }
        public static func makeNotification(_ m: Self) -> Notification { says(name, m.context, [NSInsertedObjectIDsKey: m.insertedIDs, NSUpdatedObjectIDsKey: m.updatedIDs, NSDeletedObjectIDsKey: m.deletedIDs, NSRefreshedObjectIDsKey: m.refreshedIDs, NSInvalidatedObjectIDsKey: m.invalidatedIDs, NSPersistentHistoryTokenKey: m.historyToken, NSManagedObjectContextQueryGenerationKey: m.queryGeneration]) }
    }
    public struct DidSaveObjectIDsAsyncMessage: NotificationCenter.AsyncMessage, @unchecked Sendable {
        public typealias Subject = NSManagedObjectContext
        public static var name: Notification.Name { .NSManagedObjectContextDidSaveObjectIDs }
        public let context: NSManagedObjectContext, insertedIDs: Set<NSManagedObjectID>, updatedIDs: Set<NSManagedObjectID>, deletedIDs: Set<NSManagedObjectID>, refreshedIDs: Set<NSManagedObjectID>, invalidatedIDs: Set<NSManagedObjectID>, historyToken: NSPersistentHistoryToken?, queryGeneration: NSQueryGenerationToken?
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSManagedObjectContext).map { Self(context: $0, insertedIDs: told(n, NSInsertedObjectIDsKey), updatedIDs: told(n, NSUpdatedObjectIDsKey), deletedIDs: told(n, NSDeletedObjectIDsKey), refreshedIDs: told(n, NSRefreshedObjectIDsKey), invalidatedIDs: told(n, NSInvalidatedObjectIDsKey), historyToken: n.userInfo?[NSPersistentHistoryTokenKey] as? NSPersistentHistoryToken, queryGeneration: n.userInfo?[NSManagedObjectContextQueryGenerationKey] as? NSQueryGenerationToken) } }
        public static func makeNotification(_ m: Self) -> Notification { says(name, m.context, [NSInsertedObjectIDsKey: m.insertedIDs, NSUpdatedObjectIDsKey: m.updatedIDs, NSDeletedObjectIDsKey: m.deletedIDs, NSRefreshedObjectIDsKey: m.refreshedIDs, NSInvalidatedObjectIDsKey: m.invalidatedIDs, NSPersistentHistoryTokenKey: m.historyToken, NSManagedObjectContextQueryGenerationKey: m.queryGeneration]) }
    }
    public struct DidMergeChangesMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = NSManagedObjectContext
        public static var name: Notification.Name { .NSManagedObjectContextDidMergeChangesObjectIDs }
        public let context: NSManagedObjectContext, insertedIDs: Set<NSManagedObjectID>, updatedIDs: Set<NSManagedObjectID>, deletedIDs: Set<NSManagedObjectID>, refreshedIDs: Set<NSManagedObjectID>, invalidatedIDs: Set<NSManagedObjectID>, historyToken: NSPersistentHistoryToken?, queryGeneration: NSQueryGenerationToken?
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSManagedObjectContext).map { Self(context: $0, insertedIDs: told(n, NSInsertedObjectIDsKey), updatedIDs: told(n, NSUpdatedObjectIDsKey), deletedIDs: told(n, NSDeletedObjectIDsKey), refreshedIDs: told(n, NSRefreshedObjectIDsKey), invalidatedIDs: told(n, NSInvalidatedObjectIDsKey), historyToken: n.userInfo?[NSPersistentHistoryTokenKey] as? NSPersistentHistoryToken, queryGeneration: n.userInfo?[NSManagedObjectContextQueryGenerationKey] as? NSQueryGenerationToken) } }
        public static func makeNotification(_ m: Self) -> Notification { says(name, m.context, [NSInsertedObjectIDsKey: m.insertedIDs, NSUpdatedObjectIDsKey: m.updatedIDs, NSDeletedObjectIDsKey: m.deletedIDs, NSRefreshedObjectIDsKey: m.refreshedIDs, NSInvalidatedObjectIDsKey: m.invalidatedIDs, NSPersistentHistoryTokenKey: m.historyToken, NSManagedObjectContextQueryGenerationKey: m.queryGeneration]) }
    }
    public struct DidMergeChangesAsyncMessage: NotificationCenter.AsyncMessage, @unchecked Sendable {
        public typealias Subject = NSManagedObjectContext
        public static var name: Notification.Name { .NSManagedObjectContextDidMergeChangesObjectIDs }
        public let context: NSManagedObjectContext, insertedIDs: Set<NSManagedObjectID>, updatedIDs: Set<NSManagedObjectID>, deletedIDs: Set<NSManagedObjectID>, refreshedIDs: Set<NSManagedObjectID>, invalidatedIDs: Set<NSManagedObjectID>, historyToken: NSPersistentHistoryToken?, queryGeneration: NSQueryGenerationToken?
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSManagedObjectContext).map { Self(context: $0, insertedIDs: told(n, NSInsertedObjectIDsKey), updatedIDs: told(n, NSUpdatedObjectIDsKey), deletedIDs: told(n, NSDeletedObjectIDsKey), refreshedIDs: told(n, NSRefreshedObjectIDsKey), invalidatedIDs: told(n, NSInvalidatedObjectIDsKey), historyToken: n.userInfo?[NSPersistentHistoryTokenKey] as? NSPersistentHistoryToken, queryGeneration: n.userInfo?[NSManagedObjectContextQueryGenerationKey] as? NSQueryGenerationToken) } }
        public static func makeNotification(_ m: Self) -> Notification { says(name, m.context, [NSInsertedObjectIDsKey: m.insertedIDs, NSUpdatedObjectIDsKey: m.updatedIDs, NSDeletedObjectIDsKey: m.deletedIDs, NSRefreshedObjectIDsKey: m.refreshedIDs, NSInvalidatedObjectIDsKey: m.invalidatedIDs, NSPersistentHistoryTokenKey: m.historyToken, NSManagedObjectContextQueryGenerationKey: m.queryGeneration]) }
    }
}
extension NSPersistentStoreCoordinator {
    public struct RemoteChangeMessage: NotificationCenter.AsyncMessage, @unchecked Sendable {
        public typealias Subject = NSPersistentStoreCoordinator
        public static var name: Notification.Name { .NSPersistentStoreRemoteChange }
        public let persistentStoreCoordinator: NSPersistentStoreCoordinator, storeUUID: String, storeURL: URL, historyToken: NSPersistentHistoryToken?
        public static func makeMessage(_ n: Notification) -> Self? {
            guard let c = n.object as? NSPersistentStoreCoordinator, let i = n.userInfo?[NSStoreUUIDKey] as? String, let u = n.userInfo?[NSPersistentStoreURLKey] as? URL else { return nil }
            return Self(persistentStoreCoordinator: c, storeUUID: i, storeURL: u, historyToken: n.userInfo?[NSPersistentHistoryTokenKey] as? NSPersistentHistoryToken)
        }
        public static func makeNotification(_ m: Self) -> Notification { says(name, m.persistentStoreCoordinator, [NSStoreUUIDKey: m.storeUUID, NSPersistentStoreURLKey: m.storeURL, NSPersistentHistoryTokenKey: m.historyToken]) }
    }
    public struct StoresDidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = NSPersistentStoreCoordinator
        public static var name: Notification.Name { .NSPersistentStoreCoordinatorStoresDidChange }
        public let persistentStoreCoordinator: NSPersistentStoreCoordinator
        private let own: Notification
        public var addedStores: [NSPersistentStore] { own.userInfo?[NSAddedPersistentStoresKey] as? [NSPersistentStore] ?? [] }
        public var removedStores: [NSPersistentStore] { own.userInfo?[NSRemovedPersistentStoresKey] as? [NSPersistentStore] ?? [] }
        public var uuidChangedStores: (oldValue: NSPersistentStore, newValue: NSPersistentStore)? { (own.userInfo?[NSUUIDChangedPersistentStoresKey] as? [NSPersistentStore]).flatMap { $0.count > 1 ? (oldValue: $0[0], newValue: $0[1]) : nil } }
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSPersistentStoreCoordinator).map { Self(persistentStoreCoordinator: $0, own: n) } }
        public static func makeNotification(_ m: Self) -> Notification { m.own }
    }
    public struct StoresDidChangeAsyncMessage: NotificationCenter.AsyncMessage, @unchecked Sendable {
        public typealias Subject = NSPersistentStoreCoordinator
        public static var name: Notification.Name { .NSPersistentStoreCoordinatorStoresDidChange }
        public let persistentStoreCoordinator: NSPersistentStoreCoordinator
        private let own: Notification
        public var addedStores: [NSPersistentStore] { own.userInfo?[NSAddedPersistentStoresKey] as? [NSPersistentStore] ?? [] }
        public var removedStores: [NSPersistentStore] { own.userInfo?[NSRemovedPersistentStoresKey] as? [NSPersistentStore] ?? [] }
        public var uuidChangedStores: (oldValue: NSPersistentStore, newValue: NSPersistentStore)? { (own.userInfo?[NSUUIDChangedPersistentStoresKey] as? [NSPersistentStore]).flatMap { $0.count > 1 ? (oldValue: $0[0], newValue: $0[1]) : nil } }
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? NSPersistentStoreCoordinator).map { Self(persistentStoreCoordinator: $0, own: n) } }
        public static func makeNotification(_ m: Self) -> Notification { m.own }
    }
}
extension NSPersistentCloudKitContainer {
    public struct EventChangedMessage: NotificationCenter.AsyncMessage, @unchecked Sendable {
        public typealias Subject = NSPersistentCloudKitContainer
        public static var name: Notification.Name { eventChangedNotification }
        public let event: Event
        public static func makeMessage(_ n: Notification) -> Self? { (n.userInfo?[eventNotificationUserInfoKey] as? Event).map { Self(event: $0) } }
        public static func makeNotification(_ m: Self) -> Notification { says(name, nil, [eventNotificationUserInfoKey: m.event]) }
    }
}
