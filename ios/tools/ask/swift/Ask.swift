import Foundation
import UIKit

/// What a question is asked with, and where its answer goes.
nonisolated enum Ask {
    private static let around = ProcessInfo.processInfo.environment
    /// Which of the cases this is. Nobody asks when the app only is the place where tests run.
    static let name = around["ASK_CASE"] ?? "tests"
    static let isAsked = around["ASK_CASE"] != nil
    static let folder: URL = {
        let all = URL(fileURLWithPath: around["ASK_OUT"] ?? NSTemporaryDirectory()).appendingPathComponent(askedQuestion)
        try? FileManager.default.createDirectory(at: all, withIntermediateDirectories: true)
        return all
    }()
    static func file(_ name: String) -> URL { folder.appendingPathComponent(name) }

    /// A line of the answer. It's in the file before this returns: what comes next may crash.
    static func say(_ line: String) { add(line + "\n", to: "\(name).txt") }
    private static let lock = NSLock()
    static func add(_ text: String, to name: String) {
        lock.lock()
        defer { lock.unlock() }
        let to = file(name)
        if !FileManager.default.fileExists(atPath: to.path) { _ = FileManager.default.createFile(atPath: to.path, contents: nil) }
        guard let f = try? FileHandle(forWritingTo: to) else { return }
        _ = try? f.seekToEnd()
        try? f.write(contentsOf: Data(text.utf8))
        try? f.close()
    }

    /// A window that no scene has: our build makes one as an app without scenes does.
    @MainActor static weak var own: UIWindow?
    @MainActor static var window: UIWindow! {
        let all = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
        return all.first { $0.isKeyWindow } ?? all.first ?? own
    }

    static func tell(_: Void) {}
    static func tell(_ s: String) { say(s) }
    static func tell(_ all: [String]) { for s in all { say(s) } }
    /// Asks a second after the window is there, and leaves a sign when it has its answer.
    @MainActor static func run(_ question: @escaping @MainActor () async throws -> Void) {
        guard isAsked else { return }
        Task { @MainActor in
            while window == nil || UIApplication.shared.applicationState != .active { try? await Task.sleep(nanoseconds: 50_000_000) }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            do { try await question() } catch { say("thrown: \(error)") }
            add("", to: "\(name).done")
        }
    }
}
