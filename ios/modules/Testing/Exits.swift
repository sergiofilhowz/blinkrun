import Foundation

// Tests of how a process ends are for a Mac: an app of an iPhone can't begin another process, and Apple's compiler refuses them for
// it, in a package's tests too. So nothing is here but what it has to know to say that.

public enum ExitStatus: Sendable, Equatable, CustomStringConvertible {
    case exitCode(Int32), signal(Int32)
    private static let signals: [Int32: String] = [1: "HUP", 2: "INT", 3: "QUIT", 4: "ILL", 5: "TRAP", 6: "ABRT", 8: "FPE", 9: "KILL", 10: "BUS", 11: "SEGV", 12: "SYS", 13: "PIPE", 14: "ALRM", 15: "TERM"]
    public var description: String {
        switch self {
        case .exitCode(let n): ".exitCode(\(n == 0 ? "EXIT_SUCCESS" : n == 1 ? "EXIT_FAILURE" : "\(n)"))"
        case .signal(let n): ".signal(\(Self.signals[n].map { "SIG" + $0 } ?? "\(n)"))"
        }
    }
}

@available(*, unavailable, message: "Exit tests are not available on this platform.")
public struct ExitTest: Sendable {
    public struct Condition: Sendable {
        public static var success: Self { fatalError() }
        public static var failure: Self { fatalError() }
        public init(_ status: ExitStatus) {}
        public static func exitCode(_ n: Int32) -> Self { fatalError() }
        public static func signal(_ n: Int32) -> Self { fatalError() }
    }
    public struct Result: Sendable { public var exitStatus: ExitStatus, standardOutputContent: [UInt8], standardErrorContent: [UInt8] }
}

@available(*, unavailable, message: "Exit tests are not available on this platform.")
@discardableResult nonisolated(nonsending) public func _macro_expect(processExitsWith wanted: ExitTest.Condition, observing: [any PartialKeyPath<ExitTest.Result> & Sendable] = [], _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation = #_sourceLocation, performing body: () async throws -> Void) async -> ExitTest.Result? { fatalError() }

@available(*, unavailable, message: "Exit tests are not available on this platform.")
@discardableResult nonisolated(nonsending) public func _macro_require(processExitsWith wanted: ExitTest.Condition, observing: [any PartialKeyPath<ExitTest.Result> & Sendable] = [], _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation = #_sourceLocation, performing body: () async throws -> Void) async throws -> ExitTest.Result { fatalError() }
