// What a long press on an app's icon offers. There is no home screen here, so nobody chooses one: an app can say them and read them back.

@MainActor @preconcurrency open class UIApplicationShortcutIcon: NSObject {
    @_foreign public nonisolated enum IconType: Int, Sendable { case compose, play, pause, add, location, search, share, prohibit, contact, home, markLocation, favorite, love, cloud, invitation, confirmation, mail, message, date, time, capturePhoto, captureVideo, task, taskCompleted, alarm, bookmark, shuffle, audio, update }
    public init(type: IconType) {}
    public init(templateImageName: String) {}
    public init(systemImageName: String) {}
}
@MainActor @preconcurrency open class UIApplicationShortcutItem: NSObject, NSCopying, NSMutableCopying {
    open fileprivate(set) var type: String, localizedTitle: String, localizedSubtitle: String?, icon: UIApplicationShortcutIcon?, userInfo: [String: any NSSecureCoding]?, targetContentIdentifier: Any?
    public init(type: String, localizedTitle: String, localizedSubtitle: String?, icon: UIApplicationShortcutIcon?, userInfo: [String: any NSSecureCoding]? = nil) {
        (self.type, self.localizedTitle, self.localizedSubtitle, self.icon, self.userInfo) = (type, localizedTitle, localizedSubtitle, icon, userInfo)
    }
    public convenience init(type: String, localizedTitle: String) { self.init(type: type, localizedTitle: localizedTitle, localizedSubtitle: nil, icon: nil) }
    public nonisolated func copy(with zone: NSZone?) -> Any { self }
    public nonisolated func mutableCopy(with zone: NSZone?) -> Any {
        MainActor.assumeIsolated {
            let new = UIMutableApplicationShortcutItem(type: type, localizedTitle: localizedTitle, localizedSubtitle: localizedSubtitle, icon: icon, userInfo: userInfo)
            new.targetContentIdentifier = targetContentIdentifier
            return new
        }
    }
}
@MainActor @preconcurrency open class UIMutableApplicationShortcutItem: UIApplicationShortcutItem {
    open override var type: String { get { super.type } set { super.type = newValue } }
    open override var localizedTitle: String { get { super.localizedTitle } set { super.localizedTitle = newValue } }
    open override var localizedSubtitle: String? { get { super.localizedSubtitle } set { super.localizedSubtitle = newValue } }
    open override var icon: UIApplicationShortcutIcon? { get { super.icon } set { super.icon = newValue } }
    open override var userInfo: [String: any NSSecureCoding]? { get { super.userInfo } set { super.userInfo = newValue } }
    open override var targetContentIdentifier: Any? { get { super.targetContentIdentifier } set { super.targetContentIdentifier = newValue } }
}
@MainActor private var said: [UIApplicationShortcutItem] = []
extension UIApplication {
    /// The system keeps them: never nil, and who said no picture finds one.
    public var shortcutItems: [UIApplicationShortcutItem]? {
        get { said }
        set {
            said = (newValue ?? []).map { one in
                let kept = UIApplicationShortcutItem(type: one.type, localizedTitle: one.localizedTitle, localizedSubtitle: one.localizedSubtitle, icon: one.icon ?? .init(systemImageName: ""), userInfo: one.userInfo)
                kept.targetContentIdentifier = one.targetContentIdentifier
                return kept
            }
        }
    }
}
extension UIScene.ConnectionOptions { @MainActor public var shortcutItem: UIApplicationShortcutItem? { nil } }
