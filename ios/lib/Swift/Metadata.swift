// A type as Apple's runtime keeps it, for who reads that from memory: packages find out so which case an enum has and what it holds, as
// Swift itself doesn't tell. What is kept of a type here is nothing like it. So it is written down once a type becomes a pointer,
// `unsafeBitCast(T.self, to: UnsafeRawPointer.self)`, for that type alone, and stays from then on. Where one type names another, as a tuple its
// parts, there is what an `Any.Type` is here, as those who read it take it for one.

@_native("rt.class_above") private func _superclassOf(_ type: AnyClass) -> AnyClass?
@_native("rt.type_what") private func _what(_ type: Any.Type, _ which: Int) -> Int
@_native("rt.type_count") private func _count(_ type: Any.Type) -> Int
@_native("rt.type_part") private func _part(_ type: Any.Type, _ i: Int) -> Any.Type
@_native("rt.type_place") private func _place(_ type: Any.Type, _ i: Int) -> Int
@_native("rt.type_label") private func _label(_ type: Any.Type, _ i: Int) -> String
// Of what a type is made of: 0 its own variables, with twice where each is and 1 for a `var`; 1 its arguments, or what a function gives and
// takes; 2 its cases, with 1 where what one holds is in a box
@_native("rt.own_count") private func _ownCount(_ type: Any.Type, _ what: Int) -> Int
@_native("rt.own_type") private func _ownType(_ type: Any.Type, _ what: Int, _ i: Int) -> Any.Type?
@_native("rt.own_label") private func _ownLabel(_ type: Any.Type, _ what: Int, _ i: Int) -> String
@_native("rt.own_number") private func _ownNumber(_ type: Any.Type, _ what: Int, _ i: Int) -> Int
@_native("rt.case_tag") private func _caseTag(_ type: Any.Type, _ at: UnsafeRawPointer) -> Int
@_native("rt.case_put") private func _casePut(_ type: Any.Type, _ which: Int, _ at: UnsafeMutableRawPointer)

/// A type where a pointer is wanted, or the other way round
func _typeCast<T, U>(_ value: T, _ type: U.Type) -> U {
    if let known = value as? Any.Type { return _bits(_Metadata.of(known), U.self) }
    guard let at = _bits(value, UnsafeRawPointer?.self), let known = _Metadata.types[at] else { return _bits(value, U.self) }
    guard let out = known as? U else { _trap("Fatal error: Can't unsafeBitCast what is no type of that kind") }
    return out
}
/// The same value as another type that is as large or smaller, as it goes to a function in another language and comes back
func _across<T, U>(_ value: T, _ type: U.Type = U.self) -> U {
    if _readsTypes(T.self, U.self) { return _typeCast(value, U.self) }
    if MemoryLayout<T>.size == MemoryLayout<U>.size { return _bits(value, U.self) }
    var room = (0, 0)
    precondition(MemoryLayout<T>.size <= 16 && MemoryLayout<U>.size <= 16)
    return withUnsafeMutableBytes(of: &room) { b in
        b.baseAddress!.assumingMemoryBound(to: T.self).initialize(to: value)
        return b.baseAddress!.assumingMemoryBound(to: U.self).pointee
    }
}

enum _Metadata {
    nonisolated(unsafe) static var places: [Int: UnsafeMutableRawPointer] = [:], types: [UnsafeRawPointer: Any.Type] = [:]

    static func of(_ type: Any.Type) -> UnsafeMutableRawPointer {
        let key = _identity(type)
        if let known = places[key] { return known }
        let made = write(type)
        places[key] = made
        types[UnsafeRawPointer(made)] = type
        return made
    }

    /// Room in one piece, as what is there says how far it is from it to something else
    private struct Ink {
        let start: UnsafeMutableRawPointer, size: Int
        var used = 0
        init(_ n: Int) { start = .allocate(byteCount: n, alignment: 16); size = n; start.initializeMemory(as: UInt8.self, repeating: 0, count: n) }
        mutating func room(_ n: Int, _ align: Int = 8) -> UnsafeMutableRawPointer {
            used = (used + align - 1) & ~(align - 1)
            defer { used += n }
            precondition(used + n <= size)
            return start + used
        }
        mutating func text(_ s: String) -> UnsafeMutableRawPointer {
            let at = room(s.utf8.count + 1, 1)
            for (i, b) in s.utf8.enumerated() { at.storeBytes(of: b, toByteOffset: i, as: UInt8.self) }
            return at
        }
        /// A type in a name, by where it is
        mutating func named(_ type: Any.Type) -> UnsafeMutableRawPointer {
            let at = room(10, 1)
            at.storeBytes(of: 0x18, as: UInt8.self)
            for i in 0..<8 { at.storeBytes(of: UInt8(truncatingIfNeeded: _bits(type, Int.self) >> (8 * i)), toByteOffset: 1 + i, as: UInt8.self) }
            return at
        }
    }
    private static func put(_ n: Int, _ at: UnsafeMutableRawPointer, _ i: Int) { at.storeBytes(of: UInt32(truncatingIfNeeded: n), toByteOffset: 4 * i, as: UInt32.self) }
    private static func put(_ to: UnsafeMutableRawPointer, _ at: UnsafeMutableRawPointer, _ i: Int) { put(to - (at + 4 * i), at, i) }
    private static func word(_ n: Int, _ at: UnsafeMutableRawPointer, _ i: Int) { at.storeBytes(of: n, toByteOffset: 8 * i, as: Int.self) }

    /// The module and the name of a type that is written `Module.Outer<Int>.Name<Text>`
    private static func names(_ type: Any.Type) -> (module: String, name: String) {
        var all = [""], depth = 0
        for c in _typeName(type, true) {
            if c == "<" || c == "(" { depth += 1 } else if c == ">" || c == ")" { depth -= 1 } else if depth == 0 { if c == "." { all.append("") } else { all[all.count - 1].append(c) } }
        }
        return (all.first { !$0.isEmpty } ?? "", all.last!)
    }

    private static func write(_ type: Any.Type) -> UnsafeMutableRawPointer {
        let kind = _what(type, 0), isClass = kind == 2, isEnum = kind == 3 || kind == 6, isNominal = isClass || isEnum || kind == 1
        let part = isEnum ? 2 : 0, own = isNominal ? (0..<_ownCount(type, part)).map { (name: _ownLabel(type, part, $0), type: _ownType(type, part, $0), number: _ownNumber(type, part, $0)) } : []
        let arguments = (0..<_ownCount(type, 1)).map { _ownType(type, 1, $0)! }, (module, name) = isNominal ? names(type) : ("", "")
        let parts = kind == 4 ? _count(type) : 0, labels = (0..<parts).map { _label(type, $0) }
        var ink = Ink(512 + own.reduce(0) { $0 + 48 + $1.name.utf8.count } + 24 * arguments.count + 16 * parts + labels.reduce(0) { $0 + $1.utf8.count + 1 } + module.utf8.count + name.utf8.count)
        let ways = witnesses(type, isEnum, &ink), front = ink.room(16)
        word(_bits(ways, Int.self), front, 1)
        guard isNominal else {
            switch kind {
            case 4:
                let at = ink.room(24 + 16 * parts)
                word(0x301, at, 0); word(parts, at, 1)
                for i in 0..<parts { word(_bits(_part(type, i), Int.self), at, 3 + 2 * i); put(_place(type, i), at, 8 + 4 * i) }
                if labels.contains(where: { !$0.isEmpty }) { word(_bits(ink.text(labels.map { $0 + " " }.joined()), Int.self), at, 2) }
                return at
            case 5:
                let at = ink.room(24), of = arguments[0], any = _what(of, 0) == 7
                word(any ? 0x306 : 0x304, at, 0); word(_bits(of, Int.self), at, 1)
                if any { put(protocols(of), at, 4) }
                return at
            case 7:
                let at = ink.room(16 + 8 * (_what(type, 5) >> 1))
                word(0x303, at, 0); put(protocols(type), at, 2); put(_what(type, 5) >> 1, at, 3)
                return at
            default:
                // What a function gives comes first.
                guard let gives = arguments.first else { let at = ink.room(8); word(0x300, at, 0); return at }
                let n = arguments.count - 1, at = ink.room(24 + 12 * n), said = _what(type, 5)
                let way = said & 32 != 0 ? 3 : said & 512 != 0 ? 1 : 0, flags = (0..<n).map { _ownNumber(type, 1, $0 + 1) & 1 }
                let marks = [(2, 24), (1, 29), (8, 30)].reduce(0) { said & $1.0 != 0 ? $0 | 1 << $1.1 : $0 }
                word(0x302, at, 0); word(n | way << 16 | (flags.contains(1) ? 1 << 25 : 0) | 1 << 26 | marks, at, 1); word(_bits(gives, Int.self), at, 2)
                for i in 0..<n { word(_bits(arguments[i + 1], Int.self), at, 3 + i); put(flags[i], at, 6 + 2 * n + i) }
                return at
            }
        }
        let n = arguments.count, head = isClass ? 10 : 2, at = ink.room(8 * (head + n) + 8 * own.count)
        let told = ink.room(4 * (isClass ? 11 : 7) + (n == 0 ? 0 : 16 + n))
        // Who it is
        put((isClass ? 16 : isEnum ? 18 : 17) | 0x40 | (n == 0 ? 0 : 0x80), told, 0)
        let home = ink.room(12)
        put(ink.text(module), home, 2)
        put(home, told, 1)
        put(ink.text(name), told, 2)
        // What it is made of
        let fields = ink.room(16 + 12 * own.count, 4)
        put(fields, told, 4)
        put(ink.named(type), fields, 0)
        put((isClass ? 1 : isEnum ? 2 : 0) | 12 << 16, fields, 2)
        put(own.count, fields, 3)
        for (i, one) in own.enumerated() {
            put(isEnum ? one.number & 1 : (one.number & 1) << 1, fields, 4 + 3 * i)
            if let held = one.type { put(ink.named(held), fields, 5 + 3 * i) }
            put(ink.text(one.name), fields, 6 + 3 * i)
        }
        for i in 0..<n { word(_bits(arguments[i], Int.self), at, head + i) }
        var rest = 7
        if isClass {
            word(_bits(at, Int.self), at, 0)
            let object = _superclass(type)
            if let object { word(_bits(object, Int.self), at, 1); put(ink.named(object), told, 5) }
            word(2, at, 4); put(2, at, 10)
            put(_roomOfObjects(type), at, 12); put(15, at, 13)
            put(8 * (head + n + own.count) + 16, at, 14); put(16, at, 15)
            word(_bits(told, Int.self), at, 8)
            put(2, told, 6); put(head + n + own.count, told, 7); put(n + own.count, told, 8); put(own.count, told, 9); put(head + n, told, 10)
            for (i, one) in own.enumerated() { word(one.number >> 1, at, head + n + i) }
            rest = 11
        } else {
            word(kind == 6 ? 0x202 : isEnum ? 0x201 : 0x200, at, 0)
            word(_bits(told, Int.self), at, 1)
            let full = own.filter { $0.type != nil }.count
            put(isEnum ? full : own.count, told, 5)
            put(isEnum ? own.count - full : head + n, told, 6)
            if !isEnum { for (i, one) in own.enumerated() { put(one.number >> 1, at, 2 * (head + n) + i) } }
        }
        if n > 0 { put(n, told, rest + 2); put(n, told, rest + 3); for i in 0..<n { told.storeBytes(of: 0x80, toByteOffset: 4 * (rest + 4) + i, as: UInt8.self) } }
        return at
    }
    private static func protocols(_ type: Any.Type) -> Int { let said = _what(type, 5); return said >> 1 | (said & 1 == 0 ? 1 << 31 : 0) | (type == (any Error).self ? 1 << 24 : 0) }
    private static func _superclass(_ type: Any.Type) -> Any.Type? { (type as? AnyClass).flatMap { _superclassOf($0) } }
    private static func _roomOfObjects(_ type: Any.Type) -> Int { Int(_load(_bits(type, Int.self) + 24) as UInt32) }

    // MARK: what may be done to its values

    private typealias To = @convention(c) (UnsafeMutableRawPointer, UnsafeMutableRawPointer, UnsafeRawPointer) -> UnsafeMutableRawPointer
    private static func at(_ metadata: UnsafeRawPointer) -> Any.Type { types[metadata]! }
    private static func copy<T>(_: T.Type, _ to: UnsafeMutableRawPointer, _ from: UnsafeMutableRawPointer) { to.assumingMemoryBound(to: T.self).initialize(to: from.assumingMemoryBound(to: T.self).pointee) }
    private static func end<T>(_: T.Type, _ at: UnsafeMutableRawPointer) { at.assumingMemoryBound(to: T.self).deinitialize(count: 1) }
    private static func bytes<T>(_: T.Type, _ to: UnsafeMutableRawPointer, _ from: UnsafeMutableRawPointer) { _copyBytes(_bits(to, Int.self), _bits(from, Int.self), MemoryLayout<T>.size) }
    private static let copies: To = { let type = at($2); copy(type, $0, $1); return $0 }
    private static let copiesOver: To = { let type = at($2); end(type, $0); copy(type, $0, $1); return $0 }
    private static let takes: To = { let type = at($2); bytes(type, $0, $1); return $0 }
    private static let takesOver: To = { let type = at($2); end(type, $0); bytes(type, $0, $1); return $0 }
    private static let ends: @convention(c) (UnsafeMutableRawPointer, UnsafeRawPointer) -> Void = { end(at($1), $0) }
    private static let tag: @convention(c) (UnsafeRawPointer, UnsafeRawPointer) -> UInt32 = { UInt32(_caseTag(at($1), $0)) }
    // What a case holds is where the enum is, and its mark beside it: there is nothing to do.
    private static let opens: @convention(c) (UnsafeMutableRawPointer, UnsafeRawPointer) -> Void = { _, _ in }
    private static let marks: @convention(c) (UnsafeMutableRawPointer, UInt32, UnsafeRawPointer) -> Void = { _casePut(at($2), Int($1), $0) }
    private static let unknown: @convention(c) () -> Void = { _write("blinkrun: not ready: what an enum that holds this type uses of it, read from memory\n", 2); _end(86) }

    private static func witnesses(_ type: Any.Type, _ isEnum: Bool, _ ink: inout Ink) -> UnsafeMutableRawPointer {
        let to = ink.room(8 * (isEnum ? 14 : 11)), plain = _what(type, 2) != 0
        for (i, one) in [copies, copies, copiesOver, takes, takesOver].enumerated() { word(_bits(one, Int.self), to, [0, 2, 3, 4, 5][i]) }
        word(_bits(ends, Int.self), to, 1)
        word(_bits(unknown, Int.self), to, 6); word(_bits(unknown, Int.self), to, 7)
        word(_what(type, 1), to, 8); word(_what(type, 4), to, 9)
        put((_what(type, 3) - 1) | (plain ? 0 : 0x10000) | (_what(type, 1) > 24 ? 0x20000 : 0) | (isEnum ? 0x200000 : 0), to, 20)
        if isEnum { word(_bits(tag, Int.self), to, 11); word(_bits(opens, Int.self), to, 12); word(_bits(marks, Int.self), to, 13) }
        return to
    }
}

// MARK: functions of the runtime that a program calls by their name, `@_silgen_name("swift_…")`

func _swift_getTypeByMangledNameInContext(_ name: UnsafeRawPointer?, _ length: Int, _ context: UnsafeRawPointer?, _ arguments: UnsafeRawPointer?) -> Any.Type? {
    guard let name, length > 0 else { return nil }
    if length == 9, name.load(as: UInt8.self) == 0x18 {
        var word = 0
        for i in 0..<8 { word |= Int(name.load(fromByteOffset: 1 + i, as: UInt8.self)) << (8 * i) }
        return _bits(word, Any.Type?.self)
    }
    return _typeByName("$s" + String(decoding: UnsafeRawBufferPointer(start: name, count: length), as: UTF8.self))
}
func _swift_isClassType(_ type: Any.Type) -> Bool { _what(type, 0) == 2 }
/// How many variables a value has, those of the classes above first
func _swift_reflectionMirror_recursiveCount(_ type: Any.Type) -> Int { _what(type, 0) == 4 ? _count(type) : _ownAll(type).count }
func _swift_reflectionMirror_recursiveChildOffset(_ type: Any.Type, _ i: Int) -> Int { _what(type, 0) == 4 ? _place(type, i) : _ownNumber(_ownAll(type)[i].0, 0, _ownAll(type)[i].1) >> 1 }
func _swift_reflectionMirror_recursiveChildMetadata(_ type: Any.Type, _ i: Int, _ told: UnsafeMutableRawPointer) -> Any.Type {
    // The name, how it is let go of, whether it is held, whether it is a `var`
    let isTuple = _what(type, 0) == 4, (of, k) = isTuple ? (type, i) : _ownAll(type)[i], name = isTuple ? _label(type, i) : _ownLabel(of, 0, k)
    let text = UnsafeMutablePointer<UInt8>.allocate(capacity: name.utf8.count + 1)
    for (j, b) in name.utf8.enumerated() { text[j] = b }
    text[name.utf8.count] = 0
    told.storeBytes(of: _bits(text, Int.self), as: Int.self)
    told.storeBytes(of: 0, toByteOffset: 8, as: Int.self)
    told.storeBytes(of: 1, toByteOffset: 16, as: UInt8.self)
    told.storeBytes(of: isTuple ? 1 : UInt8(_ownNumber(of, 0, k) & 1), toByteOffset: 17, as: UInt8.self)
    return isTuple ? _part(type, i) : _ownType(of, 0, k)!
}
private func _ownAll(_ type: Any.Type) -> [(Any.Type, Int)] {
    let above = (type as? AnyClass).flatMap { _superclassOf($0) }
    return (above.map { _ownAll($0) } ?? []) + (0..<_ownCount(type, 0)).map { (type, $0) }
}
