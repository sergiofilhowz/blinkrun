import Foundation
import XCTest

/// A test, a suite or a module of a plan, with what is in it
final class Step: @unchecked Sendable {
    enum Way { case run([Test.Case]), skip(Skipped), wrong(Issue) }
    /// As the program that runs the tests names it
    let id: String
    var test: Test?, written: _WrittenTest?, inside: [Step] = [], way = Way.run([])
    weak var outer: Step?
    let looks = _Looks()
    /// What has happened in it, and in what is in it
    var errors = 0, warnings = 0, knowns = 0, ran = 0, files = 0, cancelled: Skipped?, began = 0.0, told = false, warned: [String] = []
    init(_ i: String, _ t: Test?, _ o: Step?) { (id, test, outer) = (i, t, o) }
    var place: SourceLocation? { test.map(\.sourceLocation) ?? inside.compactMap(\.place).min() }
    var count: String {
        let all = errors + warnings + knowns
        return switch (errors > 0, warnings > 0, knowns > 0) {
        case (true, true, true): " with \(counting(all, "issue")) (including \(counting(warnings, "warning")) and \(counting(knowns, "known issue")))"
        case (true, false, true): " with \(counting(all, "issue")) (including \(counting(knowns, "known issue")))"
        case (false, true, true): " with \(counting(warnings, "warning")) and \(counting(knowns, "known issue"))"
        case (false, false, true): " with \(counting(knowns, "known issue"))"
        case (true, true, false): " with \(counting(all, "issue")) (including \(counting(warnings, "warning")))"
        case (true, false, false): " with \(counting(all, "issue"))"
        case (false, true, false): " with \(counting(warnings, "warning"))"
        case (false, false, false): ""
        }
    }
}
private func now() -> Double { ProcessInfo.processInfo.systemUptime }

/// Runs tests as Apple's does, but for two things: one at a time, in the order in which they are written, where Apple's runs at once
/// whatever isn't `.serialized`, and a part of them for itself, as there are several processes that do.
enum Running {
    nonisolated(unsafe) static var wanted: [(id: String, suites: [_TestSuite], test: _WrittenTest)] = [], on: Step?
    /// Whether what is wrong with XCTest's functions in one of these tests is only told, as it is unless it is asked for
    private static let mode = ProcessInfo.processInfo.environment["SWIFT_TESTING_XCTEST_INTEROP_MODE"] ?? "complete"

    @MainActor static func all() {
        guard !wanted.isEmpty else { return }
        _hearsBeside = heardBeside
        _Looks.beside = { Around.now.looks }
        _isInTesting = { Test.current != nil }
        defer { (_hearsBeside, _Looks.beside) = (nil, nil) }
        var over = false
        Task.detached {
            let top = plan()
            await prepare(top, [])
            try? await run(top)
            left(top)
            over = true
        }
        while !over { _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1)) }
    }

    // MARK: The plan

    private static func plan() -> Step {
        let top = Step("", nil, nil)
        for one in wanted {
            var at = top
            for s in one.suites {
                let id = s.path.joined(separator: ".")
                if let there = at.inside.first(where: { $0.id == id && $0.written == nil }) { at = there; continue }
                let plain = s.path.last!.hasPrefix("`") ? s.path.last!.replacingOccurrences(of: "`", with: "") : nil
                let next = Step(id, Test(name: s.path.last!, displayName: s.name ?? plain, traits: s.traits, sourceLocation: s.at ?? one.test.at, isSuite: true, path: s.path, names: []), at)
                at.inside.append(next)
                at = next
            }
            let t = one.test, step = Step(one.id, Test(name: t.name, displayName: t.said, traits: t.traits, sourceLocation: t.at, isSuite: false, path: one.suites.last?.path ?? [], names: t.names), at)
            step.written = t
            at.inside.append(step)
        }
        func sort(_ s: Step) { s.inside.forEach(sort); s.inside.sort { $0.place! < $1.place! } }
        sort(top)
        return top
    }
    /// What the suites around a test have for each of their tests, and whether it runs at all, which is known before any does
    private static func prepare(_ s: Step, _ outer: [any SuiteTrait]) async {
        var outer = outer
        if var t = s.test {
            if t.isSuite { let own = t.traits.compactMap { $0 as? any SuiteTrait }.filter(\.isRecursive); t.traits = outer + t.traits; outer += own } else { t.traits = outer + t.traits }
            s.test = t
            await Around.with({ $0.test = t }) { s.way = await way(t, s) }
        }
        for one in s.inside { await prepare(one, outer) }
        // What a suite doesn't do, none of its tests does.
        if s.test != nil { switch s.way { case .run: break; default: for one in s.inside { spread(s.way, one) } } }
    }
    private static func spread(_ w: Step.Way, _ s: Step) { s.way = w; for one in s.inside { spread(w, one) } }
    private static func way(_ t: Test, _ s: Step) async -> Step.Way {
        var first: (any Error)?
        for one in t.traits { do { try await one.prepare(for: t) } catch { if let why = Skipped(error) { return .skip(why) }; first = first ?? error } }
        if let first { return .wrong(Issue(kind: .errorCaught(first), comments: [])) }
        guard let w = s.written else { return .run([]) }
        do {
            let cases = try await w.cases()
            return cases.isEmpty ? .skip(Skipped(why: "No test cases found.", at: t.sourceLocation)) : .run(cases)
        } catch { return Skipped(error).map { .skip($0) } ?? .wrong(Issue(kind: .errorCaught(error), comments: [])) }
    }

    // MARK: One after the other

    private static func run(_ s: Step) async throws {
        try Task.checkCancellation()
        guard let t = s.test else { return try await inside(s) }
        await Around.with({ $0.test = t; $0.testCase = nil }) {
            await recording(t.sourceLocation) {
                guard case .run(let cases) = s.way else { return try await events(s) { try await inside(s) } }
                try await scoped(t, nil, t.traits[...]) { try await events(s) { for one in cases { await run(one, s, t) }; try await inside(s) } }
            }
        }
    }
    private static func inside(_ s: Step) async throws {
        for one in s.inside where one.written == nil || _takesBeside(one.id) { await withTaskGroup(of: Void.self) { g in g.addTask { try? await run(one) }; await g.waitForAll() } }
    }
    private static func run(_ c: Test.Case, _ s: Step, _ t: Test) async {
        await withTaskGroup(of: Void.self) { g in
            g.addTask {
                s.ran += 1
                if c.isParameterized { say("◇", "Test case passing \(counting(c.arguments!.count, "argument")) \(c.words) to \(t.shown) started.") }
                await Around.with({ $0.testCase = c; $0.looks = s.looks }) {
                    await recording(t.sourceLocation) {
                        try await limited(t) { try await scoped(t, c, t.traits[...], c.body) }
                    }
                }
            }
            await g.waitForAll()
        }
    }
    private static func limited(_ t: Test, _ f: @escaping @Sendable () async throws -> Void) async throws {
        guard let most = t.timeLimit else { return try await f() }
        try await withThrowingTaskGroup(of: Void.self) { g in
            g.addTask { try await Task.sleep(for: most); Issue(kind: .timeLimitExceeded(timeLimitComponents: most.components), comments: [], sourceLocation: t.sourceLocation).record() }
            g.addTask(operation: f)
            defer { g.cancelAll() }
            try await g.next()!
        }
    }
    /// Within what each trait puts around it, the first one outermost
    private static func scoped(_ t: Test, _ c: Test.Case?, _ traits: ArraySlice<any Trait>, _ body: @escaping @Sendable () async throws -> Void) async throws {
        guard let first = traits.first else { return try await body() }
        try await open(first, t, c) { try await scoped(t, c, traits.dropFirst(), body) }
    }
    private static func open<T: Trait>(_ one: T, _ t: Test, _ c: Test.Case?, _ body: @escaping @Sendable () async throws -> Void) async throws {
        if let scope = one.scopeProvider(for: t, testCase: c) { try await scope.provideScope(for: t, testCase: c, performing: body) } else { try await body() }
    }
    private static func recording(_ l: SourceLocation?, _ f: () async throws -> Void) async {
        do { try await f() } catch is ExpectationFailedError {} catch { if Skipped(error) == nil { Issue(kind: .errorCaught(error), comments: [], sourceLocation: l).record() } }
    }

    // MARK: What is said of it

    static func say(_ symbol: String, _ s: String) { print("\(symbol) \(s)") }
    private static func events(_ s: Step, _ f: () async throws -> Void) async throws {
        let t = s.test!, what = t.isSuite ? "Suite" : "Test", outer = on
        s.began = now()
        (on, s.told) = (s, true)
        if !t.isSuite { _TestReport.mark(); _TestReport.tell("began", s.id) }
        defer { on = outer }
        switch s.way {
        case .run: say("◇", "\(what) \(t.shown) started.")
        case .skip(let why):
            say("➜", "\(what) \(t.shown) skipped\(why.why.map { ": \"\($0)\"" } ?? ".")")
            if !t.isSuite { end("skipped", why.why) }
            return try await f()
        case .wrong(let i):
            await Around.with({ $0.hears = t.traits.compactMap { $0 as? IssueHandlingTrait } }) { _ = i.record() }
            if !t.isSuite { end("failed") }
            return try await f()
        }
        defer {
            let cases = t.isParameterized && s.ran > 0 ? " with \(counting(s.ran, "test case"))" : "", took = "after \(seconds(now() - s.began))\(s.count)"
            if s.errors > 0 {
                say("✘", "\(what) \(t.shown)\(cases) failed \(took).")
                for c in t.traits.compactMap({ $0 as? Comment }) { detail(c.rawValue) }
            } else if let why = s.cancelled, !t.isParameterized {
                say("➜", "\(what) \(t.shown)\(cases) was cancelled \(took)\(why.why.map { ": \"\($0)\"" } ?? ".")")
            } else {
                say(s.knowns > 0 ? "━" : "✔", "\(what) \(t.shown)\(cases) passed \(took).")
            }
            for one in s.warned { _TestReport.tell("wrong", one) }
            if !t.isSuite {
                let how = s.errors > 0 ? "failed" : s.cancelled != nil ? "skipped" : "passed"
                s.looks.end(how, s.id, now() - s.began)
                end(how, s.cancelled?.why)
            }
        }
        try await f()
    }
    private static func end(_ how: String, _ why: Comment? = nil) {
        if let why, how == "skipped" { _TestReport.tell("why", why.rawValue) }
        _TestReport.mark()
        _TestReport.tell(how)
    }
    /// A line that says more of the one before it. Where it has several, they begin under each other.
    private static func detail(_ s: String, _ depth: Int = 0) { let all = s.components(separatedBy: "\n"), in_ = String(repeating: "  ", count: depth); say("↳", in_ + all.joined(separator: "\n\(in_)  ")) }

    static func hear(_ issue: Issue, _ around: Around) {
        var issue = issue
        for one in around.hears.reversed() {
            if case .system = issue.kind { break }
            guard let next = Around.with({ $0.hears = [] }, { one.change(issue) }) else { return }
            issue = next
        }
        // A test of XCTest's hears of it as of one of its own.
        let why = issue.comments + [issue.known?.comment].compactMap { $0 }
        var more = why.map { (0, $0.rawValue) }, whole = "\(issue.kind)"
        if case .expectationFailed(let e) = issue.kind { more += e.expression.lines() }
        let place = issue.sourceLocation
        if around.test == nil, _isBeside {
            if !more.isEmpty { whole += ": " + more.map(\.1).joined(separator: "\n") }
            if issue.known != nil { _knownBeside(whole, place.map { "\($0.fileName):\($0.line)" }) } else { _recordBeside(whole, place?.filePath, place?.line ?? 0, error: issue.error, isFailure: issue.isFailure) }
            return
        }
        let t = around.test, symbol = issue.known != nil ? "━" : issue.severity == .warning ? "⚠︎" : "✘"
        let with = t?.isParameterized == true ? " with \(counting(t!.names.count, "argument")) \(around.testCase?.words ?? "")" : ""
        say(symbol, "\(t?.isSuite == true ? "Suite" : "Test") \(t?.shown ?? "«unknown»") recorded \(issue.known != nil ? "a known issue" : issue.severity == .warning ? "a warning" : "an issue")\(with)\(place.map { " at \($0)" } ?? ""): \(issue.kind)")
        for (depth, s) in more { detail(s, depth) }
        var step = on
        while let s = step {
            if issue.known != nil { s.knowns += 1 } else if issue.severity == .warning { s.warnings += 1 } else { s.errors += 1 }
            step = s.outer
        }
        if issue.known != nil { if on?.test?.isSuite == false { _TestReport.tell("known") }; return }
        // In the report only the parts themselves are told, before the comments, and warnings after what failed.
        let words = why.map(\.rawValue).joined(separator: "\n")
        var between = ": "
        switch issue.kind {
        case .expectationFailed(let e):
            if let why = e.mismatch { whole = "Expectation failed: \(why): \(e.expression.source)" }
            whole = ([whole] + e.expression.parts.filter { $0.words != $0.source || $0.value?.text == "(Function)" }.map(\.words)).joined(separator: "\n")
        case .confirmationMiscounted: (whole, between) = ("Issue recorded: \(whole)", "\n")
        case .valueAttachmentFailed(let e): whole = "An error occurred while encoding the attachment '\(issue.attached ?? "")': \(String(reflecting: e))"
        default: break
        }
        if !words.isEmpty { whole += between + words }
        let said = "\(place.map { "\($0.filePath):\($0.line): " } ?? "")\(whole)"
        if let on, on.test?.isSuite == false { if issue.isFailure { _TestReport.tell("wrong", said) } else { on.warned.append(said) } } else if issue.isFailure { _TestReport.tell("aside", "\(on?.id ?? "Testing") \(said)") }
    }
    /// What one of XCTest's functions finds wrong in one of these tests
    private static func heardBeside(_ said: String, _ file: String, _ line: Int) -> Bool {
        guard Around.now.test != nil || on != nil, mode != "none" else { return false }
        let at = file.hasPrefix("/") && line > 0 ? SourceLocation(fileID: "\(Around.now.test?.sourceLocation.moduleName ?? "Tests")/\(URL(fileURLWithPath: file).lastPathComponent)", filePath: file, line: line, column: 1) : nil
        let hint = instead(of: said)
        Issue(kind: .unconditional, severity: mode == "limited" ? .warning : .error, comments: [Comment(rawValue: said)], sourceLocation: at).record()
        if mode == "strict" { fatalError("\(hint) This is a fatal error because strict interop mode is active (SWIFT_TESTING_XCTEST_INTEROP_MODE=strict)") }
        Issue(kind: .unconditional, severity: .warning, comments: [Comment(rawValue: hint)], sourceLocation: at).record()
        return true
    }
    /// What to write in place of one of XCTest's assertions, which is told by what it says
    private static func instead(of said: String) -> String {
        let ways = [("XCTAssertEqual", "(x, y)", "#expect(x == y)"), ("XCTAssertNotEqual", "(x, y)", "#expect(x != y)"), ("XCTAssertIdentical", "(x, y)", "#expect(x === y)"), ("XCTAssertNotIdentical", "(x, y)", "#expect(x !== y)"), ("XCTAssertLessThanOrEqual", "(x, y)", "#expect(x <= y)"), ("XCTAssertLessThan", "(x, y)", "#expect(x < y)"), ("XCTAssertGreaterThanOrEqual", "(x, y)", "#expect(x >= y)"), ("XCTAssertGreaterThan", "(x, y)", "#expect(x > y)"), ("XCTAssertTrue", "(x)", "#expect(x)"), ("XCTAssertFalse", "(x)", "#expect(!x)"), ("XCTAssertNil", "(x)", "#expect(x == nil)"), ("XCTAssertNotNil", "(x)", "#expect(x != nil)"), ("XCTAssertThrowsError", "(...)", "#expect(throws: (any Error).self) { ... }"), ("XCTAssertNoThrow", "(...)", "#expect(throws: Never.self) { ... }")]
        if said.hasPrefix("XCTUnwrap ") { return "Replace 'try XCTUnwrap(x)' with 'try #require(x)'." }
        for (name, given, other) in ways where said.hasPrefix(name + " ") { return "Replace '\(name)\(given)' with '\(other)'." }
        return said.hasPrefix("XCTAssert") ? "Replace XCTest API such as 'XCTAssert' with a Swift Testing equivalent such as '#expect'." : "Replace 'XCTFail(...)' with 'Issue.record(...)'."
    }
    /// A suite whose trait didn't let its tests run: nobody would hear of them otherwise.
    private static func left(_ s: Step) {
        if s.written != nil, !s.told { _TestReport.mark(); _TestReport.tell("began", s.id); end("skipped", "a trait of its suite didn't let it run") }
        s.inside.forEach(left)
    }
}
