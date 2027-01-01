import AVFoundation
import XCTest

/// Files of sound: written by a recorder that hears nothing, read again, and gone along by a player.
@MainActor final class TapeTests: XCTestCase {
    private var made: [URL] = []
    private func place(_ end: String) -> URL { let u = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + end); made.append(u); return u }
    override func tearDown() async throws { made.forEach { try? FileManager.default.removeItem(at: $0) } }
    /// A tone, as every app could make one
    private func wave(seconds: Double, rate: Int = 8000) -> Data {
        func little(_ v: Int, _ n: Int) -> [UInt8] { (0..<n).map { UInt8(truncatingIfNeeded: v >> (8 * $0)) } }
        let n = Int(seconds * Double(rate)), sound = (0..<n).flatMap { little(Int(sin(Double($0) / 5) * 1000), 2) }
        var d = Data("RIFF".utf8)
        d += little(36 + sound.count, 4)
        d += Data("WAVEfmt ".utf8)
        for (v, size) in [(16, 4), (1, 2), (1, 2), (rate, 4), (rate * 2, 4), (2, 2), (16, 2)] { d += little(v, size) }
        d += Data("data".utf8)
        d += little(sound.count, 4)
        return d + sound
    }
    final class Ear: NSObject, AVAudioPlayerDelegate { var ended = 0; func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) { ended += flag ? 1 : 0 } }

    func testAPlayerGoesAlongItsFile() async throws {
        let p = try AVAudioPlayer(data: wave(seconds: 0.3)), ear = Ear()
        p.delegate = ear
        XCTAssertEqual(p.duration, 0.3, accuracy: 0.001)
        XCTAssertEqual(p.numberOfChannels, 1)
        XCTAssertFalse(p.isPlaying)
        XCTAssertTrue(p.play())
        XCTAssertTrue(p.isPlaying)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertGreaterThan(p.currentTime, 0.05)
        p.pause()
        let at = p.currentTime
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(p.currentTime, at, accuracy: 0.001)
        XCTAssertEqual(ear.ended, 0)
        p.play()
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(ear.ended, 1)
        XCTAssertFalse(p.isPlaying)
        XCTAssertEqual(p.currentTime, 0)
    }
    func testWhatIsNoSoundIsRefused() {
        XCTAssertThrowsError(try AVAudioPlayer(contentsOf: place("m4a"))) { XCTAssertEqual(($0 as NSError).code, 2003334207) }
        XCTAssertThrowsError(try AVAudioPlayer(data: Data("words".utf8))) { XCTAssertEqual(($0 as NSError).code, 1954115647) }
        XCTAssertThrowsError(try AVAudioPlayer(data: Data())) { XCTAssertEqual(($0 as NSError).code, -39) }
        XCTAssertThrowsError(try AVAudioRecorder(url: place("m4a"), settings: [AVFormatIDKey: 1])) { XCTAssertEqual(($0 as NSError).code, 1718449215) }
    }
    func testWhatARecorderSaysOfItsFile() throws {
        let u = place("caf"), r = try AVAudioRecorder(url: u, settings: [:])
        XCTAssertTrue(r.prepareToRecord())
        XCTAssertEqual(try Data(contentsOf: u).count, 4096)
        XCTAssertEqual(r.settings[AVSampleRateKey] as? Int, 48000); XCTAssertEqual(r.settings[AVNumberOfChannelsKey] as? Int, 1); XCTAssertEqual(r.settings[AVLinearPCMBitDepthKey] as? Int, 16)
        r.stop()
        XCTAssertEqual(try AVAudioPlayer(contentsOf: u).duration, 0)
        // Where there is no folder there is nothing to begin with.
        let no = try AVAudioRecorder(url: FileManager.default.temporaryDirectory.appendingPathComponent("nowhere/a.m4a"), settings: [:])
        XCTAssertFalse(no.prepareToRecord()); XCTAssertTrue(no.settings.isEmpty); XCTAssertFalse(no.deleteRecording())
    }
    func testWhatIsRecordedIsAsLongAsItRan() async throws {
        for (end, kind) in [("wav", kAudioFormatLinearPCM), ("m4a", kAudioFormatMPEG4AAC)] {
            let u = place(end), r = try AVAudioRecorder(url: u, settings: [AVFormatIDKey: Int(kind), AVSampleRateKey: 22050, AVNumberOfChannelsKey: 1])
            XCTAssertTrue(r.prepareToRecord())
            XCTAssertFalse(r.isRecording)
            guard AVAudioApplication.shared.recordPermission == .granted else { continue }
            XCTAssertTrue(r.record())
            XCTAssertTrue(r.isRecording)
            try await Task.sleep(for: .milliseconds(400))
            r.stop()
            XCTAssertFalse(r.isRecording)
            let p = try AVAudioPlayer(contentsOf: u), length = try await AVURLAsset(url: u).load(.duration).seconds
            XCTAssertEqual(p.duration, 0.4, accuracy: 0.25)
            XCTAssertEqual(length, p.duration, accuracy: 0.1)
            XCTAssertTrue(r.deleteRecording())
            XCTAssertFalse(FileManager.default.fileExists(atPath: u.path))
        }
    }
}
