// The screen where somebody says who else may see what they keep in iCloud

import CloudKit
import UIKit

// Nobody is asked to share something here, as the link that asks is opened with an account of iCloud's: none of these is ever told.
extension UIScene.ConnectionOptions { public final var cloudKitShareMetadata: CKShare.Metadata? { nil } }
extension UIWindowSceneDelegate { public func windowScene(_ s: UIWindowScene, userDidAcceptCloudKitShareWith m: CKShare.Metadata) {} }
extension UIApplicationDelegate { public func application(_ a: UIApplication, userDidAcceptCloudKitShareWith m: CKShare.Metadata) {} }

@MainActor @preconcurrency public protocol UICloudSharingControllerDelegate: NSObjectProtocol {
    func cloudSharingController(_ c: UICloudSharingController, failedToSaveShareWithError e: any Error)
    func itemTitle(for c: UICloudSharingController) -> String?
    func itemThumbnailData(for c: UICloudSharingController) -> Data?
    func itemType(for c: UICloudSharingController) -> String?
    func cloudSharingControllerDidSaveShare(_ c: UICloudSharingController)
    func cloudSharingControllerDidStopSharing(_ c: UICloudSharingController)
}
extension UICloudSharingControllerDelegate {
    public func itemThumbnailData(for c: UICloudSharingController) -> Data? { nil }
    public func itemType(for c: UICloudSharingController) -> String? { nil }
    public func cloudSharingControllerDidSaveShare(_ c: UICloudSharingController) {}
    public func cloudSharingControllerDidStopSharing(_ c: UICloudSharingController) {}
}
@MainActor @preconcurrency open class UICloudSharingController: UIViewController {
    @_foreign("UICloudSharingPermissionOptions") public nonisolated struct PermissionOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let allowPublic = Self(rawValue: 1), allowPrivate = Self(rawValue: 2), allowReadOnly = Self(rawValue: 4), allowReadWrite = Self(rawValue: 8)
    }
    public let share: CKShare?
    open weak var delegate: (any UICloudSharingControllerDelegate)?
    open var availablePermissions: PermissionOptions = []
    private let container: CKContainer?, makes: ((UICloudSharingController, @escaping (CKShare?, CKContainer?, (any Error)?) -> Void) -> Void)?
    public init(share: CKShare, container: CKContainer) { (self.share, self.container, makes) = (share, container, nil); super.init(nibName: nil, bundle: nil) }
    public init(preparationHandler f: @escaping (UICloudSharingController, @escaping (CKShare?, CKContainer?, (any Error)?) -> Void) -> Void) { (share, container, makes) = (nil, nil, f); super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { unready("the screen of whom a record is shared with, out of an archive") }
    open override func loadView() { unready("the screen of whom a record is shared with, which needs an account of iCloud's") }
    open func activityItemSource() -> any UIActivityItemSource { unready("a record that is shared through iCloud, in the sheet of shares") }
}
