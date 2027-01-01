@_spi(Fingers) @_spi(Modules) import UIKit
import PhotosUI
import SwiftUI
import XCTest
@testable import App

/// The pictures of the phone are those in the folder `Photos` of the app's home.
@MainActor final class PhotoTests: XCTestCase {
    private var window: UIWindow!
    private let folder = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Photos", isDirectory: true)
    override func setUp() async throws { window = UIWindow(frame: UIScreen.main.bounds); try? FileManager.default.removeItem(at: folder) }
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
    private func opened(_ names: [String], at y: CGFloat) throws -> Seen {
        if !names.isEmpty { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        for (n, name) in names.enumerated() {
            let size = CGSize(width: 4 + n, height: 4), how = UIGraphicsImageRendererFormat()
            how.scale = 1
            let to = folder.appendingPathComponent(name)
            try UIGraphicsImageRenderer(size: size, format: how).pngData { c in UIColor.red.setFill(); c.fill(CGRect(origin: .zero, size: size)) }.write(to: to)
            try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1000 + Double(n))], ofItemAtPath: to.path)
        }
        let seen = Seen()
        window.rootViewController = UIHostingController(rootView: Asks(seen: seen))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        tap(200, y)
        XCTAssertNotNil(window.rootViewController?.presentedViewController)
        return seen
    }
    private func width(_ p: PhotosPickerItem?) async throws -> CGFloat? { try await p?.loadTransferable(type: Data.self).flatMap { UIImage(data: $0) }?.size.width }

    func testAPictureThatIsTappedIsChosenAndThePickerGoes() async throws {
        let seen = try opened(["a.png", "b.png", "notes.txt"], at: 50)
        tap(200, 200)
        let got = try await width(seen.one)
        XCTAssertEqual(got, 5)
        XCTAssertNil(window.rootViewController?.presentedViewController)
    }
    func testSomeAreChosenOnceTheyAreAddedAndNotMoreThanTheAppWants() async throws {
        let seen = try opened(["a.png", "b.png", "c.png"], at: 150)
        for x in [330, 60, 200] as [CGFloat] { tap(x, 200) }
        XCTAssertTrue(seen.some.isEmpty)
        tap(364, 100)
        var all: [CGFloat?] = []
        for one in seen.some { all.append(try await width(one)) }
        XCTAssertEqual(all, [4, 6])
    }
    func testClosingItChoosesNothing() throws {
        let seen = try opened([], at: 50)
        tap(38, 100)
        XCTAssertNil(seen.one)
        XCTAssertNil(window.rootViewController?.presentedViewController)
    }
}
