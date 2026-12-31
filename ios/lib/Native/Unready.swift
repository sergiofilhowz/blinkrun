/// What isn't written yet says so and ends, with the exit code that nothing else has.
public func unready(_ what: String, file: StaticString = #fileID, line: UInt = #line) -> Never {
    var said = Array("blinkrun: not ready yet: \(what) (\(file):\(line))\n".utf8)
    _ = _native_write(2, &said, said.count)
    _native_exit(86)
}
