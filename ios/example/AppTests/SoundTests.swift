import AVFAudio
import XCTest

/// Sound that nobody hears: what an engine makes by hand, files by the sample, and who is told when something is over
final class SoundTests: XCTestCase {
    private let mono = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!, stereo = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
    private func note(_ frames: Int, _ f: AVAudioFormat) -> AVAudioPCMBuffer {
        let b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: AVAudioFrameCount(frames))!
        b.frameLength = AVAudioFrameCount(frames)
        for c in 0..<Int(f.channelCount) { for i in 0..<frames { b.floatChannelData![c][i] = 0.5 * sinf(Float(i) * 2 * .pi / 100) } }
        return b
    }

    func testAFileKeepsItsSamples() throws {
        for (name, bits, float) in [("a.wav", 16, false), ("b.caf", 32, true), ("c.wav", 24, false)] {
            let u = FileManager.default.temporaryDirectory.appendingPathComponent(name)
            do {
                let f = try AVAudioFile(forWriting: u, settings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 2, AVLinearPCMBitDepthKey: bits, AVLinearPCMIsFloatKey: float])
                try f.write(from: note(1000, f.processingFormat))
                XCTAssertEqual(f.length, 1000)
            }
            let f = try AVAudioFile(forReading: u), b = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: 600)!
            XCTAssertEqual(f.length, 1000)
            XCTAssertEqual(f.fileFormat.channelCount, 2)
            try f.read(into: b)
            XCTAssertEqual(f.framePosition, 600)
            XCTAssertEqual(b.floatChannelData![1][25], 0.5, accuracy: 0.001)
            XCTAssertEqual(b.floatChannelData![0][75], -0.5, accuracy: 0.001)
            try f.read(into: b)
            XCTAssertEqual(b.frameLength, 400)
        }
    }

    func testAnEngineMakesSoundByHand() throws {
        let e = AVAudioEngine(), p = AVAudioPlayerNode()
        e.attach(p)
        try e.enableManualRenderingMode(.offline, format: stereo, maximumFrameCount: 1000)
        e.connect(p, to: e.mainMixerNode, format: stereo)
        try e.start()
        p.play()
        let over = expectation(description: "over")
        p.scheduleBuffer(note(1500, stereo)) { over.fulfill() }
        let b = AVAudioPCMBuffer(pcmFormat: e.manualRenderingFormat, frameCapacity: 1000)!
        XCTAssertEqual(try e.renderOffline(1000, to: b), .success)
        XCTAssertEqual(b.floatChannelData![0][525], 0.5, accuracy: 0.01)
        XCTAssertEqual(try e.renderOffline(1000, to: b), .success)
        XCTAssertEqual(b.floatChannelData![1][475], -0.5, accuracy: 0.01)
        XCTAssertEqual(b.floatChannelData![1][900], 0, accuracy: 0.001)
        XCTAssertEqual(e.manualRenderingSampleTime, 2000)
        wait(for: [over], timeout: 2)
        e.stop()
        XCTAssertFalse(p.isPlaying)
    }

    func testAPieceIsWaitedFor() async throws {
        let e = AVAudioEngine(), p = AVAudioPlayerNode()
        e.attach(p)
        e.connect(p, to: e.mainMixerNode, format: mono)
        try e.start()
        p.play()
        let began = Date()
        await p.scheduleBuffer(note(4410, mono))
        let how = await p.scheduleBuffer(note(4410, mono), completionCallbackType: .dataPlayedBack)
        XCTAssertEqual(how, .dataPlayedBack)
        XCTAssertGreaterThan(Date().timeIntervalSince(began), 0.15)
        e.stop()
    }
    func testAPlayerGoesAlongItsPiecesAndIsTapped() throws {
        let e = AVAudioEngine(), p = AVAudioPlayerNode(), said = Said()
        e.attach(p)
        e.connect(p, to: e.mainMixerNode, format: mono)
        let tapped = expectation(description: "tapped")
        tapped.assertForOverFulfill = false
        e.mainMixerNode.installTap(onBus: 0, bufferSize: 4096, format: nil) { b, t in if b.frameLength > 0, t.isSampleTimeValid { tapped.fulfill() } }
        try e.start()
        let both = expectation(description: "both"), last = expectation(description: "the last is stopped")
        p.scheduleBuffer(note(4410, mono)) { said.add("one") }
        p.scheduleBuffer(note(4410, mono)) { said.add("two"); both.fulfill() }
        p.scheduleBuffer(note(441_000, mono)) { said.add("three"); last.fulfill() }
        p.play()
        wait(for: [both, tapped], timeout: 5)
        XCTAssertTrue(p.isPlaying)
        XCTAssertEqual(said.all, ["one", "two"])
        p.stop()
        wait(for: [last], timeout: 2)
        XCTAssertEqual(said.all, ["one", "two", "three"])
        e.mainMixerNode.removeTap(onBus: 0)
        e.stop()
        XCTAssertFalse(e.isRunning)
    }

    func testSamplesBecomeWholeNumbers() throws {
        let to = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 44100, channels: 1, interleaved: true)!, b = AVAudioPCMBuffer(pcmFormat: to, frameCapacity: 100)!
        try AVAudioConverter(from: mono, to: to)!.convert(to: b, from: note(100, mono))
        XCTAssertEqual(b.frameLength, 100)
        XCTAssertEqual(Int(b.int16ChannelData![0][25]), 16384, accuracy: 1)
        XCTAssertEqual(Int(b.int16ChannelData![0][75]), -16384, accuracy: 1)
    }

    @MainActor func testAVoiceSaysWordByWord() {
        let s = AVSpeechSynthesizer(), e = Ear(), u = AVSpeechUtterance(string: "One two three")
        u.rate = 0.6
        s.delegate = e
        e.over = expectation(description: "over")
        s.speak(u)
        XCTAssertTrue(s.isSpeaking)
        wait(for: [e.over!], timeout: 20)
        XCTAssertEqual(e.all, ["starts", "One", "two", "three", "ends"])
        XCTAssertFalse(s.isSpeaking)
    }
}
private final class Said: @unchecked Sendable {
    private let lock = NSLock()
    private var kept: [String] = []
    var all: [String] { lock.withLock { kept } }
    func add(_ s: String) { lock.withLock { kept.append(s) } }
}
private final class Ear: NSObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {
    var all: [String] = [], over: XCTestExpectation?
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didStart u: AVSpeechUtterance) { all.append("starts") }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, willSpeakRangeOfSpeechString r: NSRange, utterance u: AVSpeechUtterance) { all.append((u.speechString as NSString).substring(with: r)) }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { all.append("ends"); over?.fulfill() }
}
