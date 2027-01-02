@_spi(Modules) import Foundation
// Pictures out of this phone's library, as they were taken before there was PhotosUI, and into it. The library is the folder `Photos` in
// the app's home, which PhotosUI and Photos have, too.

enum Pictures {
    nonisolated static var folder: URL { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Photos", isDirectory: true) }
    /// The files of these types, the newest last
    static func all(_ types: [UTType]) -> [(url: URL, type: UTType, made: Date)] {
        let all: [(url: URL, type: UTType, made: Date)] = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []).compactMap { u in
            guard let t = UTType(filenameExtension: u.pathExtension), types.contains(where: t.conforms) else { return nil }
            return (u, t, (try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast)
        }
        return all.sorted { ($0.made, $0.url.lastPathComponent) < ($1.made, $1.url.lastPathComponent) }
    }
    /// Once the person lets the app add pictures, under the next free name
    static func add(_ ending: String, _ data: @escaping () -> Data?, _ then: @escaping ((any Error)?) -> Void) {
        func denied() -> NSError { NSError(domain: "ALAssetsLibraryErrorDomain", code: -3311, userInfo: [NSLocalizedDescriptionKey: "User denied access"]) }
        func write(_ may: Bool) {
            guard may else { return then(denied()) }
            guard let d = data() else { return then(NSError(domain: "ALAssetsLibraryErrorDomain", code: -3302, userInfo: [NSLocalizedDescriptionKey: "Invalid data"])) }
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let there = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path).map { ($0 as NSString).deletingPathExtension })
                let name = (1...).lazy.map { "IMG_" + String(repeating: "0", count: max(0, 4 - String($0).count)) + String($0) }.first { !there.contains($0) }!
                try d.write(to: folder.appendingPathComponent(name + "." + ending))
                then(nil)
            } catch { then(error) }
        }
        if _Permissions.status("photos") == .granted { write(true) } else { _Permissions.ask("photos-add", "Allow “%@” to add photos and videos to your photo library?", reason: "NSPhotoLibraryAddUsageDescription", otherwise: true, write) }
    }
    static func tell(_ target: Any?, _ s: Selector?, _ what: Any, _ e: (any Error)?, _ context: UnsafeMutableRawPointer?) {
        guard let target = target as AnyObject?, let s else { return }
        guard let call = _message3(target, s.name) else { fatalError("-[\(type(of: target)) \(s.name)]: unrecognized selector sent to instance") }
        _ = call(target, what, e.map { $0 as NSError }, context.map { UnsafeRawPointer($0) })
    }
}
@MainActor public func UIImageWriteToSavedPhotosAlbum(_ image: UIImage, _ target: Any?, _ done: Selector?, _ context: UnsafeMutableRawPointer?) {
    Pictures.add("JPG", { image.jpegData(compressionQuality: 0.9) }) { e in DispatchQueue.main.async { Pictures.tell(target, done, image, e, context) } }
}
@MainActor public func UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(_ path: String) -> Bool { FileManager.default.fileExists(atPath: path) && UTType(filenameExtension: (path as NSString).pathExtension)?.conforms(to: .movie) == true }
@MainActor public func UISaveVideoAtPathToSavedPhotosAlbum(_ path: String, _ target: Any?, _ done: Selector?, _ context: UnsafeMutableRawPointer?) {
    Pictures.add((path as NSString).pathExtension.uppercased(), { FileManager.default.contents(atPath: path) }) { e in DispatchQueue.main.async { Pictures.tell(target, done, path, e, context) } }
}

@MainActor @preconcurrency public protocol UIImagePickerControllerDelegate: NSObjectProtocol { func imagePickerController(_ c: UIImagePickerController, didFinishPickingMediaWithInfo: [UIImagePickerController.InfoKey: Any]); func imagePickerControllerDidCancel(_ c: UIImagePickerController) }
/// It goes by itself only where nobody is told.
extension UIImagePickerControllerDelegate { public func imagePickerController(_ c: UIImagePickerController, didFinishPickingMediaWithInfo: [UIImagePickerController.InfoKey: Any]) { c.dismiss(animated: true) }; public func imagePickerControllerDidCancel(_ c: UIImagePickerController) { c.dismiss(animated: true) } }
@MainActor @preconcurrency open class UIImagePickerController: UINavigationController {
    @_nonoverride open weak var delegate: (any UIImagePickerControllerDelegate & UINavigationControllerDelegate)? { get { super.delegate as? any UIImagePickerControllerDelegate & UINavigationControllerDelegate } set { super.delegate = newValue } }
    @_foreign public nonisolated enum SourceType: Int, Sendable { case photoLibrary, camera, savedPhotosAlbum }
    @_foreign public nonisolated enum CameraCaptureMode: Int, Sendable { case photo, video }
    @_foreign public nonisolated enum CameraDevice: Int, Sendable { case rear, front }
    @_foreign public nonisolated enum CameraFlashMode: Int, Sendable { case off = -1, auto, on }
    @_foreign public nonisolated enum QualityType: Int, Sendable { case typeHigh, typeMedium, typeLow, type640x480, typeIFrame1280x720, typeIFrame960x540 }
    @_foreign public nonisolated struct InfoKey: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let referenceURL = Self(rawValue: "UIImagePickerControllerReferenceURL"), originalImage = Self(rawValue: "UIImagePickerControllerOriginalImage"), editedImage = Self(rawValue: "UIImagePickerControllerEditedImage"), cropRect = Self(rawValue: "UIImagePickerControllerCropRect"), mediaURL = Self(rawValue: "UIImagePickerControllerMediaURL"), mediaType = Self(rawValue: "UIImagePickerControllerMediaType"), imageURL = Self(rawValue: "UIImagePickerControllerImageURL"), phAsset = Self(rawValue: "UIImagePickerControllerPHAsset"), livePhoto = Self(rawValue: "UIImagePickerControllerLivePhoto"), mediaMetadata = Self(rawValue: "UIImagePickerControllerMediaMetadata") }
    open var sourceType = SourceType.photoLibrary { didSet { precondition(sourceType != .camera, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Source type 1 not available'") } }
    open var mediaTypes = [UTType.image.identifier], videoQuality = QualityType.typeMedium, allowsEditing = false, videoMaximumDuration: TimeInterval = 600
    /// What is said about the camera before that is what is shown ends the app, and here it never is.
    private func camera<V>() -> V { preconditionFailure("*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Source type must be UIImagePickerControllerSourceTypeCamera'") }
    open var cameraCaptureMode: CameraCaptureMode { get { .photo } set { camera() as Void } }
    open var cameraDevice: CameraDevice { get { .rear } set { camera() as Void } }
    open var cameraFlashMode: CameraFlashMode { get { .auto } set { camera() as Void } }
    open var showsCameraControls: Bool { get { true } set { camera() as Void } }
    open var cameraOverlayView: UIView? { get { nil } set { camera() as Void } }
    public init() { super.init(rootViewController: PictureShelf()) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    /// There is no camera on this phone.
    public class func isSourceTypeAvailable(_ t: SourceType) -> Bool { t != .camera }
    public class func isCameraDeviceAvailable(_ d: CameraDevice) -> Bool { false }
    public class func isFlashAvailable(for d: CameraDevice) -> Bool { false }
    public class func availableMediaTypes(for t: SourceType) -> [String]? { t == .camera ? nil : [UTType.image.identifier, UTType.movie.identifier] }
    public class func availableCaptureModes(for d: CameraDevice) -> [NSNumber]? { nil }
    open var cameraViewTransform: CGAffineTransform { get { .identity } set { camera() as Void } }
    open func takePicture() { camera() as Void }
    open func startVideoCapture() -> Bool { false }
    open func stopVideoCapture() {}

    fileprivate func picked(_ u: URL, _ t: UTType) {
        var info: [InfoKey: Any] = [.mediaType: (t.conforms(to: .movie) ? UTType.movie : .image).identifier]
        // A copy of the app's own, as it may do with it what it likes
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + u.pathExtension.lowercased())
        try? FileManager.default.copyItem(at: u, to: copy)
        info[t.conforms(to: .movie) ? .mediaURL : .imageURL] = copy
        if !t.conforms(to: .movie), let i = UIImage(contentsOfFile: u.path) {
            info[.originalImage] = i
            if allowsEditing {
                _noted("The screen where a picked picture is moved and scaled isn't there: its middle is taken")
                let side = min(i.size.width, i.size.height), r = CGRect(x: (i.size.width - side) / 2, y: (i.size.height - side) / 2, width: side, height: side), f = UIGraphicsImageRendererFormat()
                f.scale = i.scale
                info[.cropRect] = r
                info[.editedImage] = UIGraphicsImageRenderer(size: r.size, format: f).image { _ in i.draw(at: CGPoint(x: -r.minX, y: -r.minY)) }
            }
        }
        if let d = delegate as? any UIImagePickerControllerDelegate { d.imagePickerController(self, didFinishPickingMediaWithInfo: info) } else { dismiss(animated: true) }
    }
    fileprivate func cancelled() { if let d = delegate as? any UIImagePickerControllerDelegate { d.imagePickerControllerDidCancel(self) } else { dismiss(animated: true) } }
}

/// What it shows
private final class PictureShelf: UICollectionViewController {
    private final class Tile: UICollectionViewCell {
        let picture = UIImageView(), sign = UIImageView(image: UIImage(systemName: "video.fill"))
        override init(frame: CGRect) {
            super.init(frame: frame)
            (picture.contentMode, picture.clipsToBounds, picture.backgroundColor, sign.contentMode, sign.tintColor) = (.scaleAspectFill, true, .secondarySystemFill, .center, .secondaryLabel)
            for v in [picture, sign] { v.frame = contentView.bounds; v.autoresizingMask = [.flexibleWidth, .flexibleHeight]; contentView.addSubview(v) }
            isAccessibilityElement = true
            accessibilityTraits = .image
        }
        required init?(coder: NSCoder) { nil }
    }
    private var all: [(url: URL, type: UTType, made: Date)] = []
    private var isPlaced = false
    private let grid = UICollectionViewFlowLayout()
    init() { super.init(collectionViewLayout: grid) }
    required init?(coder: NSCoder) { nil }
    override func viewDidLoad() {
        super.viewDidLoad()
        (grid.minimumLineSpacing, grid.minimumInteritemSpacing) = (2, 2)
        collectionView.backgroundColor = .systemBackground
        collectionView.register(Tile.self, forCellWithReuseIdentifier: "picture")
        title = String(system: "Photos")
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(close))
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        all = Pictures.all((navigationController as? UIImagePickerController)?.mediaTypes.compactMap { UTType($0) } ?? [.image])
        collectionView.reloadData()
        let l = UILabel()
        (l.text, l.font, l.textColor, l.textAlignment, l.numberOfLines) = ("No Photos\n\nPictures in the folder Photos of the app's home show here.", .preferredFont(forTextStyle: .body), .secondaryLabel, .center, 0)
        collectionView.backgroundView = all.isEmpty ? l : nil
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let side = ((view.bounds.width - 4) / 3).rounded(.down)
        if grid.itemSize.width != side { grid.itemSize = CGSize(width: side, height: side) }
        if !isPlaced, !all.isEmpty { isPlaced = true; collectionView.layoutIfNeeded(); collectionView.scrollToItem(at: IndexPath(item: all.count - 1, section: 0), at: .bottom, animated: false) }
    }
    @objc private func close() { (navigationController as? UIImagePickerController)?.cancelled() }
    override func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { all.count }
    override func collectionView(_ c: UICollectionView, cellForItemAt p: IndexPath) -> UICollectionViewCell {
        let t = c.dequeueReusableCell(withReuseIdentifier: "picture", for: p) as! Tile, one = all[p.item], isFilm = one.type.conforms(to: .movie)
        t.sign.isHidden = !isFilm
        t.picture.image = isFilm ? nil : UIImage(contentsOfFile: one.url.path).flatMap { i in let k = max(grid.itemSize.width / max(1, i.size.width), grid.itemSize.height / max(1, i.size.height)) * 3; return k < 1 ? i.preparingThumbnail(of: CGSize(width: i.size.width * k, height: i.size.height * k)) : i }
        t.accessibilityLabel = "\(isFilm ? "Video" : "Photo"), \(one.made.formatted(date: .long, time: .shortened))"
        return t
    }
    override func collectionView(_ c: UICollectionView, didSelectItemAt p: IndexPath) { (navigationController as? UIImagePickerController)?.picked(all[p.item].url, all[p.item].type) }
}
