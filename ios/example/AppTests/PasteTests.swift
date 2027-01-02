import UIKit
import XCTest

/// What is copied and pasted is more than words: providers, pictures, colours, an app's own things.
@MainActor final class PasteTests: XCTestCase {
    private final class Card: NSObject, NSItemProviderWriting, NSItemProviderReading {
        let name: String
        init(_ n: String) { name = n }
        static var writableTypeIdentifiersForItemProvider: [String] { ["com.example.card", "public.utf8-plain-text"] }
        func loadData(withTypeIdentifier t: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { done(Data((t == "com.example.card" ? "card " + name : name).utf8), nil); return nil }
        static var readableTypeIdentifiersForItemProvider: [String] { ["com.example.card"] }
        static func object(withItemProviderData d: Data, typeIdentifier: String) throws -> Self { Card("read " + String(decoding: d, as: UTF8.self)) as! Self }
    }
    private func picture() -> UIImage { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return UIGraphicsImageRenderer(size: CGSize(width: 10, height: 6), format: f).image { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 10, height: 6)) } }
    private func load(_ p: NSItemProvider, _ c: any NSItemProviderReading.Type) async throws -> any NSItemProviderReading {
        try await withCheckedThrowingContinuation { k in _ = p.loadObject(ofClass: c) { o, e in XCTAssertFalse(Thread.isMainThread); nonisolated(unsafe) let o = o; if let o { k.resume(returning: o) } else { k.resume(throwing: e!) } } }
    }
    /// Who has the newer methods, which are told of several places at once, isn't asked the older ones.
    func testADelegateIsAskedOfSeveralPlaces() async throws {
        final class Newer: NSObject, UITextViewDelegate {
            var told: [String] = []
            func textView(_ v: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool { told.append("older"); return true }
            func textView(_ v: UITextView, shouldChangeTextInRanges ranges: [NSValue], replacementText text: String) -> Bool { told.append("\(ranges.map(\.rangeValue)) \(text)"); return text != "no" }
        }
        final class Older: NSObject, UITextViewDelegate {
            var told: [NSRange] = []
            func textView(_ v: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool { told.append(range); return true }
        }
        let v = UITextView(), a = Newer(), b = Older()
        (v.text, v.delegate) = ("words", a)
        v.selectedRange = NSRange(location: 1, length: 2)
        func paste(_ s: String) async throws { v.paste(itemProviders: [NSItemProvider(object: s as NSString)]); try await Task.sleep(for: .milliseconds(100)) }
        try await paste("no")
        try await paste("yes")
        XCTAssertEqual(a.told, ["[{1, 2}] no", "[{1, 2}] yes"])
        XCTAssertEqual(v.text, "wyesds")
        v.delegate = b
        try await paste("!")
        XCTAssertEqual(b.told, [NSRange(location: 4, length: 0)])
    }
    func testProvidersOfEveryKind() async throws {
        let bytes = NSItemProvider()
        bytes.registerDataRepresentation(forTypeIdentifier: "public.png", visibility: .all) { [d = picture().pngData()] done in done(d, nil); return nil }
        XCTAssertTrue(bytes.canLoadObject(ofClass: UIImage.self))
        XCTAssertFalse(bytes.canLoadObject(ofClass: String.self))
        let i = try await load(bytes, UIImage.self) as? UIImage
        XCTAssertEqual(i?.size, CGSize(width: 10, height: 6))
        do { _ = try await load(bytes, NSString.self); XCTFail() } catch { XCTAssertEqual((error as NSError).domain, NSItemProvider.errorDomain) }
        let own = Card("Ann"), p = NSItemProvider(object: own)
        XCTAssertEqual(p.registeredTypeIdentifiers, ["com.example.card", "public.utf8-plain-text"])
        let same = try await load(p, Card.self), words = try await load(p, NSString.self)
        XCTAssertTrue(same === own)
        XCTAssertEqual(words as? NSString, "Ann")
        let raw = NSItemProvider(item: Data("x".utf8) as NSData, typeIdentifier: "com.example.card"), read = try await load(raw, Card.self)
        XCTAssertEqual((read as? Card)?.name, "read x")
    }
    func testThePasteboardKeepsObjects() {
        let b = UIPasteboard.withUniqueName()
        b.setObjects([Card("Ann"), "words" as NSString])
        XCTAssertEqual(b.strings, ["Ann", "words"])
        XCTAssertEqual(b.data(forPasteboardType: "com.example.card"), Data("card Ann".utf8))
        b.setObjects([picture()])
        XCTAssertTrue(b.hasImages)
        XCTAssertEqual(b.image?.size, CGSize(width: 10, height: 6))
        b.color = .red
        XCTAssertEqual(b.color, .red)
        UIPasteboard.remove(withName: b.name)
    }
    private final class Takes: UIView {
        var got: [NSItemProvider] = []
        override func paste(itemProviders all: [NSItemProvider]) { got = all }
    }
    func testAButtonThatPastes() {
        let t = Takes(), c = UIPasteControl.Configuration()
        t.pasteConfiguration = UIPasteConfiguration(forAccepting: UIImage.self)
        c.displayMode = .iconOnly
        UIPasteboard.general.string = "words"
        let b = UIPasteControl(configuration: c)
        b.target = t
        XCTAssertFalse(b.isEnabled)
        UIPasteboard.general.image = picture()
        XCTAssertTrue(b.isEnabled)
        (b.subviews.first as? UIButton)?.sendActions(for: .touchUpInside)
        XCTAssertEqual(t.got.count, 1)
        UIPasteboard.general.items = []
        XCTAssertFalse(b.isEnabled)
    }
    private final class Shouts: NSObject, UITextPasteDelegate {
        func textPasteConfigurationSupporting(_ s: any UITextPasteConfigurationSupporting, transform i: any UITextPasteItem) {
            _ = i.itemProvider.loadObject(ofClass: String.self) { w, _ in DispatchQueue.main.async { if let w { i.setResult(string: w.uppercased()) } else { i.setNoResult() } } }
        }
    }
    func testTextIsPastedByWayOfItsDelegate() async throws {
        let w = UIWindow.ofThePhone(), v = UITextView(frame: CGRect(x: 0, y: 100, width: 300, height: 200)), d = Shouts()
        w.rootViewController = UIViewController()
        w.makeKeyAndVisible()
        w.rootViewController!.view.addSubview(v)
        v.text = "ab"
        v.selectedRange = NSRange(location: 1, length: 0)
        v.pasteDelegate = d
        v.paste(itemProviders: [NSItemProvider(object: "one " as NSString), NSItemProvider(), NSItemProvider(object: "two" as NSString)])
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(v.text, "aONE TWOb")
        v.pasteDelegate = nil
        v.allowsEditingTextAttributes = true
        v.paste(itemProviders: [NSItemProvider(object: picture())])
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(v.textStorage.attribute(.attachment, at: 8, effectiveRange: nil).map { ($0 as? NSTextAttachment)?.image?.size }, CGSize(width: 10, height: 6))
        w.isHidden = true
    }
    func testKeysOfTheApp() async throws {
        final class Keys: UIInputViewController { override func viewDidLoad() { super.viewDidLoad(); view.frame.size.height = 200; (view as! UIInputView).allowsSelfSizing = true } }
        final class Writes: UITextView { let keys = Keys(); override var inputViewController: UIViewController? { keys } }
        let w = UIWindow.ofThePhone(), v = Writes(frame: CGRect(x: 0, y: 100, width: 300, height: 200))
        w.rootViewController = UIViewController()
        w.makeKeyAndVisible()
        w.rootViewController!.view.addSubview(v)
        v.text = "one two"
        v.becomeFirstResponder()
        v.selectedRange = NSRange(location: 3, length: 0)
        let p = v.keys.textDocumentProxy
        XCTAssertEqual(p.documentContextBeforeInput, "one")
        XCTAssertEqual(p.documentContextAfterInput, " two")
        p.adjustTextPosition(byCharacterOffset: 2)
        p.insertText("x")
        p.deleteBackward()
        p.insertText("y")
        XCTAssertEqual(v.text, "one tywo")
        v.keys.dismissKeyboard()
        XCTAssertFalse(v.isFirstResponder)
        w.isHidden = true
    }
}
