import Foundation

// Tests of how a process ends are for a Mac: an app of an iPhone can't begin another process, and Apple's compiler refuses them for
// it, in a package's tests too. So nothing is here but what it has to know to say that.

@available(*, unavailable, message: "Exit tests are not available on this platform.")
public enum ExitStatus: Sendable, Equatable { case exitCode(Int32), signal(Int32) }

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
