import Foundation

/// Ends the run with the name of what an app asked for and Blinkrun's iPhone doesn't have yet.
/// Nothing that isn't ready answers with a made-up value: a test that needs it fails here, with this line.
public func unready(_ what: String = #function, file: StaticString = #fileID, line: UInt = #line) -> Never {
    FileHandle.standardError.write(Data("blinkrun: not ready yet: \(what) (\(file):\(line))\n".utf8))
    exit(86)
}

/// The same, where a value is wanted.
public func unready<T>(_ what: String = #function, file: StaticString = #fileID, line: UInt = #line) -> T { unready(what, file: file, line: line) as Never }
