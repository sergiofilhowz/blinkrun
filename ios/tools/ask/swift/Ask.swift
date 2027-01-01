import Foundation
import UIKit

/// What a question is asked with, and where its answer goes.
nonisolated enum Ask {
    private static let around = ProcessInfo.processInfo.environment
    /// The cases of this launch, one after the other. Nobody asks when the app only is the place where tests run.
    static let names = (around["ASK_CASES"] ?? "").split(separator: ",").map(String.init)
    nonisolated(unsafe) private(set) static var turn = 0
    static var name: String { names.isEmpty ? "tests" : names[turn] }
    static var isAsked: Bool { !names.isEmpty }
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

    /// Goes through the cases. The first is on the screen as the app opens; the next ones come when nothing is left of the one before. Whoever
    /// drives the app from outside says when it's open, and when a case has been looked at.
    @MainActor static func run(waits: Bool, pause: Double, next: @escaping @MainActor (Bool) -> Void, _ question: (@MainActor () async throws -> Void)?) {
        guard isAsked else { return }
        Task { @MainActor in
            for k in names.indices {
                if k > 0 {
                    window?.endEditing(true)
                    let root = window?.rootViewController
                    if root?.presentedViewController != nil {
                        root?.dismiss(animated: false)
                        await until(1) { root?.presentedViewController == nil }
                    }
                    next(false)
                    try? await Task.sleep(nanoseconds: 50_000_000)
                    turn = k
                    next(true)
                }
                if names.count > 1 { print("== \(name)") }
                await until(20) { window != nil && UIApplication.shared.applicationState == .active }
                if k == 0 { await until(60) { FileManager.default.fileExists(atPath: file("asked.go").path) } }
                add("\(UIScreen.main.traitCollection.userInterfaceStyle.rawValue)", to: "\(name).shown")  // 1 light, 2 dark: whether the phone is as asked
                if let question {
                    try? await Task.sleep(nanoseconds: UInt64(pause * 1_000_000_000))
                    do { try await question() } catch { say("thrown: \(error)") }
                }
                add("", to: "\(name).done")
                if waits { await until(600) { FileManager.default.fileExists(atPath: file("\(name).over").path) } }
            }
        }
    }
    @MainActor private static func until(_ seconds: Double, _ isSo: @MainActor () -> Bool) async {
        let end = Date(timeIntervalSinceNow: seconds)
        while !isSo(), Date() < end { try? await Task.sleep(nanoseconds: 30_000_000) }
    }
}
