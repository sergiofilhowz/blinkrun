@_spi(Modules) import UIKit
@_spi(Modules) import SwiftUI
import XCTest
@testable import App

/// In which language an app speaks, and what its texts are where another is spoken around them.
@MainActor final class TongueTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func words(_ v: some View) -> [String] {
        window.rootViewController = UIHostingController(rootView: v)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        func look(_ o: NSObject) -> [String] { [o.accessibilityLabel].compactMap { $0 } + ((o.accessibilityElements ?? []) + ((o as? UIView)?.subviews ?? [])).flatMap { ($0 as? NSObject).map(look) ?? [] } }
        return look(window)
    }
    private let day = Date(timeIntervalSince1970: 1_700_000_000)

    /// A folder of words as an app has it, written in English.
    private func made(_ tables: [String: [String: String]]) throws -> Bundle {
        let all = FileManager.default, home = all.temporaryDirectory.appending(path: "\(UUID().uuidString).bundle")
        try all.createDirectory(at: home, withIntermediateDirectories: true)
        try PropertyListSerialization.data(fromPropertyList: ["CFBundleDevelopmentRegion": "en", "CFBundleAllowMixedLocalizations": true], format: .xml, options: 0).write(to: home.appending(path: "Info.plist"))
        for (path, words) in tables {
            let to = home.appending(path: path)
            try all.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            try PropertyListSerialization.data(fromPropertyList: words, format: .xml, options: 0).write(to: to)
        }
        addTeardownBlock { try? FileManager.default.removeItem(at: home) }
        return try XCTUnwrap(Bundle(url: home))
    }
    func testALanguageThatIsNotThereIsTheOneItWasWrittenIn() throws {
        let b = try made(["ar.lproj/Localizable.strings": ["a": "ا"], "en.lproj/Localizable.strings": ["a": "An a", "none": ""], "pt-BR.lproj/Localizable.strings": ["a": "Um a"]])
        func said(_ k: String.LocalizationValue, _ l: String) -> String { var r = LocalizedStringResource(k, bundle: .atURL(b.bundleURL)); r.locale = Locale(identifier: l); return String(localized: r) }
        XCTAssertEqual(said("a", "pt_PT"), "Um a")
        XCTAssertEqual(said("a", "de_DE"), "An a")
        XCTAssertEqual(said("none", "en_US"), "none")
        XCTAssertEqual(b.preferredLocalizations, ["en"])
    }
    func testWordsThatGoTheOtherWayAreKeptApart() throws {
        let b = try made(["en.lproj/Localizable.strings": ["Hello %@": "مرحبا %@", "%lld files": "%lld ملفات"]])
        XCTAssertEqual(String(localized: "Hello \("Ana")", bundle: b), "مرحبا \u{2068}Ana\u{2069}")
        XCTAssertEqual(String(localized: "\(5) files", bundle: b), "5 ملفات")
        XCTAssertEqual(String(localized: "Say \("Ana")", bundle: b), "Say Ana")
        XCTAssertTrue(words(Text("Hello \("Ana")", bundle: b)).contains("مرحبا \u{2068}Ana\u{2069}"))
        XCTAssertTrue(words(Text("Hello \(5, format: .number)", bundle: b)).contains("مرحبا 5"))
    }
    func testWhatIsSaidInTheLanguageAround() {
        let day = day, all = words(VStack {
            Text("n \(1234567)"); Text(1234.5, format: .number); Text("p \(0.25, format: .percent)"); Text(day, format: .dateTime.year().month())
        }.environment(\.locale, Locale(identifier: "de_DE")))
        for s in ["n 1.234.567", "1.234,5", "p 25\u{A0}%", "Nov. 2023"] { XCTAssertTrue(all.contains(s), "\(s) in \(all)") }
    }
    func testARangeIsOfHoursOrOfDays() {
        let day = day, all = words(VStack { Text(day...day.addingTimeInterval(3600)); Text("on \(DateInterval(start: day, duration: 86400))") }.environment(\.timeZone, .gmt))
        XCTAssertTrue(all.contains("10:13\u{2013}11:13\u{202F}PM"), "\(all)")
        XCTAssertTrue(all.contains("on Nov 14 \u{2013} Nov 15"), "\(all)")
    }
    func testWhatAnAppFindsInAKey() {
        let n = 5, key = LocalizedStringKey("a \(n) \("b")"), all = Dictionary(uniqueKeysWithValues: Mirror(reflecting: key).children.map { ($0.label ?? "", $0.value) })
        XCTAssertEqual(all["key"] as? String, "a %lld %@")
        XCTAssertEqual(all["hasFormatting"] as? Bool, true)
        XCTAssertEqual((all["arguments"] as? [Any])?.count, 2)
        XCTAssertEqual(LocalizedStringKey("a"), LocalizedStringKey("a"))
        XCTAssertNotEqual(LocalizedStringKey("a \(n)"), LocalizedStringKey("a \(n)"))
    }
    /// A picture between words is as large as they are, whoever said it.
    func testAPictureInWordsOfAnotherSize() {
        func size(_ v: some View) -> CGSize { UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: 400, height: 400)) }
        XCTAssertEqual(size(Text("Hello \(Image(systemName: "star"))").font(.system(size: 11))).height, size(VStack { Text("Hello \(Image(systemName: "star"))") }.font(.system(size: 11))).height)
        XCTAssertLessThan(size(Text("Hello \(Image(systemName: "star"))").font(.system(size: 11))).height, 15)
    }
}
