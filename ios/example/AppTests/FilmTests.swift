import AVFoundation
import XCTest

/// Sounds and films are known by their headers, and a player goes along them by the clock.
@MainActor final class FilmTests: XCTestCase {
    private var folder: URL!
    override func setUp() async throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
    override func tearDown() async throws { try? FileManager.default.removeItem(at: folder) }

    private func small(_ n: Int, _ bytes: Int) -> [UInt8] { (0..<bytes).map { UInt8(n >> (8 * $0) & 255) } }
    private func large(_ n: Int, _ bytes: Int) -> [UInt8] { small(n, bytes).reversed() }
    private func sound(_ seconds: Double) -> Data {
        let n = Int(8000 * seconds) * 2
        let parts: [[UInt8]] = [Array("RIFF".utf8), small(36 + n, 4), Array("WAVEfmt ".utf8), small(16, 4), small(1, 2), small(1, 2), small(8000, 4), small(16_000, 4), small(2, 2), small(16, 2), Array("data".utf8), small(n, 4), [UInt8](repeating: 0, count: n)]
        return Data(parts.flatMap { $0 })
    }
    private func box(_ name: String, _ parts: [UInt8]...) -> [UInt8] { let b = parts.flatMap { $0 }; return large(b.count + 8, 4) + Array(name.utf8) + b }
    /// 4 seconds of 320 × 180, on its side, and nothing but what says so.
    private func film(_ code: String) -> Data {
        let turned = [0, 65536, 0, -65536, 0, 0, 180 * 65536, 0, 1 << 30].flatMap { large($0, 4) }
        let entry = box(code, large(0, 24), large(320, 2), large(180, 2), large(0, 50))
        let table = box("stbl", box("stsd", large(0, 4), large(1, 4), entry), box("stts", large(0, 4), large(1, 4), large(96, 4), large(1, 4)), box("stsz", large(0, 4), large(1000, 4), large(96, 4)))
        let media = box("mdia", box("mdhd", large(0, 12), large(24, 4), large(96, 4), large(0, 4)), box("hdlr", large(0, 8), Array("vide".utf8), large(0, 13)), box("minf", table))
        let track = box("trak", box("tkhd", large(0, 12), large(1, 4), large(0, 24), turned, large(320 << 16, 4), large(180 << 16, 4)), media)
        return Data(box("ftyp", Array("isom".utf8), large(0, 4)) + box("mdat", large(0, 300)) + box("moov", box("mvhd", large(0, 12), large(1000, 4), large(4000, 4), large(0, 80)), track))
    }
    private func file(_ name: String, _ d: Data) throws -> URL { let u = folder.appendingPathComponent(name); try d.write(to: u); return u }
    private func until(_ seconds: Double = 5, _ done: () -> Bool) async { let end = Date().addingTimeInterval(seconds); while !done(), Date() < end { try? await Task.sleep(for: .milliseconds(5)) } }

    func testAFileSaysWhatIsInIt() async throws {
        let sound = AVURLAsset(url: try file("a.wav", sound(1.5)))
        let (long, plays) = try await sound.load(.duration, .isPlayable)
        XCTAssertEqual(long.seconds, 1.5)
        XCTAssertTrue(plays)
        let looks = try await sound.loadTracks(withMediaType: .audio)[0].load(.formatDescriptions)[0]
        let about = try XCTUnwrap(CMAudioFormatDescriptionGetStreamBasicDescription(looks)).pointee
        XCTAssertEqual([about.mSampleRate, Double(about.mChannelsPerFrame), Double(about.mBitsPerChannel)], [8000, 1, 16])

        let film = AVURLAsset(url: try file("b.mp4", film("avc1")))
        let track = try await film.load(.tracks)[0], size = try await track.load(.naturalSize), turn = try await track.load(.preferredTransform), rate = try await track.load(.nominalFrameRate)
        XCTAssertEqual(track.mediaType, .video)
        XCTAssertEqual(size, CGSize(width: 320, height: 180))
        XCTAssertEqual(size.applying(turn), CGSize(width: -180, height: 320))
        XCTAssertEqual(rate, 24)
        let other = try await AVURLAsset(url: file("c.mp4", self.film("xxxx"))).load(.isPlayable), none = try await AVURLAsset(url: file("d.wav", Data("words".utf8))).load(.isPlayable)
        XCTAssertFalse(other)
        XCTAssertFalse(none)
        do { _ = try await AVURLAsset(url: folder.appendingPathComponent("none")).load(.duration); XCTFail("there is no file") } catch { XCTAssertEqual((error as NSError).code, NSURLErrorFileDoesNotExist) }
    }

    func testAPlayerGoesAlongByTheClock() async throws {
        let item = AVPlayerItem(url: try file("a.wav", sound(0.3))), p = AVPlayer(playerItem: item)
        var ends = 0
        let o = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: nil) { _ in ends += 1 }
        defer { NotificationCenter.default.removeObserver(o) }
        XCTAssertEqual(item.status, .unknown)
        p.play()
        XCTAssertEqual(p.timeControlStatus, .waitingToPlayAtSpecifiedRate)
        await until { item.status != .unknown }
        XCTAssertEqual(p.timeControlStatus, .playing)
        XCTAssertEqual(item.duration.seconds, 0.3)
        await until { ends == 1 }
        XCTAssertEqual(p.timeControlStatus, .paused)
        XCTAssertEqual(p.currentTime().seconds, 0.3, accuracy: 1e-6)
        _ = await p.seek(to: CMTime(value: 1, timescale: 10), toleranceBefore: .zero, toleranceAfter: .zero)
        XCTAssertEqual(p.currentTime().seconds, 0.1, accuracy: 1e-6)
        XCTAssertEqual(p.rate, 0)
    }

    func testWhatCannotBeReadFails() async throws {
        let item = AVPlayerItem(url: try file("a.wav", Data("no sound in here".utf8))), p = AVPlayer(playerItem: item)
        await until { item.status != .unknown }
        XCTAssertEqual(item.status, .failed)
        XCTAssertEqual((item.error as? AVError)?.code, .fileFormatNotRecognized)
        withExtendedLifetime(p) {}
    }

    /// What apps wait for before they play: the state of an item, watched as a key.
    func testWhoWatchesAnItemHearsWhenItIsReady() async throws {
        for (bytes, end) in [(sound(0.3), AVPlayerItem.Status.readyToPlay), (Data("no sound in here".utf8), .failed)] {
            let item = AVPlayerItem(url: try file("a.wav", bytes)), seen = Seen()
            let watch = item.observe(\.status, options: [.initial, .new]) { item, _ in seen.all.append(item.status) }, over = item.observe(\.status) { _, _ in seen.late += 1 }
            over.invalidate()
            XCTAssertEqual(seen.all, [.unknown], "the first is told at once")
            let p = AVPlayer(playerItem: item)
            await until { seen.all.count > 1 }
            XCTAssertEqual(seen.all, [.unknown, end])
            XCTAssertEqual(seen.late, 0, "who has stopped hears nothing")
            withExtendedLifetime((p, watch)) {}
        }
    }
    private final class Seen: @unchecked Sendable { var all: [AVPlayerItem.Status] = [], late = 0 }

    /// An address of the app's own: its delegate gives the bytes.
    private final class Gives: NSObject, AVAssetResourceLoaderDelegate, @unchecked Sendable {
        let all: Data
        init(_ d: Data) { all = d }
        func resourceLoader(_ l: AVAssetResourceLoader, shouldWaitForLoadingOfRequestedResource r: AVAssetResourceLoadingRequest) -> Bool {
            if let i = r.contentInformationRequest { (i.contentLength, i.isByteRangeAccessSupported) = (Int64(all.count), true) }
            if let d = r.dataRequest { let at = Int(d.requestedOffset); d.respond(with: all.subdata(in: at..<min(all.count, at + d.requestedLength))) }
            r.finishLoading()
            return true
        }
    }
    func testAnAppGivesTheBytes() async throws {
        let a = AVURLAsset(url: URL(string: "own://film")!), g = Gives(film("hvc1")), queue = DispatchQueue(label: "gives")
        a.resourceLoader.setDelegate(g, queue: queue)
        let item = AVPlayerItem(asset: a), p = AVPlayer(playerItem: item)
        await until { item.status != .unknown }
        XCTAssertEqual(item.status, .readyToPlay)
        XCTAssertEqual(item.presentationSize, CGSize(width: 180, height: 320))
        withExtendedLifetime((p, g)) {}
    }

    /// Who asks for several pictures is told of each, also where there is none.
    func testASoundHasNoPictures() async throws {
        let g = AVAssetImageGenerator(asset: AVURLAsset(url: try file("a.wav", sound(1)))), all = [0, 0.5].map { CMTime(seconds: $0, preferredTimescale: 600) }
        let told = expectation(description: "both"); told.expectedFulfillmentCount = 2
        g.generateCGImagesAsynchronously(forTimes: all.map { NSValue(time: $0) }) { _, image, _, result, error in
            XCTAssertNil(image); XCTAssertEqual(result, .failed); XCTAssertNotNil(error)
            told.fulfill()
        }
        await fulfillment(of: [told], timeout: 5)
        XCTAssertEqual(NSValue(time: all[1]).timeValue, all[1])
    }
}
