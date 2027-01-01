import Photos
import UIKit
import XCTest

/// The pictures of the phone as an app reads and changes them.
@MainActor final class LibraryTests: XCTestCase {
    private let folder = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Photos", isDirectory: true)
    private func empty() { for f in [folder, URL(fileURLWithPath: NSHomeDirectory() + "/Library/.photos")] { try? FileManager.default.removeItem(at: f) } }
    override func setUp() async throws { empty(); let s = await PHPhotoLibrary.requestAuthorization(for: .readWrite); XCTAssertEqual(s, .authorized) }
    override func tearDown() async throws { empty(); try await PHPhotoLibrary.shared().performChanges { PHAssetCollectionChangeRequest.deleteAssetCollections(PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)) } }
    private func picture(_ w: CGFloat, _ h: CGFloat) -> UIImage { let f = UIGraphicsImageRendererFormat(); (f.scale, f.opaque) = (1, true); return UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: f).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: w, height: h)) } }
    private func add(_ w: CGFloat, _ h: CGFloat) async throws -> PHAsset {
        let i = picture(w, h)
        nonisolated(unsafe) var id = ""
        try await PHPhotoLibrary.shared().performChanges { id = PHAssetChangeRequest.creationRequestForAsset(from: i).placeholderForCreatedAsset!.localIdentifier }
        return try XCTUnwrap(PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject)
    }

    func testAPictureIsAddedFoundLikedAndTakenAway() async throws {
        let a = try await add(40, 20), b = try await add(30, 60)
        XCTAssertEqual([a.pixelWidth, a.pixelHeight, b.pixelWidth, b.pixelHeight], [40, 20, 30, 60])
        XCTAssertEqual(a.mediaType, .image)
        let o = PHFetchOptions()
        o.predicate = NSPredicate(format: "mediaType = %d AND pixelHeight > %d", PHAssetMediaType.image.rawValue, 30)
        XCTAssertEqual(PHAsset.fetchAssets(with: o).firstObject, b)
        o.predicate = nil
        o.sortDescriptors = [NSSortDescriptor(key: "pixelWidth", ascending: true)]
        XCTAssertEqual(PHAsset.fetchAssets(with: .image, options: o).objects(at: [0, 1]), [b, a])
        try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest(for: a).isFavorite = true }
        let liked = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .smartAlbumFavorites, options: nil).firstObject!
        XCTAssertEqual(PHAsset.fetchAssets(in: liked, options: nil).firstObject, a)
        try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.deleteAssets([a] as NSArray) }
        XCTAssertEqual(PHAsset.fetchAssets(with: nil).count, 1)
    }
    func testAPictureIsReadAsLargeAsItIsWanted() async throws {
        let a = try await add(400, 200), o = PHImageRequestOptions()
        o.isSynchronous = true
        o.resizeMode = .exact
        var sizes: [CGSize] = []
        for (size, mode) in [(CGSize(width: 100, height: 100), PHImageContentMode.aspectFit), (CGSize(width: 100, height: 100), .aspectFill), (PHImageManagerMaximumSize, .aspectFit)] {
            PHImageManager.default().requestImage(for: a, targetSize: size, contentMode: mode, options: o) { i, info in
                XCTAssertEqual(info?[PHImageResultIsDegradedKey] as? Bool, false)
                sizes.append(i?.size ?? .zero)
            }
        }
        XCTAssertEqual(sizes, [CGSize(width: 100, height: 50), CGSize(width: 100, height: 100), CGSize(width: 400, height: 200)])
        // Without options a small one comes first, and both after the call.
        let done = expectation(description: "both")
        var small: [Bool] = []
        PHImageManager.default().requestImage(for: a, targetSize: CGSize(width: 300, height: 300), contentMode: .aspectFit, options: nil) { _, info in
            small.append(info?[PHImageResultIsDegradedKey] as? Bool ?? false)
            if small.last == false { done.fulfill() }
        }
        XCTAssertTrue(small.isEmpty)
        await fulfillment(of: [done], timeout: 5)
        XCTAssertEqual(small, [true, false])
    }
    func testAnAlbumHasWhatIsPutInIt() async throws {
        let a = try await add(10, 10), b = try await add(20, 20)
        try await PHPhotoLibrary.shared().performChanges { PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: "Trip").addAssets([b, a] as NSArray) }
        let all = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil), trip = try XCTUnwrap(all.firstObject)
        XCTAssertEqual([trip.localizedTitle, "\(all.count)", "\(trip.estimatedAssetCount)"], ["Trip", "1", "2"])
        XCTAssertEqual(PHAsset.fetchAssets(in: trip, options: nil).objects(at: [0, 1]), [b, a])
        try await PHPhotoLibrary.shared().performChanges { PHAssetCollectionChangeRequest(for: trip)?.removeAssets([b] as NSArray) }
        XCTAssertEqual(PHAsset.fetchAssets(in: trip, options: nil).firstObject, a)
    }

    private final class Ear: NSObject { var said: [String] = []; var done: XCTestExpectation?; @objc func image(_ i: UIImage, didFinishSavingWithError e: (any Error)?, contextInfo: UnsafeRawPointer) { said.append("\(i.size.width) \(e == nil)"); done?.fulfill() } }
    func testUIKitPutsAPictureIntoTheLibraryAndSaysSo() async throws {
        let ear = Ear()
        ear.done = expectation(description: "saved")
        UIImageWriteToSavedPhotosAlbum(picture(50, 50), ear, #selector(Ear.image(_:didFinishSavingWithError:contextInfo:)), nil)
        await fulfillment(of: [ear.done!], timeout: 5)
        XCTAssertEqual(ear.said, ["50.0 true"])
        let o = PHFetchOptions()
        o.predicate = NSPredicate(format: "pixelWidth == 50")
        XCTAssertEqual(PHAsset.fetchAssets(with: o).firstObject?.pixelHeight, 50)
    }
}
