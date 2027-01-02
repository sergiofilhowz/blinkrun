protocol RangeExpression<Bound> {
    associatedtype Bound: Comparable
    func relative<C: Collection>(to collection: C) -> Range<Bound> where C.Index == Bound
    func contains(_ element: Bound) -> Bool
}
extension RangeExpression {
    static func ~= (pattern: Self, value: Bound) -> Bool { return pattern.contains(value) }
}

@frozen struct Range<Bound: Comparable> {
    let lowerBound: Bound
    let upperBound: Bound
    @inline(__always) init(uncheckedBounds bounds: (lower: Bound, upper: Bound)) {
        lowerBound = bounds.lower
        upperBound = bounds.upper
    }
    @inline(__always) var isEmpty: Bool { return lowerBound == upperBound }
    @inline(__always) func contains(_ element: Bound) -> Bool { return element >= lowerBound && element < upperBound }
    func overlaps(_ other: Range<Bound>) -> Bool {
        return !(isEmpty || other.isEmpty || upperBound <= other.lowerBound || other.upperBound <= lowerBound)
    }
    func overlaps(_ other: ClosedRange<Bound>) -> Bool { return !isEmpty && other.upperBound >= lowerBound && other.lowerBound < upperBound }
    func contains(_ other: Range<Bound>) -> Bool { return other.isEmpty || (other.lowerBound >= lowerBound && other.upperBound <= upperBound) }
    func contains(_ other: ClosedRange<Bound>) -> Bool { return other.lowerBound >= lowerBound && other.upperBound < upperBound }
    func clamped(to limits: Range<Bound>) -> Range<Bound> {
        let low = limits.lowerBound > lowerBound ? limits.lowerBound : (limits.upperBound < lowerBound ? limits.upperBound : lowerBound)
        let high = limits.upperBound < upperBound ? limits.upperBound : (limits.lowerBound > upperBound ? limits.lowerBound : upperBound)
        return Range(uncheckedBounds: (lower: low, upper: high))
    }
}
extension Range: RangeExpression {
    func relative<C: Collection>(to collection: C) -> Range<Bound> where C.Index == Bound { return self }
}
extension Range: Equatable {
    static func == (a: Range<Bound>, b: Range<Bound>) -> Bool { return a.lowerBound == b.lowerBound && a.upperBound == b.upperBound }
}
extension Range: Hashable where Bound: Hashable {}
extension Range: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { return "\(lowerBound)..<\(upperBound)" }
    var debugDescription: String { return "Range(\(String(reflecting: lowerBound))..<\(String(reflecting: upperBound)))" }
}
extension Range: Sequence, Collection, BidirectionalCollection, RandomAccessCollection where Bound: Strideable, Bound.Stride: SignedInteger {
    typealias Element = Bound
    typealias Index = Bound
    typealias Indices = Range<Bound>
    typealias SubSequence = Range<Bound>
    typealias Iterator = IndexingIterator<Range<Bound>>
    init(_ other: ClosedRange<Bound>) { self.init(uncheckedBounds: (lower: other.lowerBound, upper: other.upperBound.advanced(by: 1))) }
    @inline(__always) var startIndex: Bound { return lowerBound }
    @inline(__always) var endIndex: Bound { return upperBound }
    @inline(__always) func index(after i: Bound) -> Bound { return i.advanced(by: 1) }
    @inline(__always) func index(before i: Bound) -> Bound { return i.advanced(by: -1) }
    @inline(__always) func index(_ i: Bound, offsetBy n: Int) -> Bound { return i.advanced(by: Bound.Stride(n)) }
    @inline(__always) func distance(from a: Bound, to b: Bound) -> Int { return Int(a.distance(to: b)) }
    var indices: Range<Bound> { return self }
    @inline(__always) subscript(position: Bound) -> Bound { return position }
    subscript(bounds: Range<Bound>) -> Range<Bound> { return bounds }
    func _customContainsEquatableElement(_ element: Bound) -> Bool? { return lowerBound <= element && element < upperBound }
}
typealias CountableRange<Bound: Strideable> = Range<Bound>
typealias CountablePartialRangeFrom<Bound: Strideable> = PartialRangeFrom<Bound> where Bound.Stride: SignedInteger
typealias CountableClosedRange<Bound: Strideable> = ClosedRange<Bound>

@frozen struct ClosedRange<Bound: Comparable> {
    let lowerBound: Bound
    let upperBound: Bound
    @inline(__always) init(uncheckedBounds bounds: (lower: Bound, upper: Bound)) {
        lowerBound = bounds.lower
        upperBound = bounds.upper
    }
    var isEmpty: Bool { return false }
    @inline(__always) func contains(_ element: Bound) -> Bool { return element >= lowerBound && element <= upperBound }
    func contains(_ other: ClosedRange<Bound>) -> Bool { return other.lowerBound >= lowerBound && other.upperBound <= upperBound }
    func overlaps(_ other: ClosedRange<Bound>) -> Bool { return upperBound >= other.lowerBound && other.upperBound >= lowerBound }
    func overlaps(_ other: Range<Bound>) -> Bool { return other.overlaps(self) }
    func clamped(to limits: ClosedRange<Bound>) -> ClosedRange<Bound> {
        let low = limits.lowerBound > lowerBound ? limits.lowerBound : (limits.upperBound < lowerBound ? limits.upperBound : lowerBound)
        let high = limits.upperBound < upperBound ? limits.upperBound : (limits.lowerBound > upperBound ? limits.lowerBound : upperBound)
        return ClosedRange(uncheckedBounds: (lower: low, upper: high))
    }
}
extension ClosedRange: RangeExpression {
    func relative<C: Collection>(to collection: C) -> Range<Bound> where C.Index == Bound {
        return Range(uncheckedBounds: (lower: lowerBound, upper: collection.index(after: upperBound)))
    }
}
extension ClosedRange: Equatable {
    static func == (a: ClosedRange<Bound>, b: ClosedRange<Bound>) -> Bool { return a.lowerBound == b.lowerBound && a.upperBound == b.upperBound }
}
extension ClosedRange: Hashable where Bound: Hashable {}
extension ClosedRange: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { return "\(lowerBound)...\(upperBound)" }
    var debugDescription: String { return "ClosedRange(\(String(reflecting: lowerBound))...\(String(reflecting: upperBound)))" }
}
enum _ClosedIndex<Bound: Comparable>: Comparable {
    case inside(Bound)
    case past
    static func == (a: _ClosedIndex<Bound>, b: _ClosedIndex<Bound>) -> Bool {
        switch (a, b) {
        case (.inside(let x), .inside(let y)): return x == y
        case (.past, .past): return true
        default: return false
        }
    }
    static func < (a: _ClosedIndex<Bound>, b: _ClosedIndex<Bound>) -> Bool {
        switch (a, b) {
        case (.inside(let x), .inside(let y)): return x < y
        case (.inside, .past): return true
        default: return false
        }
    }
}
extension _ClosedIndex: Hashable where Bound: Hashable {}
struct _ClosedRangeIterator<Bound: Strideable>: IteratorProtocol where Bound.Stride: SignedInteger {
    typealias Element = Bound
    var _next: Bound
    let _last: Bound
    var _done: Bool
    @inline(__always) mutating func next() -> Bound? {
        if _done { return nil }
        let one = _next
        if one == _last { _done = true } else { _next = one.advanced(by: 1) }
        return one
    }
}
extension ClosedRange: Sequence, Collection, BidirectionalCollection, RandomAccessCollection where Bound: Strideable, Bound.Stride: SignedInteger {
    typealias Element = Bound
    typealias Index = _ClosedIndex<Bound>
    typealias SubSequence = Slice<ClosedRange<Bound>>
    typealias Iterator = _ClosedRangeIterator<Bound>
    typealias Indices = DefaultIndices<ClosedRange<Bound>>
    init(_ other: Range<Bound>) { self.init(uncheckedBounds: (lower: other.lowerBound, upper: other.upperBound.advanced(by: -1))) }
    @inline(__always) func makeIterator() -> _ClosedRangeIterator<Bound> { return _ClosedRangeIterator(_next: lowerBound, _last: upperBound, _done: false) }
    var startIndex: _ClosedIndex<Bound> { return .inside(lowerBound) }
    var endIndex: _ClosedIndex<Bound> { return .past }
    func index(after i: _ClosedIndex<Bound>) -> _ClosedIndex<Bound> {
        switch i {
        case .inside(let x): return x == upperBound ? .past : .inside(x.advanced(by: 1))
        case .past: fatalError("Range index out of bounds")
        }
    }
    func index(before i: _ClosedIndex<Bound>) -> _ClosedIndex<Bound> {
        switch i {
        case .inside(let x): return .inside(x.advanced(by: -1))
        case .past: return .inside(upperBound)
        }
    }
    func index(_ i: _ClosedIndex<Bound>, offsetBy n: Int) -> _ClosedIndex<Bound> {
        let at = distance(from: startIndex, to: i) + n
        if at == count { return .past }
        return .inside(lowerBound.advanced(by: Bound.Stride(at)))
    }
    func distance(from a: _ClosedIndex<Bound>, to b: _ClosedIndex<Bound>) -> Int { return _place(b) - _place(a) }
    func _place(_ i: _ClosedIndex<Bound>) -> Int {
        switch i {
        case .inside(let x): return Int(lowerBound.distance(to: x))
        case .past: return count
        }
    }
    var count: Int { return Int(lowerBound.distance(to: upperBound)) + 1 }
    subscript(position: _ClosedIndex<Bound>) -> Bound {
        switch position {
        case .inside(let x): return x
        case .past: fatalError("Range index out of bounds")
        }
    }
    subscript(bounds: Range<_ClosedIndex<Bound>>) -> Slice<ClosedRange<Bound>> { return Slice(base: self, bounds: bounds) }
    func _customContainsEquatableElement(_ element: Bound) -> Bool? { return lowerBound <= element && element <= upperBound }
}

@frozen struct PartialRangeUpTo<Bound: Comparable>: RangeExpression {
    let upperBound: Bound
    init(_ upperBound: Bound) { self.upperBound = upperBound }
    func relative<C: Collection>(to collection: C) -> Range<Bound> where C.Index == Bound { return collection.startIndex..<upperBound }
    func contains(_ element: Bound) -> Bool { return element < upperBound }
}
@frozen struct PartialRangeThrough<Bound: Comparable>: RangeExpression {
    let upperBound: Bound
    init(_ upperBound: Bound) { self.upperBound = upperBound }
    func relative<C: Collection>(to collection: C) -> Range<Bound> where C.Index == Bound { return collection.startIndex..<collection.index(after: upperBound) }
    func contains(_ element: Bound) -> Bool { return element <= upperBound }
}
@frozen struct PartialRangeFrom<Bound: Comparable>: RangeExpression {
    let lowerBound: Bound
    init(_ lowerBound: Bound) { self.lowerBound = lowerBound }
    func relative<C: Collection>(to collection: C) -> Range<Bound> where C.Index == Bound { return lowerBound..<collection.endIndex }
    func contains(_ element: Bound) -> Bool { return element >= lowerBound }
}
extension PartialRangeFrom: Sequence where Bound: Strideable, Bound.Stride: SignedInteger {
    typealias Element = Bound
    struct Iterator: IteratorProtocol {
        typealias Element = Bound
        var _current: Bound
        mutating func next() -> Bound? {
            let one = _current
            _current = one.advanced(by: 1)
            return one
        }
    }
    func makeIterator() -> Iterator { return Iterator(_current: lowerBound) }
}

extension Comparable {
    @inline(__always) static func ..< (minimum: Self, maximum: Self) -> Range<Self> {
        if !(minimum <= maximum) { _trap("Fatal error: Range requires lowerBound <= upperBound") }
        return Range(uncheckedBounds: (lower: minimum, upper: maximum))
    }
    @inline(__always) static func ... (minimum: Self, maximum: Self) -> ClosedRange<Self> {
        if !(minimum <= maximum) { _trap("Fatal error: Range requires lowerBound <= upperBound") }
        return ClosedRange(uncheckedBounds: (lower: minimum, upper: maximum))
    }
    static prefix func ..< (maximum: Self) -> PartialRangeUpTo<Self> { return PartialRangeUpTo(maximum) }
    static prefix func ... (maximum: Self) -> PartialRangeThrough<Self> { return PartialRangeThrough(maximum) }
    static postfix func ... (minimum: Self) -> PartialRangeFrom<Self> { return PartialRangeFrom(minimum) }
}
@frozen enum UnboundedRange_ {
}
postfix func ... (_: UnboundedRange_) {}
typealias UnboundedRange = (UnboundedRange_) -> ()

// ---- steps ----

func stride<T: Strideable>(from start: T, to end: T, by stride: T.Stride) -> StrideTo<T> { return StrideTo(_start: start, _end: end, _stride: stride) }
func stride<T: Strideable>(from start: T, through end: T, by stride: T.Stride) -> StrideThrough<T> { return StrideThrough(_start: start, _end: end, _stride: stride) }
struct StrideTo<Element: Strideable>: Sequence {
    let _start: Element
    let _end: Element
    let _stride: Element.Stride
    struct Iterator: IteratorProtocol {
        var _current: Element
        let _start: Element
        let _end: Element
        let _stride: Element.Stride
        var _step: Int
        mutating func next() -> Element? {
            let one = _current
            if _stride > 0 ? one >= _end : one <= _end { return nil }
            _step += 1
            _current = _steppedBy(_start, _current, _stride, _step)
            return one
        }
    }
    func makeIterator() -> Iterator { return Iterator(_current: _start, _start: _start, _end: _end, _stride: _stride, _step: 0) }
    var underestimatedCount: Int { return 0 }
}
struct StrideThrough<Element: Strideable>: Sequence {
    let _start: Element
    let _end: Element
    let _stride: Element.Stride
    struct Iterator: IteratorProtocol {
        var _current: Element
        let _start: Element
        let _end: Element
        let _stride: Element.Stride
        var _step: Int
        var _done: Bool
        mutating func next() -> Element? {
            if _done { return nil }
            let one = _current
            if _stride > 0 ? one >= _end : one <= _end {
                _done = true
                return one == _end ? one : nil
            }
            _step += 1
            _current = _steppedBy(_start, _current, _stride, _step)
            return one
        }
    }
    func makeIterator() -> Iterator { return Iterator(_current: _start, _start: _start, _end: _end, _stride: _stride, _step: 0, _done: false) }
}
// Steps of real numbers are multiplied and added at once, so that small errors don't add up.
func _steppedBy<T: Strideable>(_ start: T, _ current: T, _ stride: T.Stride, _ step: Int) -> T {
    if let s = stride as? Double, let from = start as? Double { return from.addingProduct(Double(step), s) as! T }
    if let s = stride as? CGFloat, let from = start as? CGFloat { return from.addingProduct(CGFloat(step), s) as! T }
    if let s = stride as? Float, let from = start as? Float { return from.addingProduct(Float(step), s) as! T }
    return current.advanced(by: stride)
}
