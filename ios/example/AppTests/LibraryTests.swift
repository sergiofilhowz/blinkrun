import Photos
import UIKit
import XCTest

/// The pictures of the phone as an app reads and changes them. The class empties the folder before each.
extension PhotoTests {
    private func open() async { let s = await PHPhotoLibrary.requestAuthorization(for: .readWrite); XCTAssertEqual(s, .authorized) }
    private func picture(_ w: CGFloat, _ h: CGFloat) -> UIImage { let f = UIGraphicsImageRendererFormat(); (f.scale, f.opaque) = (1, true); return UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: f).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: w, height: h)) } }
    private func add(_ w: CGFloat, _ h: CGFloat) async throws -> PHAsset {
        let i = picture(w, h)
        nonisolated(unsafe) var id = ""
        try await PHPhotoLibrary.shared().performChanges { id = PHAssetChangeRequest.creationRequestForAsset(from: i).placeholderForCreatedAsset!.localIdentifier }
        return try XCTUnwrap(PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject)
    }

    func testAPictureIsAddedFoundLikedAndTakenAway() async throws {
        await open()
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
        await open()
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
        await open()
        let a = try await add(10, 10), b = try await add(20, 20)
        try await PHPhotoLibrary.shared().performChanges { PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: "Trip").addAssets([b, a] as NSArray) }
        let all = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil), trip = try XCTUnwrap(all.firstObject)
        XCTAssertEqual([trip.localizedTitle, "\(all.count)", "\(trip.estimatedAssetCount)"], ["Trip", "1", "2"])
        XCTAssertEqual(PHAsset.fetchAssets(in: trip, options: nil).objects(at: [0, 1]), [b, a])
        try await PHPhotoLibrary.shared().performChanges { PHAssetCollectionChangeRequest(for: trip)?.removeAssets([b] as NSArray) }
        XCTAssertEqual(PHAsset.fetchAssets(in: trip, options: nil).firstObject, a)
    }
    /// A folder has albums and folders in the order that an app gives them, and takes them with it when it goes.
    func testFoldersHaveAlbumsInThem() async throws {
        await open()
        let l = PHPhotoLibrary.shared()
        nonisolated(unsafe) var ids: [String] = []
        try await l.performChanges {
            let a = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: "Rome").placeholderForCreatedAssetCollection, b = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: "Oslo").placeholderForCreatedAssetCollection
            let f = PHCollectionListChangeRequest.creationRequestForCollectionList(withTitle: "Travels"), g = PHCollectionListChangeRequest.creationRequestForCollectionList(withTitle: "North")
            g.addChildCollections([b] as NSArray)
            f.addChildCollections([a, g.placeholderForCreatedCollectionList] as NSArray)
            ids = [f.placeholderForCreatedCollectionList.localIdentifier, g.placeholderForCreatedCollectionList.localIdentifier]
        }
        func names(_ r: PHFetchResult<PHCollection>) -> [String] { (0..<r.count).map { r[$0].localizedTitle ?? "" } }
        func folder(_ i: Int) -> PHCollectionList? { PHCollectionList.fetchCollectionLists(withLocalIdentifiers: [ids[i]], options: nil).firstObject }
        let travels = try XCTUnwrap(folder(0)), north = try XCTUnwrap(folder(1))
        XCTAssertEqual([travels.collectionListType.rawValue, travels.collectionListSubtype.rawValue], [PHCollectionListType.folder.rawValue, PHCollectionListSubtype.regularFolder.rawValue])
        XCTAssertEqual([travels.canContainCollections, travels.canContainAssets, travels.canPerform(.addContent)], [true, false, true])
        XCTAssertEqual(names(PHCollection.fetchCollections(in: travels, options: nil)), ["Rome", "North"])
        XCTAssertEqual(names(PHCollection.fetchCollections(in: north, options: nil)), ["Oslo"])
        XCTAssertFalse(names(PHCollection.fetchTopLevelUserCollections(with: nil)).contains("Oslo"))
        XCTAssertEqual(PHCollectionList.fetchCollectionListsContaining(north, options: nil).firstObject, travels)
        try await l.performChanges { let r = PHCollectionListChangeRequest(for: travels, childCollections: PHCollection.fetchCollections(in: travels, options: nil))!; r.moveChildCollections(at: [1], to: 0); r.title = "Trips" }
        XCTAssertEqual(names(PHCollection.fetchCollections(in: travels, options: nil)), ["North", "Rome"])
        XCTAssertEqual(folder(0)?.localizedTitle, "Trips")
        try await l.performChanges { PHCollectionListChangeRequest(for: travels)?.removeChildCollections(at: [1]) }
        XCTAssertTrue(names(PHCollection.fetchTopLevelUserCollections(with: nil)).contains("Rome"))
        XCTAssertEqual(names(PHCollection.fetchCollections(in: PHCollectionList.transientCollectionList(with: [north, folder(0)!], title: nil), options: nil)), ["North", "Trips"])
        let rome = PHFetchOptions(); rome.predicate = NSPredicate(format: "title = %@", "Rome")
        try await l.performChanges { PHCollectionListChangeRequest.deleteCollectionLists([travels] as NSArray); PHAssetCollectionChangeRequest.deleteAssetCollections(PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: rome)) }
        XCTAssertNil(folder(1))
        // Other tests leave albums of their own.
        var left: [String] = []
        PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil).enumerateObjects { a, _, _ in left.append(a.localizedTitle ?? "") }
        XCTAssertFalse(left.contains("Oslo") || left.contains("Rome"), "\(left)")
    }
    /// A picture that is added with an edit is the edited one, and the one from before is still there for who can read what was said of the edit.
    func testAnEditKeepsWhatWasThere() async throws {
        await open()
        let first = picture(40, 20), second = picture(10, 30), l = PHPhotoLibrary.shared()
        nonisolated(unsafe) var id = ""
        try await l.performChanges {
            let r = PHAssetChangeRequest.creationRequestForAsset(from: first), o = PHContentEditingOutput(placeholderForCreatedAsset: r.placeholderForCreatedAsset!)
            o.adjustmentData = PHAdjustmentData(formatIdentifier: "com.example.turn", formatVersion: "1", data: Data("turned".utf8))
            try! second.jpegData(compressionQuality: 1)!.write(to: o.renderedContentURL)
            r.contentEditingOutput = o
            id = r.placeholderForCreatedAsset!.localIdentifier
        }
        let a = try XCTUnwrap(PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject)
        XCTAssertEqual([a.pixelWidth, a.pixelHeight], [10, 30])
        XCTAssertEqual([a.hasAdjustments, a.adjustmentsState == .userAdjusted], [true, true])
        XCTAssertEqual(a.adjustmentFormatIdentifier, "com.example.turn")
        let o = PHImageRequestOptions()
        (o.isSynchronous, o.version) = (true, .original)
        PHImageManager.default().requestImage(for: a, targetSize: PHImageManagerMaximumSize, contentMode: .default, options: o) { i, _ in XCTAssertEqual(i?.size, CGSize(width: 40, height: 20)) }
        for reads in [true, false] {
            let q = PHContentEditingInputRequestOptions(), done = expectation(description: "input")
            q.canHandleAdjustmentData = { reads && $0.formatIdentifier == "com.example.turn" }
            a.requestContentEditingInput(with: q) { i, _ in
                XCTAssertEqual(i?.adjustmentData.map { String(decoding: $0.data, as: UTF8.self) }, reads ? "turned" : nil)
                XCTAssertEqual(i?.fullSizeImageURL.flatMap { UIImage(contentsOfFile: $0.path)?.size }, reads ? CGSize(width: 40, height: 20) : CGSize(width: 10, height: 30))
                done.fulfill()
            }
            await fulfillment(of: [done], timeout: 5)
        }
        XCTAssertEqual(PHAssetResource.assetResources(for: a).map(\.type).sorted { $0.rawValue < $1.rawValue }, [.photo, .fullSizePhoto, .adjustmentData])
    }
    /// An app that was away reads from a token on what became of the library.
    func testWhatBecameOfTheLibrarySinceAToken() async throws {
        await open()
        let l = PHPhotoLibrary.shared(), kept = try NSKeyedArchiver.archivedData(withRootObject: l.currentChangeToken, requiringSecureCoding: true)
        let a = try await add(10, 10), between = l.currentChangeToken
        try await l.performChanges { PHAssetChangeRequest(for: a).isFavorite = true }
        func since(_ t: PHPersistentChangeToken) throws -> [Set<String>] {
            var out: [Set<String>] = [[], [], []]
            for c in try l.fetchPersistentChanges(since: t) { guard let d = try? c.changeDetails(for: .asset) else { continue }; out[0].formUnion(d.insertedLocalIdentifiers); out[1].formUnion(d.updatedLocalIdentifiers); out[2].formUnion(d.deletedLocalIdentifiers) }
            return out
        }
        let t = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: PHPersistentChangeToken.self, from: kept)), all = try since(t)
        XCTAssertEqual([all[0].contains(a.localIdentifier), all[1].contains(a.localIdentifier)], [true, true])
        let later = try since(between)
        XCTAssertEqual([later[0].contains(a.localIdentifier), later[1].contains(a.localIdentifier)], [false, true])
        XCTAssertEqual(try since(l.currentChangeToken), [[], [], []])
    }
    /// Who looks at an album hears what became of that album, step by step, and not of the rest of the library.
    func testWhatIsDifferentInAnAlbum() async throws {
        final class Ear: NSObject, PHPhotoLibraryChangeObserver {
            var album: PHFetchResult<PHAsset>, said: [String] = [], more: XCTestExpectation?
            init(_ a: PHFetchResult<PHAsset>) { album = a }
            func photoLibraryDidChange(_ c: PHChange) {
                let d = c.changeDetails(for: album)
                DispatchQueue.main.async {
                    if let d {
                        var moves: [String] = []
                        if d.hasMoves { d.enumerateMoves { moves.append("\($0)>\($1)") } }
                        self.said.append("gone \(Array(d.removedIndexes ?? [])) new \(Array(d.insertedIndexes ?? [])) \(moves)")
                        self.album = d.fetchResultAfterChanges
                    } else { self.said.append("same") }
                    self.more?.fulfill()
                }
            }
        }
        await open()
        let a = try await add(10, 10), b = try await add(20, 20), c = try await add(30, 30), l = PHPhotoLibrary.shared()
        nonisolated(unsafe) var id = ""
        try await l.performChanges { let r = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: "Walk"); r.addAssets([a, b, c] as NSArray); id = r.placeholderForCreatedAssetCollection.localIdentifier }
        // By what it is called by: other tests have albums too.
        let trip = try XCTUnwrap(PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [id], options: nil).firstObject), ear = Ear(PHAsset.fetchAssets(in: trip, options: nil))
        l.register(ear)
        defer { l.unregisterChangeObserver(ear) }
        func change(_ f: @escaping @Sendable () -> Void) async throws { let e = expectation(description: "heard"); ear.more = e; try await l.performChanges(f); await fulfillment(of: [e], timeout: 5) }
        try await change { PHAssetCollectionChangeRequest(for: trip)?.moveAssets(at: [2], to: 0) }
        XCTAssertEqual(ear.album.objects(at: [0, 1, 2]), [c, a, b])
        try await change { PHAssetCollectionChangeRequest(for: trip)?.removeAssets([a] as NSArray) }
        try await change { _ = PHAssetChangeRequest.creationRequestForAsset(from: UIGraphicsImageRenderer(size: CGSize(width: 5, height: 5)).image { _ in }) }
        XCTAssertEqual(ear.said, ["gone [] new [] [\"2>0\"]", "gone [1] new [] []", "same"])
    }

    fileprivate final class Ear: NSObject { var said: [String] = []; var done: XCTestExpectation?; @objc func image(_ i: UIImage, didFinishSavingWithError e: (any Error)?, contextInfo: UnsafeRawPointer) { said.append("\(i.size.width) \(e == nil)"); done?.fulfill() } }
    func testUIKitPutsAPictureIntoTheLibraryAndSaysSo() async throws {
        await open()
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
