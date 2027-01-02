// Foundation's own notifications as messages (iOS 26): what each takes along has a type.

/// One that only says that it came
protocol BareMessage { init() }
extension NotificationCenter.MainActorMessage where Self: BareMessage { @MainActor public static func makeMessage(_ n: Notification) -> Self? { Self() } }
extension NotificationCenter.AsyncMessage where Self: BareMessage { public static func makeMessage(_ n: Notification) -> Self? { Self() } }
extension Locale {
    public struct CurrentLocaleDidChangeMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = Locale; public static var name: Notification.Name { NSLocale.currentLocaleDidChangeNotification }; public init() {} }
}
extension Date {
    public struct SystemClockDidChangeMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = Date; public static var name: Notification.Name { .NSSystemClockDidChange }; public init() {} }
}
extension Calendar {
    public struct CalendarDayChangedMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = Calendar; public static var name: Notification.Name { .NSCalendarDayChanged }; public init() {} }
}
extension ProcessInfo {
    public struct PowerStateDidChangeMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = ProcessInfo; public static var name: Notification.Name { .NSProcessInfoPowerStateDidChange }; public init() {} }
    public struct ThermalStateDidChangeMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = ProcessInfo; public static var name: Notification.Name { ProcessInfo.thermalStateDidChangeNotification }; public init() {} }
}
extension Bundle {
    public struct DidLoadMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = Bundle; public static var name: Notification.Name { Bundle.didLoadNotification }; public init() {} }
}
extension FileManager {
    public struct UbiquityIdentityDidChangeMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = FileManager; public static var name: Notification.Name { .NSUbiquityIdentityDidChange }; public init() {} }
}
extension FileHandle {
    public struct DataAvailableMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = FileHandle; public static var name: Notification.Name { .NSFileHandleDataAvailable }; public init() {} }
}
extension UserDefaults {
    public struct DidChangeMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = UserDefaults; public static var name: Notification.Name { UserDefaults.didChangeNotification }; public init() {} }
    public struct SizeLimitExceededMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = UserDefaults; public static var name: Notification.Name { UserDefaults.sizeLimitExceededNotification }; public init() {} }
}
extension NSMetadataQuery {
    public struct DidStartGatheringMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = NSMetadataQuery; public static var name: Notification.Name { .NSMetadataQueryDidStartGathering }; public init() {} }
    public struct DidFinishGatheringMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = NSMetadataQuery; public static var name: Notification.Name { .NSMetadataQueryDidFinishGathering }; public init() {} }
}
extension Port {
    public struct DidBecomeInvalidMessage: NotificationCenter.AsyncMessage, BareMessage { public typealias Subject = Port; public static var name: Notification.Name { Port.didBecomeInvalidNotification }; public init() {} }
}
extension UndoManager {
    public struct CheckpointMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = UndoManager; public static var name: Notification.Name { .NSUndoManagerCheckpoint }; public init() {} }
    public struct DidOpenUndoGroupMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = UndoManager; public static var name: Notification.Name { .NSUndoManagerDidOpenUndoGroup }; public init() {} }
    public struct WillCloseUndoGroupMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = UndoManager; public static var name: Notification.Name { .NSUndoManagerWillCloseUndoGroup }; public init() {} }
    public struct WillUndoChangeMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = UndoManager; public static var name: Notification.Name { .NSUndoManagerWillUndoChange }; public init() {} }
    public struct WillRedoChangeMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = UndoManager; public static var name: Notification.Name { .NSUndoManagerWillRedoChange }; public init() {} }
}
extension TimeZone {
    public struct SystemTimeZoneDidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = TimeZone
        public static var name: Notification.Name { .NSSystemTimeZoneDidChange }
        public var previousTimeZone: TimeZone?
        public init(previousTimeZone: TimeZone?) { self.previousTimeZone = previousTimeZone }
        /// The notification is about the zone that it was
        public static func makeMessage(_ n: Notification) -> Self? { Self(previousTimeZone: n.object as? TimeZone) }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.previousTimeZone) }
    }
}
extension UndoManager {
    public struct DidCloseUndoGroupMessage: NotificationCenter.MainActorMessage, GroupMessage {
        public typealias Subject = UndoManager
        public static var name: Notification.Name { .NSUndoManagerDidCloseUndoGroup }
        public var groupIsDiscardable: Bool
        public init(groupIsDiscardable: Bool) { self.groupIsDiscardable = groupIsDiscardable }
    }
    public struct DidUndoChangeMessage: NotificationCenter.MainActorMessage, GroupMessage {
        public typealias Subject = UndoManager
        public static var name: Notification.Name { .NSUndoManagerDidUndoChange }
        public var groupIsDiscardable: Bool
        public init(groupIsDiscardable: Bool) { self.groupIsDiscardable = groupIsDiscardable }
    }
    public struct DidRedoChangeMessage: NotificationCenter.MainActorMessage, GroupMessage {
        public typealias Subject = UndoManager
        public static var name: Notification.Name { .NSUndoManagerDidRedoChange }
        public var groupIsDiscardable: Bool
        public init(groupIsDiscardable: Bool) { self.groupIsDiscardable = groupIsDiscardable }
    }
}
protocol GroupMessage { init(groupIsDiscardable: Bool); var groupIsDiscardable: Bool { get } }
extension NotificationCenter.MainActorMessage where Self: GroupMessage {
    @MainActor public static func makeMessage(_ n: Notification) -> Self? { Self(groupIsDiscardable: n.userInfo?[NSUndoManagerGroupIsDiscardableKey] as? Bool ?? false) }
    @MainActor public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, userInfo: m.groupIsDiscardable ? [NSUndoManagerGroupIsDiscardableKey: true] : nil) }
}
extension FileHandle {
    public struct ReadCompletionMessage: NotificationCenter.AsyncMessage {
        public typealias Subject = FileHandle
        public static var name: Notification.Name { FileHandle.readCompletionNotification }
        public var dataItem: Result<Data, POSIXError>
        public init(dataItem: Result<Data, POSIXError>) { self.dataItem = dataItem }
        public static func makeMessage(_ n: Notification) -> Self? { item(n, NSFileHandleNotificationDataItem).map(Self.init) }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, userInfo: told(m.dataItem, NSFileHandleNotificationDataItem)) }
    }
    public struct ReadToEndOfFileCompletionMessage: NotificationCenter.AsyncMessage {
        public typealias Subject = FileHandle
        public static var name: Notification.Name { .NSFileHandleReadToEndOfFileCompletion }
        public var dataItem: Result<Data, POSIXError>
        public init(dataItem: Result<Data, POSIXError>) { self.dataItem = dataItem }
        public static func makeMessage(_ n: Notification) -> Self? { item(n, NSFileHandleNotificationDataItem).map(Self.init) }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, userInfo: told(m.dataItem, NSFileHandleNotificationDataItem)) }
    }
    public struct ConnectionAcceptedMessage: NotificationCenter.AsyncMessage {
        public typealias Subject = FileHandle
        public static var name: Notification.Name { .NSFileHandleConnectionAccepted }
        public var fileHandleItem: Result<FileHandle, POSIXError>
        public init(fileHandleItem: Result<FileHandle, POSIXError>) { self.fileHandleItem = fileHandleItem }
        public static func makeMessage(_ n: Notification) -> Self? { item(n, NSFileHandleNotificationFileHandleItem).map(Self.init) }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, userInfo: told(m.fileHandleItem, NSFileHandleNotificationFileHandleItem)) }
    }
    private static func item<T>(_ n: Notification, _ key: String) -> Result<T, POSIXError>? {
        if let code = n.userInfo?["NSFileHandleError"] as? Int, let e = POSIXErrorCode(rawValue: Int32(code)) { return .failure(POSIXError(e)) }
        return (n.userInfo?[key] as? T).map { .success($0) }
    }
    private static func told<T>(_ r: Result<T, POSIXError>, _ key: String) -> [String: Any] {
        switch r { case .success(let v): [key: v]; case .failure(let e): ["NSFileHandleError": Int(e.code.rawValue)] }
    }
}
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UserDefaults.DidChangeMessage> { public static var didChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<Bundle.DidLoadMessage> { public static var didLoad: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<Locale.CurrentLocaleDidChangeMessage> { public static var currentLocaleDidChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<Date.SystemClockDidChangeMessage> { public static var systemClockDidChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<Calendar.CalendarDayChangedMessage> { public static var calendarDayChanged: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<ProcessInfo.PowerStateDidChangeMessage> { public static var powerStateDidChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<ProcessInfo.ThermalStateDidChangeMessage> { public static var thermalStateDidChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<FileManager.UbiquityIdentityDidChangeMessage> { public static var ubiquityIdentityDidChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<FileHandle.DataAvailableMessage> { public static var dataAvailable: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UserDefaults.SizeLimitExceededMessage> { public static var sizeLimitExceeded: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<NSMetadataQuery.DidStartGatheringMessage> { public static var didStartGathering: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<NSMetadataQuery.DidFinishGatheringMessage> { public static var didFinishGathering: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<Port.DidBecomeInvalidMessage> { public static var didBecomeInvalid: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UndoManager.CheckpointMessage> { public static var checkpoint: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UndoManager.DidOpenUndoGroupMessage> { public static var didOpenUndoGroup: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UndoManager.WillCloseUndoGroupMessage> { public static var willCloseUndoGroup: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UndoManager.WillUndoChangeMessage> { public static var willUndoChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UndoManager.WillRedoChangeMessage> { public static var willRedoChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UndoManager.DidCloseUndoGroupMessage> { public static var didCloseUndoGroup: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UndoManager.DidUndoChangeMessage> { public static var didUndoChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UndoManager.DidRedoChangeMessage> { public static var didRedoChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<FileHandle.ReadCompletionMessage> { public static var readCompletion: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<FileHandle.ReadToEndOfFileCompletionMessage> { public static var readToEndOfFileCompletion: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<FileHandle.ConnectionAcceptedMessage> { public static var connectionAccepted: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<TimeZone.SystemTimeZoneDidChangeMessage> { public static var systemTimeZoneDidChange: Self { .init() } }
