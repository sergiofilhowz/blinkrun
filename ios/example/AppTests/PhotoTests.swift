@_spi(Fingers) @_spi(Modules) import UIKit
import PhotosUI
import SwiftUI
import XCTest
@testable import App

/// The pictures of the phone are those in the folder `Photos` of the app's home.
@MainActor final class PhotoTests: XCTestCase {
    private var window: UIWindow!
    private let folder = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Photos", isDirectory: true)
    override func setUp() async throws { window = .ofThePhone(); UserDefaults(suiteName: "com.apple.mobileslideshow.picker")?.set(true, forKey: "com.apple.photos.picker.onboarded"); try? FileManager.default.removeItem(at: folder) }
    override func tearDown() async throws { window.isHidden = true; try? FileManager.default.removeItem(at: folder) }
    private func wait(_ s: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
    private func tap(_ x: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: x, y: y), in: window); f.down(); f.up(); wait(0.7) }

    private final class Seen { var one: PhotosPickerItem?, some: [PhotosPickerItem] = [] }
    private struct Asks: View {
        let seen: Seen
        @State private var one: PhotosPickerItem?
        @State private var some: [PhotosPickerItem] = []
        var body: some View {
            VStack(spacing: 0) {
                PhotosPicker(selection: $one, matching: .images) { Color.blue.frame(height: 100) }
                PhotosPicker(selection: $some, maxSelectionCount: 2, matching: .images) { Color.red.frame(height: 100) }
                Spacer()
            }
            .ignoresSafeArea()
            .onChange(of: one) { seen.one = one }
            .onChange(of: some) { seen.some = some }
        }
    }
    private func opened(_ names: [String], at y: CGFloat?, _ page: (Seen) -> some View = { Asks(seen: $0) }) throws -> Seen {
        if !names.isEmpty { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        for (n, name) in names.enumerated() {
            let size = CGSize(width: 4 + n, height: 4), how = UIGraphicsImageRendererFormat()
            how.scale = 1
            let to = folder.appendingPathComponent(name)
            try UIGraphicsImageRenderer(size: size, format: how).pngData { c in UIColor.red.setFill(); c.fill(CGRect(origin: .zero, size: size)) }.write(to: to)
            try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1000 + Double(n))], ofItemAtPath: to.path)
        }
        let seen = Seen()
        window.rootViewController = UIHostingController(rootView: page(seen))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        guard let y else { wait(0.3); return seen }
        tap(200, y)
        XCTAssertNotNil(window.rootViewController?.presentedViewController)
        return seen
    }
    private func width(_ p: PhotosPickerItem?) async throws -> CGFloat? { try await p?.loadTransferable(type: Data.self).flatMap { UIImage(data: $0) }?.size.width }

    func testAPictureThatIsTappedIsChosenAndThePickerGoes() async throws {
        let seen = try opened(["a.png", "b.png", "notes.txt"], at: 70)
        // The newest comes first.
        tap(200, 200)
        let got = try await width(seen.one)
        XCTAssertEqual(got, 4)
        XCTAssertNil(window.rootViewController?.presentedViewController)
    }
    func testSomeAreChosenOnceTheyAreAddedAndNotMoreThanTheAppWants() async throws {
        let seen = try opened(["a.png", "b.png", "c.png"], at: 150)
        for x in [330, 60, 200] as [CGFloat] { tap(x, 200) }
        XCTAssertTrue(seen.some.isEmpty)
        tap(364, 100)
        var all: [CGFloat?] = []
        for one in seen.some { all.append(try await width(one)) }
        XCTAssertEqual(all, [6, 4])
    }
    /// One that stands in the page tells of each choice, and keeps the order that the finger had.
    private struct Inline: View {
        let seen: Seen
        @State private var some: [PhotosPickerItem] = []
        var body: some View {
            PhotosPicker(selection: $some, selectionBehavior: .continuousAndOrdered, matching: .images) { Text("unseen") }
                .photosPickerStyle(.inline).photosPickerAccessoryVisibility(.hidden).photosPickerDisabledCapabilities(.selectionActions)
                .frame(height: 400).frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea()
                .onChange(of: some) { seen.some = some }
        }
    }
    func testOneInThePageTellsOfEachChoice() async throws {
        let seen = try opened(["a.png", "b.png", "c.png"], at: nil) { Inline(seen: $0) }
        func widths() async throws -> [CGFloat?] { var all: [CGFloat?] = []; for one in seen.some { all.append(try await width(one)) }; return all }
        tap(330, 60)
        var got = try await widths()
        XCTAssertEqual(got, [4])
        tap(60, 60)
        got = try await widths()
        XCTAssertEqual(got, [4, 6])
        tap(330, 60)
        got = try await widths()
        XCTAssertEqual(got, [6])
    }
    private final class Hears: PHPickerViewControllerDelegate { var said: [[String?]] = []; func picker(_ p: PHPickerViewController, didFinishPicking all: [PHPickerResult]) { said.append(all.map(\.itemProvider.suggestedName)) } }
    /// The app changes what is chosen in a picker that is open, by the names of the library.
    func testTheAppChangesWhatIsChosen() throws {
        let hears = Hears()
        var c = PHPickerConfiguration(photoLibrary: .shared())
        (c.selectionLimit, c.selection, c.mode) = (0, .continuousAndOrdered, .default)
        _ = try opened(["a.png", "b.png", "c.png"], at: nil) { _ in Color.white }
        let ids = Dictionary(uniqueKeysWithValues: PHAsset.fetchAssets(with: nil).objects(at: PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized ? [0, 1, 2] : []).map { ($0.pixelWidth, $0.localIdentifier) })
        try XCTSkipIf(ids.isEmpty, "the library is closed to this app")
        let p = PHPickerViewController(configuration: c)
        p.delegate = hears
        window.rootViewController = p
        window.layoutIfNeeded(); wait(0.2)
        for x in [60, 200] as [CGFloat] { tap(x, 200) }
        XCTAssertEqual(hears.said, [["c"], ["c", "b"]])
        p.moveAsset(withIdentifier: ids[5]!, afterAssetWithIdentifier: nil)
        tap(330, 200)
        p.deselectAssets(withIdentifiers: [ids[6]!]); wait(0.1)
        tap(330, 200)
        XCTAssertEqual(hears.said.dropFirst(2).map { $0 }, [["b", "c", "a"], ["b"]])
    }
    func testClosingItChoosesNothing() throws {
        let seen = try opened([], at: 70)
        tap(38, 100)
        XCTAssertNil(seen.one)
        XCTAssertNil(window.rootViewController?.presentedViewController)
    }
}
