import Foundation
import Native

// Tests of how a process ends. Apple has them on a Mac only, as an app of an iPhone can't begin a process; here the body runs in a
// copy of the process that the tests are in, from where the test is on.

public enum ExitStatus: Sendable, Equatable, CustomStringConvertible {
    case exitCode(Int32), signal(Int32)
    private static let names: [Int32: String] = [
        1: "SIGHUP", 2: "SIGINT", 3: "SIGQUIT", 4: "SIGILL", 5: "SIGTRAP", 6: "SIGABRT", 8: "SIGFPE", 9: "SIGKILL", 10: "SIGBUS", 11: "SIGSEGV",
        13: "SIGPIPE", 14: "SIGALRM", 15: "SIGTERM", 30: "SIGUSR1", 31: "SIGUSR2",
    ]
    public var description: String {
        switch self {
        case .exitCode(0): ".exitCode(EXIT_SUCCESS)"
        case .exitCode(1): ".exitCode(EXIT_FAILURE)"
        case .exitCode(let n): ".exitCode(\(n))"
        case .signal(let n): ".signal(\(Self.names[n] ?? "\(n)"))"
        }
    }
    /// As `waitpid` has it. A program of ours that stops says why and ends with 132: with Apple's the signal is what says it.
    init(_ status: Int, _ said: [UInt8]) {
        let signal = Int32(status & 127), code = Int32(status >> 8 & 255)
        if signal == 0 && code == 132 {
            let why = String(decoding: said, as: UTF8.self)
            self = .signal(why.contains("Fatal error: abort() called") ? 6 : why.contains("Fatal error: the program has read or written at") ? 11 : 5)
            return
        }
        self = signal == 0 ? .exitCode(code) : .signal([7: 10, 10: 30, 12: 31, 17: 20, 18: 19, 19: 17, 20: 18][signal] ?? signal)
    }
}
public struct ExitTest: Sendable {
    public struct Condition: Sendable, CustomStringConvertible {
        enum Kind { case success, failure, status(ExitStatus) }
        let kind: Kind
        public static var success: Self { Self(kind: .success) }
        public static var failure: Self { Self(kind: .failure) }
        public init(_ status: ExitStatus) { kind = .status(status) }
        init(kind: Kind) { self.kind = kind }
        public static func exitCode(_ n: Int32) -> Self { Self(.exitCode(n)) }
        public static func signal(_ n: Int32) -> Self { Self(.signal(n)) }
        public var description: String {
            switch kind {
            case .success: ".success"
            case .failure: ".failure"
            case .status(let s): s.description
            }
        }
        func holds(_ s: ExitStatus) -> Bool {
            switch kind {
            case .success: s == .exitCode(0)
            case .failure: s != .exitCode(0)
            case .status(let wanted): s == wanted
            }
        }
    }
    public struct Result: Sendable {
        public var exitStatus: ExitStatus, standardOutputContent: [UInt8] = [], standardErrorContent: [UInt8] = []
    }
    /// Where a copy tells what goes wrong in it
    nonisolated(unsafe) static var tells: Int32?
    static func tell(_ one: Issue) {
        let words = [one.sourceLocation.map { "\($0.fileID)\n\($0.filePath)\n\($0.line)\n\($0.column)" } ?? "\n\n0\n0", "\(one.kind)"] + one.comments.map(\.rawValue)
        let all = Array((words.joined(separator: "\u{1}") + "\0").utf8)
        _ = all.withUnsafeBytes { _native_write(tells!, $0.baseAddress!, $0.count) }
    }
    static func heard(_ all: [UInt8]) {
        for one in all.split(separator: 0) {
            let words = String(decoding: one, as: UTF8.self).split(separator: "\u{1}", omittingEmptySubsequences: false).map(String.init)
            let place = words[0].split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            let at = place[1].isEmpty ? nil : SourceLocation(fileID: place[0], filePath: place[1], line: Int(place[2])!, column: Int(place[3])!)
            // Only what was told of it is there, and what it was isn't.
            Issue(kind: .unconditional, comments: (words[1] == "Issue recorded" ? [] : [Comment(rawValue: words[1])]) + words.dropFirst(2).map { Comment(rawValue: $0) }, sourceLocation: at).record()
        }
    }
    static func run(_ observing: [any PartialKeyPath<Result> & Sendable], _ body: () async throws -> Void) async -> Result {
        let over = await _native_apart { file in
            tells = file
            do { try await body() } catch { fatalError("Error raised at top level: \(error)") }
            exit(0)
        }
        guard let over else { fatalError("no process could be begun") }
        let status = ExitStatus(over.status, over.said[1])
        if status == .exitCode(86) {
            // What isn't there yet isn't how the test ended.
            _ = over.said[1].withUnsafeBytes { _native_write(2, $0.baseAddress!, $0.count) }
            _exit(86)
        }
        heard(over.said[2])
        var out = Result(exitStatus: status)
        if observing.contains(where: { $0 == \Result.standardOutputContent }) { out.standardOutputContent = over.said[0] }
        if observing.contains(where: { $0 == \Result.standardErrorContent }) { out.standardErrorContent = over.said[1] }
        return out
    }
    static func wrong(_ wanted: Condition, _ r: Result) -> String { "expected exit status \"\(wanted)\", but \"\(r.exitStatus)\" was reported instead" }
}
@discardableResult nonisolated(nonsending) public func _macro_expect(processExitsWith wanted: ExitTest.Condition, observing: [any PartialKeyPath<ExitTest.Result> & Sendable] = [], _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> Void) async -> ExitTest.Result? {
    let r = await ExitTest.run(observing, f)
    if wanted.holds(r.exitStatus) { return r }
    failed("\(wanted)", nil, mismatch: ExitTest.wrong(wanted, r), notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column))
    return nil
}
@discardableResult nonisolated(nonsending) public func _macro_require(processExitsWith wanted: ExitTest.Condition, observing: [any PartialKeyPath<ExitTest.Result> & Sendable] = [], _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> Void) async throws -> ExitTest.Result {
    let r = await ExitTest.run(observing, f)
    if wanted.holds(r.exitStatus) { return r }
    throw failed("\(wanted)", nil, mismatch: ExitTest.wrong(wanted, r), notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true)
}
