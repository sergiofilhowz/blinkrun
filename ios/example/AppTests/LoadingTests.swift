import AVFoundation
import Testing
import UIKit

// What an app puts in the place of the net, and the dates of files that it keeps.

/// Answers as tests do that hold an answer back: from another thread, which asks the run loop that the request began on.
private final class Held: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var let_go: [() -> Void] = []
    override class func canInit(with r: URLRequest) -> Bool { true }
    override class func canonicalRequest(for r: URLRequest) -> URLRequest { r }
    override func stopLoading() {}
    override func startLoading() {
        let loop = CFRunLoopGetCurrent()!, mode = (RunLoop.current.currentMode ?? .default).rawValue as CFString
        func answer(_ self: Held) {
            self.client?.urlProtocol(self, didReceive: HTTPURLResponse(url: self.request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!, cacheStoragePolicy: .notAllowed)
            self.client?.urlProtocol(self, didLoad: Data("late".utf8))
            self.client?.urlProtocolDidFinishLoading(self)
        }
        if request.url!.path == "/timer" { RunLoop.current.add(Timer(timeInterval: 0.05, repeats: false) { [self] _ in answer(self) }, forMode: .default); return }
        DispatchQueue.main.async { [self] in Held.let_go.append { CFRunLoopPerformBlock(loop, mode as CFTypeRef) { answer(self) }; CFRunLoopWakeUp(loop) } }
    }
}

@MainActor struct LoadingTests {
    @Test(.timeLimit(.minutes(1))) func anAnswerThatIsHeldBack() async throws {
        let c = URLSessionConfiguration.ephemeral
        c.protocolClasses = [Held.self]
        let s = URLSession(configuration: c), one = Task { try await s.data(from: URL(string: "https://held.test/a")!).0 }
        while Held.let_go.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
        DispatchQueue.global().async { [go = Held.let_go.removeFirst()] in go() }
        #expect(try await one.value == Data("late".utf8))
        #expect(try await s.data(from: URL(string: "https://held.test/timer")!).0 == Data("late".utf8))
    }
    @Test func aFileHasTheDatesThatItIsGiven() throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("dated"), then = Date(timeIntervalSince1970: 1_000_000_000)
        try Data([1]).write(to: u)
        defer { try? FileManager.default.removeItem(at: u) }
        try FileManager.default.setAttributes([.creationDate: then, .modificationDate: then.addingTimeInterval(60)], ofItemAtPath: u.path)
        let all = try FileManager.default.attributesOfItem(atPath: u.path)
        #expect(all[.creationDate] as? Date == then); #expect(all[.modificationDate] as? Date == then.addingTimeInterval(60))
        #expect(try u.resourceValues(forKeys: [.creationDateKey]).creationDate == then)
        // What never ends is a date too.
        try FileManager.default.setAttributes([.modificationDate: Date.distantFuture], ofItemAtPath: u.path)
        #expect(try u.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate! > Date())
    }
    @Test func aFilmByItsPlace() {
        let u = URL(fileURLWithPath: "/a/film.mov"), a = AVAsset(url: u)
        #expect((a as? AVURLAsset)?.url == u); #expect(AVAssetImageGenerator(asset: a).asset === a)
    }
}
