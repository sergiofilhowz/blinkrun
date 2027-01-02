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
    private final class Asked: NSObject, UITextFieldDelegate {
        var told: [NSRange] = []
        func textField(_ f: UITextField, shouldChangeCharactersIn r: NSRange, replacementString s: String) -> Bool { told.append(r); return true }
    }
    /// Several things come with a space between them, and one before and behind all of them.
    func testWhatIsPastedStandsApart() {
        let f = UITextField(), window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        window.addSubview(f); window.makeKeyAndVisible()
        defer { window.isHidden = true }
        f.becomeFirstResponder()
        func chosen(_ i: Int, _ n: Int = 0) { let p = f.position(from: f.beginningOfDocument, offset: i)!; f.selectedTextRange = f.textRange(from: p, to: f.position(from: p, offset: n)!) }
        func pasted(_ all: [String], in t: String = "words", at i: Int, over n: Int = 0) -> String? {
            f.text = t
            chosen(i, n)
            UIPasteboard.general.strings = all
            f.paste(nil)
            return f.text
        }
        XCTAssertEqual(pasted(["jay", "no"], at: 5), "words jay no")
        XCTAssertEqual(pasted(["jay", "no", "owl"], at: 0), "jay no owl words")
        XCTAssertEqual(pasted(["jay"], at: 2), "wo jay rds")
        XCTAssertEqual(pasted(["jay"], in: "words and", at: 6), "words jay and")
        XCTAssertEqual(pasted(["jay"], in: "words and more", at: 7, over: 1), "words a jay d more")
        // Also beside signs, but for one that leans on what comes, and where blanks are or nobody writes any.
        XCTAssertEqual(pasted([", jay"], at: 5), "words , jay")
        XCTAssertEqual(pasted(["jay"], in: "words,", at: 6), "words, jay")
        XCTAssertEqual(pasted(["jay."], at: 0), "jay. words")
        XCTAssertEqual(pasted(["jay"], in: "(", at: 1), "(jay")
        XCTAssertEqual(pasted([" jay "], at: 5), "words jay ")
        XCTAssertEqual(pasted(["34"], in: "12", at: 2), "12 34")
        XCTAssertEqual(pasted(["\u{1F600}"], at: 5), "words \u{1F600}")
        XCTAssertEqual(pasted(["\u{8A9E}"], in: "\u{65E5}\u{672C}", at: 2), "\u{65E5}\u{672C}\u{8A9E}")
        XCTAssertEqual(pasted([""], at: 5), "words ")
        XCTAssertEqual(pasted(["jay\n", "no"], at: 5), "words jay  no")
        // What is cut out leaves no blank too many, and the app is told of what was chosen.
        let ear = Asked()
        f.delegate = ear
        func cut(_ t: String, _ i: Int, _ n: Int) -> String? { f.text = t; chosen(i, n); f.cut(nil); XCTAssertEqual(ear.told.last, NSRange(location: i, length: n)); return f.text }
        XCTAssertEqual(cut("one two three", 4, 3), "one three")
        XCTAssertEqual(UIPasteboard.general.string, "two")
        XCTAssertEqual(cut("one two three", 0, 3), "two three")
        XCTAssertEqual(cut("one two three", 8, 5), "one two")
        XCTAssertEqual(cut("one two, three", 4, 3), "one, three")
        XCTAssertEqual(cut("one (two) three", 5, 3), "one () three")
        XCTAssertEqual(cut("one two three", 5, 1), "one to three")
        XCTAssertEqual(cut("one two three", 4, 4), "one three")
        f.delegate = nil
        f.keyboardType = .emailAddress
        XCTAssertEqual(pasted(["jay", "no"], at: 5), "wordsjay no")
        (f.keyboardType, f.smartInsertDeleteType) = (.default, .no)
        XCTAssertEqual(pasted(["jay", "no"], at: 5), "wordsjayno")
        (f.smartInsertDeleteType, f.isSecureTextEntry) = (.default, true)
        XCTAssertEqual(pasted(["jay"], at: 5), "wordsjay")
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
        // Another one is made of its bytes, also where nobody left the app.
        let other = try await load(p, Card.self), words = try await load(p, NSString.self)
        XCTAssertFalse(other === own)
        XCTAssertEqual((other as? Card)?.name, "read card Ann")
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
    /// Measured: a link is words too, and words that are a link are one; a picture has three types, and the first says most.
    func testWhatIsKeptAsWhat() async throws {
        let b = UIPasteboard.withUniqueName()
        defer { UIPasteboard.remove(withName: b.name) }
        XCTAssertEqual(b.changeCount, 2)
        b.url = URL(string: "https://example.com")
        XCTAssertEqual(b.types, ["public.url", "public.utf8-plain-text"])
        XCTAssertEqual(b.string, "https://example.com")
        b.string = "https://example.com/x"
        XCTAssertEqual(b.types, ["public.utf8-plain-text", "public.url"])
        XCTAssertEqual(b.url, URL(string: "https://example.com/x"))
        b.string = "words"
        XCTAssertFalse(b.hasURLs)
        b.image = picture()
        XCTAssertEqual(b.types, ["com.apple.uikit.image", "public.png", "public.jpeg"])
        let i = try await load(b.itemProviders[0], UIImage.self) as? UIImage
        XCTAssertEqual(i?.size, CGSize(width: 10, height: 6))
        b.setData(Data("d".utf8), forPasteboardType: "public.utf8-plain-text")
        XCTAssertEqual(b.value(forPasteboardType: "public.utf8-plain-text") as? String, "d")
        XCTAssertEqual(b.changeCount, 7)
    }
    /// Words with their looks are still that when they come back, and a file is a place as well.
    func testWhatGoesByItself() async throws {
        let bold = NSAttributedString(string: "bold", attributes: [.font: UIFont.boldSystemFont(ofSize: 20)]), p = NSItemProvider(object: bold)
        XCTAssertEqual(p.registeredTypeIdentifiers, ["com.apple.uikit.attributedstring", "com.apple.rtfd", "com.apple.flat-rtfd", "public.utf8-plain-text"])
        let back = try await load(p, NSAttributedString.self) as? NSAttributedString
        XCTAssertEqual((back?.attribute(.font, at: 0, effectiveRange: nil) as? UIFont)?.pointSize, 20)
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("red.png")
        try picture().pngData()!.write(to: u)
        let f = NSItemProvider(contentsOf: u)!
        XCTAssertEqual(f.registeredTypeIdentifiers, ["public.png", "public.file-url", "public.url"])
        XCTAssertNil(f.suggestedName)
        let name = await withCheckedContinuation { k in _ = f.loadFileRepresentation(forTypeIdentifier: "public.png") { u, _ in k.resume(returning: u?.lastPathComponent) } }
        XCTAssertEqual(name, "PNG image.png")
        let broken = NSItemProvider()
        broken.registerDataRepresentation(forTypeIdentifier: "public.png", visibility: .all) { $0(Data([1, 2, 3]), nil); return nil }
        let (none, why) = await withCheckedContinuation { k in _ = broken.loadObject(ofClass: UIImage.self) { o, e in k.resume(returning: (o == nil, e == nil)) } }
        XCTAssertTrue(none && why)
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
        // It says nothing of it but by its looks.
        func press() { b.subviews.compactMap { $0 as? UIButton }.first?.sendActions(for: .touchUpInside); b.sendActions(for: .touchUpInside) }
        press()
        XCTAssertEqual(t.got.count, 0)
        UIPasteboard.general.image = picture()
        press()
        XCTAssertEqual(t.got.count, 1)
        UIPasteboard.general.items = []
        press()
        XCTAssertEqual(t.got.count, 1)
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
        final class Writes: UITextView { let keys = Keys(); override var inputViewController: UIInputViewController? { keys } }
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
