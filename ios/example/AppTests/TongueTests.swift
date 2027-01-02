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
        XCTAssertEqual(said("none", "en_US"), "")
        XCTAssertEqual(b.preferredLocalizations, ["en"])
    }
    /// An app in one language may have its words beside the folders of the languages.
    @MainActor func testWordsWithoutALanguage() throws {
        let b = try made(["Localizable.strings": ["tab.first": "The first of them"]])
        XCTAssertEqual(b.localizedString(forKey: "tab.first", value: nil, table: nil), "The first of them")
        XCTAssertEqual(String(localized: "tab.first", bundle: b), "The first of them")
        XCTAssertEqual(ImageRenderer(content: Text("tab.first", bundle: b)).uiImage?.size, ImageRenderer(content: Text(verbatim: "The first of them")).uiImage?.size)
        let both = try made(["Localizable.strings": ["a": "nobody's"], "pt-BR.lproj/Localizable.strings": ["a": "Um a", "b": "Um b"]])
        XCTAssertEqual(both.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: "pt-BR"), both.bundlePath + "/Localizable.strings")
        XCTAssertEqual(both.paths(forResourcesOfType: "strings", inDirectory: nil, forLocalization: "pt-BR").count, 1)
    }
    func testWordsThatGoTheOtherWayAreKeptApart() throws {
        let b = try made(["en.lproj/Localizable.strings": ["Hello %@": "مرحبا %@", "%lld files": "%lld ملفات"]])
        XCTAssertEqual(String(localized: "Hello \("Ana")", bundle: b), "مرحبا \u{2068}Ana\u{2069}")
        XCTAssertEqual(String(localized: "\(5) files", bundle: b), "5 ملفات")
        XCTAssertEqual(String(localized: "Say \("Ana")", bundle: b), "Say Ana")
        XCTAssertTrue(words(Text("Hello \("Ana")", bundle: b)).contains("مرحبا \u{2068}Ana\u{2069}"))
        XCTAssertTrue(words(Text("Hello \(5, format: .number)", bundle: b)).contains("مرحبا 5"))
        // Between words from the left only what goes to the left is.
        XCTAssertTrue(words(Text("Say \("مرحبا") \("5")")).contains("Say \u{2068}مرحبا\u{2069} 5"))
    }
    /// Translated as nothing, a string is that and a text has its key.
    func testNothingIsATranslationToo() throws {
        let b = try made(["en.lproj/Localizable.strings": ["none": ""]])
        XCTAssertEqual(String(localized: "none", bundle: b), "")
        XCTAssertTrue(words(Text("none", bundle: b)).contains("none"))
    }
    func testWhatIsSaidInTheLanguageAround() {
        let day = day, all = words(VStack {
            Text("n \(1234567)"); Text(1234.5, format: .number); Text("p \(0.25, format: .percent)"); Text(day, format: .dateTime.year().month())
        }.environment(\.locale, Locale(identifier: "de_DE")))
        for s in ["n 1.234.567", "1.234,5", "p 25\u{A0}%", "Nov. 2023"] { XCTAssertTrue(all.contains(s), "\(s) in \(all)") }
    }
    /// What a style has of its own doesn't count against what is around the text.
    func testTheLanguageAndTheZoneAroundWinOverTheStyles() {
        let day = day, french = Locale(identifier: "fr_FR"), all = words(VStack {
            Text(1234.5, format: .number.locale(french)); Text(day, format: Date.FormatStyle(date: .long, time: .shortened, locale: french, timeZone: .gmt))
            Text("f \(1234.5 as NSNumber, formatter: { let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = french; return f }())"); Text({ var r = LocalizedStringResource("n \(1234567)"); r.locale = french; return r }())
        }.environment(\.locale, Locale(identifier: "de_DE")).environment(\.timeZone, TimeZone(identifier: "Asia/Tokyo")!))
        for s in ["1.234,5", "15. November 2023 um 7:13", "f 1.234,5", "n 1.234.567"] { XCTAssertTrue(all.contains { $0.replacingOccurrences(of: "07:13", with: "7:13") == s }, "\(s) in \(all)") }
    }
    func testARangeIsOfHoursOrOfDays() {
        let day = day, all = words(VStack { Text(day...day.addingTimeInterval(3600)); Text("on \(DateInterval(start: day, duration: 86400))") }.environment(\.timeZone, .gmt))
        XCTAssertTrue(all.contains("10:13\u{2013}11:13\u{202F}PM"), "\(all)")
        XCTAssertTrue(all.contains("on Nov 14 \u{2013} Nov 15"), "\(all)")
        // Less than a day has hours, also over midnight, and no time at all has the same one twice.
        let more = words(VStack { Text(day...day.addingTimeInterval(7200)); Text(day...day) }.environment(\.timeZone, .gmt))
        XCTAssertTrue(more.contains("10:13\u{202F}PM\u{2013}12:13\u{202F}AM"), "\(more)")
        XCTAssertTrue(more.contains("10:13\u{2013}10:13\u{202F}PM"), "\(more)")
    }
    func testWhatAnAppFindsInAKey() {
        let n = 5, key = LocalizedStringKey("a \(n) \("b")"), all = Dictionary(uniqueKeysWithValues: Mirror(reflecting: key).children.map { ($0.label ?? "", $0.value) })
        XCTAssertEqual(all["key"] as? String, "a %lld %@")
        XCTAssertEqual(all["hasFormatting"] as? Bool, true)
        XCTAssertEqual((all["arguments"] as? [Any])?.count, 2)
        XCTAssertEqual(LocalizedStringKey("a"), LocalizedStringKey("a"))
        XCTAssertNotEqual(LocalizedStringKey("a \(n)"), LocalizedStringKey("a \(n)"))
        XCTAssertEqual(LocalizedStringKey("a \(Text("b"))"), LocalizedStringKey("a \(Text("b"))"))
    }
    /// A picture between words is as large as they are, whoever said it.
    func testAPictureInWordsOfAnotherSize() {
        func size(_ v: some View) -> CGSize { UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: 400, height: 400)) }
        XCTAssertEqual(size(Text("Hello \(Image(systemName: "star"))").font(.system(size: 11))).height, size(VStack { Text("Hello \(Image(systemName: "star"))") }.font(.system(size: 11))).height)
        XCTAssertLessThan(size(Text("Hello \(Image(systemName: "star"))").font(.system(size: 11))).height, 15)
    }
}
