import AudioToolbox
import AVFoundation
import SwiftUI
import UIKit
import VideoToolbox
import XCTest

private struct Mood: UITraitDefinition { static let defaultValue = 0 }
private struct MoodKey: UITraitBridgedEnvironmentKey {
    static let defaultValue = 0
    static func read(from t: UITraitCollection) -> Int { t[Mood.self] }
    static func write(to t: inout any UIMutableTraits, value: Int) { t[Mood.self] = value }
}
extension EnvironmentValues { fileprivate var mood: Int { get { self[MoodKey.self] } set { self[MoodKey.self] = newValue } } }

/// What goes from one framework to another: traits to an environment and back, sound and pictures to files and buffers, text to the pasteboard.
@MainActor final class AcrossTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene) }
    override func tearDown() async throws { window.isHidden = true; window = nil }
    private func shows(_ c: UIViewController) { window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded() }

    private final class Inner: UIView { var moods: [Int] = []; override func layoutSubviews() { super.layoutSubviews(); moods.append(traitCollection[Mood.self]) } }
    private struct Held: UIViewRepresentable {
        let view: Inner
        func makeUIView(context: Context) -> Inner { view }
        func updateUIView(_ v: Inner, context: Context) { v.setNeedsLayout() }
    }
    private struct Reads: View {
        @Environment(\.mood) var mood
        let says: (Int) -> Void, view: Inner
        var body: some View { let _ = says(mood); Held(view: view).environment(\.mood, mood + 10) }
    }

    func testATraitOfTheAppsIsAnEnvironmentValueAndBack() {
        var said: [Int] = []
        let view = Inner(), host = UIHostingController(rootView: Reads(says: { said.append($0) }, view: view))
        host.traitOverrides[Mood.self] = 3
        shows(host)
        XCTAssertEqual(said.last, 3)
        XCTAssertEqual(view.moods.last, 13)
        host.traitOverrides[Mood.self] = 4
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date() + 0.05)
        XCTAssertEqual(said.last, 4)
        XCTAssertEqual(view.moods.last, 14)
    }

    func testSoundIsReadAtAnotherPace() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("tone-\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let whole = try XCTUnwrap(AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 44_100, channels: 2, interleaved: true))
        try {
            let file = try AVAudioFile(forWriting: url, settings: whole.settings, commonFormat: .pcmFormatInt16, interleaved: true)
            let b = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: whole, frameCapacity: 44_100))
            b.frameLength = 44_100
            for i in 0..<44_100 { for c in 0..<2 { b.int16ChannelData![0][2 * i + c] = Int16(8_000 * sin(Double(i) * 2 * .pi * 441 / 44_100)) } }
            try file.write(from: b)
        }()
        var file: ExtAudioFileRef?
        XCTAssertEqual(ExtAudioFileOpenURL(url as CFURL, &file), noErr)
        let f = try XCTUnwrap(file)
        defer { ExtAudioFileDispose(f) }
        var to = AudioStreamBasicDescription(mSampleRate: 16_000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
        XCTAssertEqual(ExtAudioFileSetProperty(f, kExtAudioFileProperty_ClientDataFormat, UInt32(MemoryLayout.size(ofValue: to)), &to), noErr)
        var all: [Int16] = []
        while true {
            var part = [Int16](repeating: 0, count: 4_096), n: UInt32 = 4_096
            let err = part.withUnsafeMutableBytes { p in
                var list = AudioBufferList(mNumberBuffers: 1, mBuffers: AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(p.count), mData: p.baseAddress))
                return ExtAudioFileRead(f, &n, &list)
            }
            XCTAssertEqual(err, noErr)
            if n == 0 { break }
            all += part[..<Int(n)]
        }
        XCTAssertEqual(Double(all.count), 16_000, accuracy: 40)
        XCTAssertEqual(Double(all.max() ?? 0), 8_000, accuracy: 300)
        let crossings = zip(all, all.dropFirst()).filter { $0 < 0 && $1 >= 0 }.count
        XCTAssertEqual(Double(crossings), 441, accuracy: 2)
    }

    func testWhatIsNoSoundIsNotOpened() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("words-\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("these are words, and no sound at all".utf8).write(to: url)
        var file: ExtAudioFileRef?
        XCTAssertNotEqual(ExtAudioFileOpenURL(url as CFURL, &file), noErr)
        XCTAssertNil(file)
    }

    func testAPictureOfAFilmIsMadeSmaller() throws {
        func buffer(_ w: Int, _ h: Int) throws -> CVPixelBuffer {
            var b: CVPixelBuffer?
            XCTAssertEqual(CVPixelBufferCreate(nil, w, h, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &b), kCVReturnSuccess)
            return try XCTUnwrap(b)
        }
        let from = try buffer(64, 32), to = try buffer(32, 16)
        CVPixelBufferLockBaseAddress(from, [])
        let p = CVPixelBufferGetBaseAddress(from)!.assumingMemoryBound(to: UInt8.self), row = CVPixelBufferGetBytesPerRow(from)
        for y in 0..<32 { for x in 0..<64 { let red = x < 32; (p[y * row + 4 * x], p[y * row + 4 * x + 1], p[y * row + 4 * x + 2], p[y * row + 4 * x + 3]) = (red ? 0 : 255, 0, red ? 255 : 0, 255) } }
        CVPixelBufferUnlockBaseAddress(from, [])
        var session: VTPixelTransferSession?
        XCTAssertEqual(VTPixelTransferSessionCreate(allocator: nil, pixelTransferSessionOut: &session), noErr)
        XCTAssertEqual(VTPixelTransferSessionTransferImage(try XCTUnwrap(session), from: from, to: to), noErr)
        var image: CGImage?
        XCTAssertEqual(VTCreateCGImageFromCVPixelBuffer(to, options: nil, imageOut: &image), noErr)
        XCTAssertEqual(image?.width, 32)
        XCTAssertEqual(image?.height, 16)
        CVPixelBufferLockBaseAddress(to, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(to, .readOnly) }
        let q = CVPixelBufferGetBaseAddress(to)!.assumingMemoryBound(to: UInt8.self), line = CVPixelBufferGetBytesPerRow(to)
        XCTAssertGreaterThan(q[8 * line + 4 * 4 + 2], 240)
        XCTAssertLessThan(q[8 * line + 4 * 4], 15)
        XCTAssertGreaterThan(q[8 * line + 4 * 28], 240)
    }

    func testLinesPastedIntoAFieldAreOne() {
        let c = UIViewController(), field = UITextField(frame: CGRect(x: 20, y: 200, width: 300, height: 40))
        c.view.addSubview(field)
        shows(c)
        XCTAssertTrue(field.becomeFirstResponder())
        UIPasteboard.general.string = "one\r\ntwo\nthree"
        field.paste(nil)
        XCTAssertEqual(field.text, "one two three")
    }

    func testThePasteboardSaysPlainTextBeforeAPage() {
        UIPasteboard.general.setItems([["public.html": "<b>bold</b>", "public.utf8-plain-text": "bold"]])
        XCTAssertEqual(UIPasteboard.general.strings, ["bold"])
        XCTAssertEqual(UIPasteboard.general.string, "bold")
    }

    func testALongWordIsBrokenInNoTime() {
        let label = UILabel()
        let p = NSMutableParagraphStyle()
        (p.hyphenationFactor, p.lineBreakMode) = (1, .byWordWrapping)
        label.numberOfLines = 0
        label.attributedText = NSAttributedString(string: String(repeating: "internationalization", count: 4_000), attributes: [.paragraphStyle: p, .font: UIFont.systemFont(ofSize: 15)])
        let t = Date()
        XCTAssertGreaterThan(label.sizeThatFits(CGSize(width: 300, height: CGFloat.greatestFiniteMagnitude)).height, 20_000)
        XCTAssertLessThan(Date().timeIntervalSince(t), 4)
    }
}
