/// What isn't written yet says so and ends, with the exit code that nothing else has. Nothing that isn't ready answers with a made-up
/// value: a test that needs it fails here, with this line.
public func unready(_ what: String = #function, file: StaticString = #fileID, line: UInt = #line) -> Never {
    var said = Array("blinkrun: not ready yet: \(what) (\(file):\(line))\n".utf8)
    _ = _native_write(2, &said, said.count)
    _native_exit(86)
}

/// The same, where a value is wanted.
public func unready<T>(_ what: String = #function, file: StaticString = #fileID, line: UInt = #line) -> T { unready(what, file: file, line: line) as Never }
