// What else pointers and runs of memory do: taking what is there away, putting it elsewhere, and the
// same for a part of a run.

extension UnsafePointer {
    func pointer<P>(to property: KeyPath<Pointee, P>) -> UnsafePointer<P>? {
        guard let n = MemoryLayout<Pointee>.offset(of: property) else { return nil }
        return UnsafePointer<P>(_address: _address + n)
    }
}
extension UnsafeMutablePointer {
    func pointer<P>(to property: KeyPath<Pointee, P>) -> UnsafePointer<P>? {
        guard let n = MemoryLayout<Pointee>.offset(of: property) else { return nil }
        return UnsafePointer<P>(_address: _address + n)
    }
    func pointer<P>(to property: WritableKeyPath<Pointee, P>) -> UnsafeMutablePointer<P>? {
        guard let n = MemoryLayout<Pointee>.offset(of: property) else { return nil }
        return UnsafeMutablePointer<P>(_address: _address + n)
    }
    func moveAssign(from source: UnsafeMutablePointer<Pointee>, count: Int) { moveUpdate(from: source, count: count) }
    func assign(repeating value: Pointee, count: Int) { update(repeating: value, count: count) }
}
extension UnsafeBufferPointer {
    init(_empty: ()) { self.init(start: nil, count: 0) }
    init(_ other: UnsafeBufferPointer<Element>) { self = other }
    init(rebasing slice: Slice<UnsafeMutableBufferPointer<Element>>) { self.init(UnsafeMutableBufferPointer(rebasing: slice)) }
}
extension UnsafeMutableBufferPointer {
    init(_empty: ()) { self.init(start: nil, count: 0) }
    init(_ other: UnsafeMutableBufferPointer<Element>) { self = other }
    func moveUpdate(fromContentsOf source: Slice<UnsafeMutableBufferPointer<Element>>) -> Int { return moveUpdate(fromContentsOf: UnsafeMutableBufferPointer(rebasing: source)) }
    func assign(repeating value: Element) { update(repeating: value) }
    func swapAt(_ i: Int, _ j: Int) {
        if i == j { return }
        let one: Element = moveElement(from: i)
        _copyBytes(_from + i * _stride(Element.self), _from + j * _stride(Element.self), _stride(Element.self))
        initializeElement(at: j, to: one)
    }
}
extension UnsafeRawBufferPointer {
    init(rebasing slice: Slice<UnsafeMutableRawBufferPointer>) { self.init(UnsafeMutableRawBufferPointer(rebasing: slice)) }
}
extension UnsafeMutableRawBufferPointer {
    func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<UInt8>) throws -> R) rethrows -> R? {
        var kept = bindMemory(to: UInt8.self)
        return try body(&kept)
    }
    func initializeMemory<S: Sequence>(as type: S.Element.Type, from source: S) -> (unwritten: S.Iterator, initialized: UnsafeMutableBufferPointer<S.Element>) {
        let all = bindMemory(to: type)
        let (rest, n) = all.initialize(from: source)
        return (rest, UnsafeMutableBufferPointer(start: n == 0 ? nil : all.baseAddress, count: n))
    }
    func initializeMemory<C: Collection>(as type: C.Element.Type, fromContentsOf source: C) -> UnsafeMutableBufferPointer<C.Element> {
        let all = bindMemory(to: type)
        let n = all.initialize(fromContentsOf: source)
        return all.extracting(0..<n)
    }
    func moveInitializeMemory<T>(as type: T.Type, fromContentsOf source: UnsafeMutableBufferPointer<T>) -> UnsafeMutableBufferPointer<T> {
        let all = bindMemory(to: type)
        let n = all.moveInitialize(fromContentsOf: source)
        return all.extracting(0..<n)
    }
}

// Parts of a run: the numbers of elements are those of the whole.
extension Slice {
    func withMemoryRebound<T, R, E>(to type: T.Type, _ body: (UnsafeBufferPointer<T>) throws -> R) rethrows -> R where Base == UnsafeBufferPointer<E> {
        return try UnsafeBufferPointer(rebasing: self).withMemoryRebound(to: type, body)
    }
    func initialize<E>(repeating value: E) where Base == UnsafeMutableBufferPointer<E> { UnsafeMutableBufferPointer(rebasing: self).initialize(repeating: value) }
    func initialize<E, S: Sequence>(from source: S) -> (unwritten: S.Iterator, index: Int) where S.Element == E, Base == UnsafeMutableBufferPointer<E> {
        let (rest, n) = UnsafeMutableBufferPointer(rebasing: self).initialize(from: source)
        return (rest, startIndex + n)
    }
    func initialize<E, C: Collection>(fromContentsOf source: C) -> Int where C.Element == E, Base == UnsafeMutableBufferPointer<E> {
        return startIndex + UnsafeMutableBufferPointer(rebasing: self).initialize(fromContentsOf: source)
    }
    func update<E>(repeating value: E) where Base == UnsafeMutableBufferPointer<E> { UnsafeMutableBufferPointer(rebasing: self).update(repeating: value) }
    func update<E, S: Sequence>(from source: S) -> (unwritten: S.Iterator, index: Int) where S.Element == E, Base == UnsafeMutableBufferPointer<E> {
        let (rest, n) = UnsafeMutableBufferPointer(rebasing: self).update(from: source)
        return (rest, startIndex + n)
    }
    func update<E, C: Collection>(fromContentsOf source: C) -> Int where C.Element == E, Base == UnsafeMutableBufferPointer<E> {
        return startIndex + UnsafeMutableBufferPointer(rebasing: self).update(fromContentsOf: source)
    }
    func moveInitialize<E>(fromContentsOf source: UnsafeMutableBufferPointer<E>) -> Int where Base == UnsafeMutableBufferPointer<E> {
        return startIndex + UnsafeMutableBufferPointer(rebasing: self).moveInitialize(fromContentsOf: source)
    }
    func moveInitialize<E>(fromContentsOf source: Slice<UnsafeMutableBufferPointer<E>>) -> Int where Base == UnsafeMutableBufferPointer<E> {
        return startIndex + UnsafeMutableBufferPointer(rebasing: self).moveInitialize(fromContentsOf: source)
    }
    func moveUpdate<E>(fromContentsOf source: UnsafeMutableBufferPointer<E>) -> Int where Base == UnsafeMutableBufferPointer<E> {
        return startIndex + UnsafeMutableBufferPointer(rebasing: self).moveUpdate(fromContentsOf: source)
    }
    func moveUpdate<E>(fromContentsOf source: Slice<UnsafeMutableBufferPointer<E>>) -> Int where Base == UnsafeMutableBufferPointer<E> {
        return startIndex + UnsafeMutableBufferPointer(rebasing: self).moveUpdate(fromContentsOf: source)
    }
    @discardableResult func deinitialize<E>() -> UnsafeMutableRawBufferPointer where Base == UnsafeMutableBufferPointer<E> { return UnsafeMutableBufferPointer(rebasing: self).deinitialize() }
    func initializeElement<E>(at i: Int, to value: E) where Base == UnsafeMutableBufferPointer<E> { base.initializeElement(at: i, to: value) }
    func moveElement<E>(from i: Int) -> E where Base == UnsafeMutableBufferPointer<E> { return base.moveElement(from: i) }
    func deinitializeElement<E>(at i: Int) where Base == UnsafeMutableBufferPointer<E> { base.deinitializeElement(at: i) }
}
extension Slice where Base == UnsafeRawBufferPointer {
    func bindMemory<T>(to type: T.Type) -> UnsafeBufferPointer<T> { return UnsafeRawBufferPointer(rebasing: self).bindMemory(to: type) }
    func assumingMemoryBound<T>(to type: T.Type) -> UnsafeBufferPointer<T> { return bindMemory(to: type) }
    func withMemoryRebound<T, R>(to type: T.Type, _ body: (UnsafeBufferPointer<T>) throws -> R) rethrows -> R { return try body(bindMemory(to: type)) }
    func load<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return UnsafeRawBufferPointer(rebasing: self).load(fromByteOffset: offset, as: type) }
    func loadUnaligned<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return load(fromByteOffset: offset, as: type) }
}
extension Slice where Base == UnsafeMutableRawBufferPointer {
    func copyBytes<C: Collection>(from source: C) where C.Element == UInt8 { UnsafeMutableRawBufferPointer(rebasing: self).copyBytes(from: source) }
    func copyMemory(from source: UnsafeRawBufferPointer) { UnsafeMutableRawBufferPointer(rebasing: self).copyMemory(from: source) }
    func bindMemory<T>(to type: T.Type) -> UnsafeMutableBufferPointer<T> { return UnsafeMutableRawBufferPointer(rebasing: self).bindMemory(to: type) }
    func assumingMemoryBound<T>(to type: T.Type) -> UnsafeMutableBufferPointer<T> { return bindMemory(to: type) }
    func withMemoryRebound<T, R>(to type: T.Type, _ body: (UnsafeMutableBufferPointer<T>) throws -> R) rethrows -> R { return try body(bindMemory(to: type)) }
    func load<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return UnsafeMutableRawBufferPointer(rebasing: self).load(fromByteOffset: offset, as: type) }
    func loadUnaligned<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return load(fromByteOffset: offset, as: type) }
    func storeBytes<T>(of value: T, toByteOffset offset: Int = 0, as type: T.Type) { UnsafeMutableRawBufferPointer(rebasing: self).storeBytes(of: value, toByteOffset: offset, as: type) }
    @discardableResult func initializeMemory<T>(as type: T.Type, repeating value: T) -> UnsafeMutableBufferPointer<T> { return UnsafeMutableRawBufferPointer(rebasing: self).initializeMemory(as: type, repeating: value) }
    func initializeMemory<S: Sequence>(as type: S.Element.Type, from source: S) -> (unwritten: S.Iterator, initialized: UnsafeMutableBufferPointer<S.Element>) { return UnsafeMutableRawBufferPointer(rebasing: self).initializeMemory(as: type, from: source) }
    func initializeMemory<C: Collection>(as type: C.Element.Type, fromContentsOf source: C) -> UnsafeMutableBufferPointer<C.Element> { return UnsafeMutableRawBufferPointer(rebasing: self).initializeMemory(as: type, fromContentsOf: source) }
    func moveInitializeMemory<T>(as type: T.Type, fromContentsOf source: UnsafeMutableBufferPointer<T>) -> UnsafeMutableBufferPointer<T> { return UnsafeMutableRawBufferPointer(rebasing: self).moveInitializeMemory(as: type, fromContentsOf: source) }
}
extension RawSpan {
    init(_unsafeBytes buffer: Slice<UnsafeMutableRawBufferPointer>) { self.init(_unsafeBytes: UnsafeMutableRawBufferPointer(rebasing: buffer)) }
}
extension MutableRawSpan {
    init(_unsafeBytes buffer: Slice<UnsafeMutableRawBufferPointer>) { self.init(_unsafeBytes: UnsafeMutableRawBufferPointer(rebasing: buffer)) }
}

extension Sequence {
    func _copyContents(initializing buffer: UnsafeMutableBufferPointer<Element>) -> (Iterator, UnsafeMutableBufferPointer<Element>.Index) { return buffer.initialize(from: self) }
}

// Where the variables of an object begin
func _getUnsafePointerToStoredProperties(_ x: AnyObject) -> UnsafeMutableRawPointer { return Unmanaged.passUnretained(x).toOpaque() + 16 }

// One more that holds on to an object for good
func _swift_stdlib_immortalize(_ object: UnsafeMutableRawPointer) { _ = Unmanaged<AnyObject>.fromOpaque(object).retain() }
