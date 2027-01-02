import Photos
import UIKit

// Albums that several people have, which an account of Apple's is for, and the protocol of an extension that edits pictures for the app Photos.

@MainActor public protocol PHContentEditingController: NSObjectProtocol {
    func canHandle(_ d: PHAdjustmentData) -> Bool
    func startContentEditing(with i: PHContentEditingInput, placeholderImage: UIImage)
    func finishContentEditing(completionHandler: @escaping (PHContentEditingOutput?) -> Void)
    func cancelContentEditing()
    var shouldShowCancelConfirmation: Bool { get }
}

@_foreign("PHSharedAlbumCreationSharingPolicy") public enum PHSharedAlbumCreationSharingPolicy: Int, Sendable { case `private`, `public` }
public struct PHSharedAlbumCreationConfiguration: Sendable { public var defaultTitle: String?, defaultPolicy = PHSharedAlbumCreationSharingPolicy.private; public let photoLibrary: PHPhotoLibrary; public init(photoLibrary: PHPhotoLibrary) { self.photoLibrary = photoLibrary } }
public struct PHSharedAlbumCreationResult: Hashable, Sendable { public let albumIdentifier: String?, albumURL: URL? }
@MainActor @preconcurrency open class PHSharedAlbumCreationViewController: UIViewController {
    @MainActor public protocol Delegate: AnyObject { func sharedAlbumCreationViewController(_ c: PHSharedAlbumCreationViewController, didCompleteWithError e: (any Error)?) }
    open weak var delegate: (any Delegate)?
    public init(configuration: PHSharedAlbumCreationConfiguration) { super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open override func viewDidLoad() { unready("an album that several people have") }
    open var creationResult: PHSharedAlbumCreationResult? { nil }
}
@MainActor @preconcurrency open class PHSharedAlbumCustomizationViewController: UIViewController {
    @MainActor public protocol Delegate: AnyObject { func sharedAlbumCustomizationViewController(_ c: PHSharedAlbumCustomizationViewController, didCompleteWithError e: (any Error)?) }
    open weak var delegate: (any Delegate)?
    public let albumIdentifier: String
    public init(albumIdentifier: String, photoLibrary: PHPhotoLibrary) { self.albumIdentifier = albumIdentifier; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { albumIdentifier = ""; super.init(coder: coder) }
    open override func viewDidLoad() { unready("an album that several people have") }
}
@MainActor @preconcurrency open class PHSharedAlbumPostingViewController: UIViewController {
    @MainActor public protocol Delegate: AnyObject { func sharedAlbumPostingViewController(_ c: PHSharedAlbumPostingViewController, didCompleteWithError e: (any Error)?) }
    open weak var delegate: (any Delegate)?
    public let albumIdentifier: String?
    public init(items: [PHPickerResult], defaultAlbumIdentifier i: String?, photoLibrary: PHPhotoLibrary) { albumIdentifier = i; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { albumIdentifier = nil; super.init(coder: coder) }
    open override func viewDidLoad() { unready("an album that several people have") }
}
