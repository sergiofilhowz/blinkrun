// NotificationCenter's messages: a type for each, of which a notification can be made and that can be made of one, so that who posts one and who hears the other still understand each other.

extension NotificationCenter {
    /// What is heard at once, on the main actor.
    public protocol MainActorMessage: SendableMetatype {
        associatedtype Subject
        static var name: Notification.Name { get }
        @MainActor static func makeMessage(_ notification: Notification) -> Self?
        @MainActor static func makeNotification(_ message: Self) -> Notification
    }
    /// What is heard later, by tasks.
    public protocol AsyncMessage: Sendable {
        associatedtype Subject
        static var name: Notification.Name { get }
        static func makeMessage(_ notification: Notification) -> Self?
        static func makeNotification(_ message: Self) -> Notification
    }
    public protocol MessageIdentifier<MessageType> { associatedtype MessageType }
    public struct BaseMessageIdentifier<MessageType>: MessageIdentifier, Sendable { public init() {} }
    public struct ObservationToken: Hashable, Sendable {
        let observer: Observer
        public static func == (a: Self, b: Self) -> Bool { a.observer === b.observer }
        public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(observer)) }
    }

    @MainActor public func addObserver<I: MessageIdentifier, M: MainActorMessage>(of subject: M.Subject, for identifier: I, using observer: @escaping @MainActor (M) -> Void) -> ObservationToken where I.MessageType == M, M.Subject: AnyObject { hears(subject, observer) }
    @MainActor public func addObserver<I: MessageIdentifier, M: MainActorMessage>(of subject: M.Subject.Type, for identifier: I, using observer: @escaping @MainActor (M) -> Void) -> ObservationToken where I.MessageType == M { hears(nil, observer) }
    @MainActor public func addObserver<M: MainActorMessage>(of subject: M.Subject? = nil, for messageType: M.Type, using observer: @escaping @MainActor (M) -> Void) -> ObservationToken where M.Subject: AnyObject { hears(subject, observer) }
    private func hears<M: MainActorMessage>(_ subject: Any?, _ f: @escaping @MainActor (M) -> Void) -> ObservationToken {
        ObservationToken(observer: observe(M.name, subject) { n in MainActor.assumeIsolated { (n.message as? M ?? M.makeMessage(n)).map(f) } })
    }

    public func addObserver<I: MessageIdentifier, M: AsyncMessage>(of subject: M.Subject, for identifier: I, using observer: @escaping @Sendable (M) async -> Void) -> ObservationToken where I.MessageType == M, M.Subject: AnyObject { later(subject, observer) }
    public func addObserver<I: MessageIdentifier, M: AsyncMessage>(of subject: M.Subject.Type, for identifier: I, using observer: @escaping @Sendable (M) async -> Void) -> ObservationToken where I.MessageType == M { later(nil, observer) }
    public func addObserver<M: AsyncMessage>(of subject: M.Subject? = nil, for messageType: M.Type, using observer: @escaping @Sendable (M) async -> Void) -> ObservationToken where M.Subject: AnyObject { later(subject, observer) }
    private func later<M: AsyncMessage>(_ subject: Any?, _ f: @escaping @Sendable (M) async -> Void) -> ObservationToken {
        ObservationToken(observer: observe(M.name, subject) { ($0.message as? M ?? M.makeMessage($0)).map { m in Task { await f(m) } } })
    }

    public func removeObserver(_ token: ObservationToken) { removeObserver(token.observer, name: nil, object: nil) }

    @MainActor public func post<M: MainActorMessage>(_ message: M, subject: M.Subject) where M.Subject: AnyObject { send(M.makeNotification(message), message, subject) }
    @MainActor public func post<M: MainActorMessage>(_ message: M) { send(M.makeNotification(message), message, nil) }
    public func post<M: AsyncMessage>(_ message: M, subject: M.Subject) where M.Subject: AnyObject { send(M.makeNotification(message), message, subject) }
    public func post<M: AsyncMessage>(_ message: M) { send(M.makeNotification(message), message, nil) }
    /// The notification takes the message along, for those that know its type, and is from nobody but the subject.
    private func send(_ n: Notification, _ message: Any, _ subject: Any?) {
        var n = n
        n.object = subject
        n.userInfo = (n.userInfo ?? [:]).merging([NotificationMessageKey.one: message]) { $1 }
        post(n)
    }
    @_foreign("_TtCE10FoundationCSo20NSNotificationCenter22NotificationMessageKey") fileprivate final class NotificationMessageKey: NSObject, @unchecked Sendable { static let one = NotificationMessageKey() }

    public func messages<I: MessageIdentifier, M: AsyncMessage>(of subject: M.Subject, for identifier: I, bufferSize limit: Int = 10) -> some AsyncSequence<M, Never> where I.MessageType == M, M.Subject: AnyObject { stream(subject, limit) as AsyncStream<M> }
    public func messages<I: MessageIdentifier, M: AsyncMessage>(of subject: M.Subject.Type, for identifier: I, bufferSize limit: Int = 10) -> some AsyncSequence<M, Never> where I.MessageType == M { stream(nil, limit) as AsyncStream<M> }
    public func messages<M: AsyncMessage>(of subject: M.Subject? = nil, for messageType: M.Type, bufferSize limit: Int = 10) -> some AsyncSequence<M, Never> where M.Subject: AnyObject { stream(subject, limit) as AsyncStream<M> }
    private func stream<M: AsyncMessage>(_ subject: Any?, _ limit: Int) -> AsyncStream<M> {
        let (s, to) = AsyncStream.makeStream(of: M.self, bufferingPolicy: .bufferingNewest(limit))
        let token = ObservationToken(observer: observe(M.name, subject) { ($0.message as? M ?? M.makeMessage($0)).map { _ = to.yield($0) } })
        to.onTermination = { [weak self] _ in self?.removeObserver(token) }
        return s
    }
}
extension Notification {
    fileprivate var message: Any? { userInfo?[NotificationCenter.NotificationMessageKey.one] }
}
extension NotificationCenter.MainActorMessage {
    public static var name: Notification.Name { Notification.Name(_typeName(Self.self)) }
    @MainActor public static func makeMessage(_ notification: Notification) -> Self? { nil }
    @MainActor public static func makeNotification(_ message: Self) -> Notification { Notification(name: name) }
}
extension NotificationCenter.AsyncMessage {
    public static var name: Notification.Name { Notification.Name(_typeName(Self.self)) }
    public static func makeMessage(_ notification: Notification) -> Self? { nil }
    public static func makeNotification(_ message: Self) -> Notification { Notification(name: name) }
}
