// What is different between two collections, and what puts one into the other.

struct CollectionDifference<ChangeElement> {
    enum Change {
        case insert(offset: Int, element: ChangeElement, associatedWith: Int?)
        case remove(offset: Int, element: ChangeElement, associatedWith: Int?)
        var _offset: Int {
            switch self {
            case .insert(let offset, _, _), .remove(let offset, _, _): return offset
            }
        }
        var _element: ChangeElement {
            switch self {
            case .insert(_, let element, _), .remove(_, let element, _): return element
            }
        }
        var _associatedOffset: Int? {
            switch self {
            case .insert(_, _, let other), .remove(_, _, let other): return other
            }
        }
        var _isRemoval: Bool {
            if case .remove = self { return true }
            return false
        }
    }
    // Each in the order of their places
    let insertions: [Change]
    let removals: [Change]
    init(_insertions: [Change], _removals: [Change]) {
        insertions = _insertions
        removals = _removals
    }
    // Nothing, when two say the same place or a move isn't said by both of its ends
    init?<C: Collection>(_ changes: C) where C.Element == Change {
        let added = changes.filter { !$0._isRemoval }.sorted { $0._offset < $1._offset }
        let gone = changes.filter { $0._isRemoval }.sorted { $0._offset < $1._offset }
        for side in [added, gone] {
            var last = -1
            for one in side {
                if one._offset <= last { return nil }
                last = one._offset
            }
        }
        var moves: [Int: Int] = [:]
        for one in gone {
            if let to = one._associatedOffset { moves[to] = one._offset }
        }
        var met = 0
        for one in added {
            if let from = one._associatedOffset {
                if moves[one._offset] != from { return nil }
                met += 1
            }
        }
        if met != gone.reduce(0, { $1._associatedOffset == nil ? $0 : $0 + 1 }) { return nil }
        insertions = added
        removals = gone
    }
    func inverse() -> CollectionDifference<ChangeElement> {
        return CollectionDifference(_insertions: removals.map { .insert(offset: $0._offset, element: $0._element, associatedWith: $0._associatedOffset) },
            _removals: insertions.map { .remove(offset: $0._offset, element: $0._element, associatedWith: $0._associatedOffset) })
    }
}
// Removals from the last to the first, and then insertions from the first to the last: what can be
// done one by one.
extension CollectionDifference: Collection {
    typealias Element = Change
    struct Index: Comparable, Hashable {
        let _offset: Int
        static func < (a: Index, b: Index) -> Bool { return a._offset < b._offset }
    }
    var startIndex: Index { return Index(_offset: 0) }
    var endIndex: Index { return Index(_offset: removals.count + insertions.count) }
    func index(after i: Index) -> Index { return Index(_offset: i._offset + 1) }
    func index(before i: Index) -> Index { return Index(_offset: i._offset - 1) }
    func index(_ i: Index, offsetBy distance: Int) -> Index { return Index(_offset: i._offset + distance) }
    func distance(from start: Index, to end: Index) -> Int { return end._offset - start._offset }
    subscript(position: Index) -> Change {
        let at = position._offset
        return at < removals.count ? removals[removals.count - 1 - at] : insertions[at - removals.count]
    }
}
extension CollectionDifference where ChangeElement: Hashable {
    // What is removed once and put back once has moved
    func inferringMoves() -> CollectionDifference<ChangeElement> {
        func once(_ all: [Change]) -> [ChangeElement: Int] {
            var places: [ChangeElement: Int?] = [:]
            for one in all { places[one._element] = .some(places[one._element] == nil ? one._offset : nil) }
            return places.compactMapValues { $0 }
        }
        let from = once(removals), to = once(insertions)
        return CollectionDifference(_insertions: insertions.map { .insert(offset: $0._offset, element: $0._element, associatedWith: to[$0._element] == nil ? nil : from[$0._element]) },
            _removals: removals.map { .remove(offset: $0._offset, element: $0._element, associatedWith: from[$0._element] == nil ? nil : to[$0._element]) })
    }
}
extension CollectionDifference: Equatable where ChangeElement: Equatable {}
extension CollectionDifference: Hashable where ChangeElement: Hashable {}
extension CollectionDifference: Sendable where ChangeElement: Sendable {}
extension CollectionDifference.Change: Equatable where ChangeElement: Equatable {}
extension CollectionDifference.Change: Hashable where ChangeElement: Hashable {}
extension CollectionDifference.Change: Sendable where ChangeElement: Sendable {}
extension CollectionDifference: Codable where ChangeElement: Codable {}
extension CollectionDifference.Change: Codable where ChangeElement: Codable {
    enum _Keys: String, CodingKey { case offset, element, associatedOffset, isRemove }
    init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: _Keys.self)
        let offset = try fields.decode(Int.self, forKey: .offset)
        let element = try fields.decode(ChangeElement.self, forKey: .element)
        let other = try fields.decode(Int?.self, forKey: .associatedOffset)
        self = try fields.decode(Bool.self, forKey: .isRemove) ? .remove(offset: offset, element: element, associatedWith: other) : .insert(offset: offset, element: element, associatedWith: other)
    }
    func encode(to encoder: any Encoder) throws {
        var fields = encoder.container(keyedBy: _Keys.self)
        try fields.encode(_isRemoval, forKey: .isRemove)
        try fields.encode(_offset, forKey: .offset)
        try fields.encode(_element, forKey: .element)
        try fields.encode(_associatedOffset, forKey: .associatedOffset)
    }
}

// The shortest way from one to the other, by E. Myers's "An O(ND) Difference Algorithm and Its
// Variations", in the variation that keeps little: from both ends at once until the two meet, and
// then what is before and what is after, each on its own. Which of the shortest ways it is, and
// what is compared in which order, is the Mac's.
struct _Differing<Old, New> {
    let old: [Old], new: [New]
    let same: (Old, New) -> Bool
    // How far each diagonal `x - y` has got, from the beginning and from the end, whose own
    // diagonal is in the middle of `back`
    var ahead: [Int], back: [Int]
    var removals: [Int] = [], insertions: [Int] = []
    init(_ old: [Old], _ new: [New], _ same: @escaping (Old, New) -> Bool) {
        self.old = old
        self.new = new
        self.same = same
        ahead = []
        back = []
    }
    // A part of both. What it begins and ends with in both is no part of it.
    struct Part {
        var x: Int, y: Int, endX: Int, endY: Int
    }
    func trimmed(_ part: Part) -> Part {
        var p = part
        while p.x < p.endX && p.y < p.endY && same(old[p.x], new[p.y]) { p.x += 1; p.y += 1 }
        while p.x < p.endX && p.y < p.endY && same(old[p.endX - 1], new[p.endY - 1]) { p.endX -= 1; p.endY -= 1 }
        return p
    }
    mutating func go(_ p: Part) {
        if p.x == p.endX { insertions.append(contentsOf: p.y..<p.endY); return }
        if p.y == p.endY { removals.append(contentsOf: p.x..<p.endX); return }
        if ahead.isEmpty {
            let most = p.endX - p.x + p.endY - p.y
            ahead = [Int](repeating: 0, count: most + 5)
            back = ahead
        }
        let (before, after) = divided(p)
        let first = trimmed(before), second = trimmed(after)
        go(first)
        go(second)
    }
    // One change that is on a shortest way, which is noted, and what is before and after it and
    // what follows it in both
    mutating func divided(_ p: Part) -> (Part, Part) {
        let n = p.endX - p.x, m = p.endY - p.y, shift = n - m, middle = ahead.count / 2
        var d = 0
        while true {
            var k = d
            while k >= 0 - d {
                var x = 0, isInsertion = false
                if d > 0 {
                    isInsertion = k == 0 - d || (k != d && ahead[middle + k + 1] >= ahead[middle + k - 1] + 1)
                    x = isInsertion ? ahead[middle + k + 1] : ahead[middle + k - 1] + 1
                }
                let from = x
                while x < n && x - k < m && same(old[p.x + x], new[p.y + x - k]) { x += 1 }
                ahead[middle + k] = x
                if shift & 1 != 0 && abs(k - shift) < d && x >= back[middle + k - shift] {
                    let a = p.x + (isInsertion ? from : from - 1), b = p.y + from - k - (isInsertion ? 1 : 0)
                    if isInsertion { insertions.append(b) } else { removals.append(a) }
                    return (Part(x: p.x, y: p.y, endX: a, endY: b), Part(x: p.x + x, y: p.y + x - k, endX: p.endX, endY: p.endY))
                }
                k -= 2
            }
            k = shift + d
            while k >= shift - d {
                var x = n, isInsertion = false
                if d > 0 {
                    isInsertion = k == shift + d || (k != shift - d && back[middle + k - shift - 1] < back[middle + k - shift + 1] - 1)
                    x = isInsertion ? back[middle + k - shift - 1] : back[middle + k - shift + 1] - 1
                }
                let from = x
                while x > 0 && x - k > 0 && same(old[p.x + x - 1], new[p.y + x - k - 1]) { x -= 1 }
                back[middle + k - shift] = x
                if shift & 1 == 0 && abs(k) <= d && ahead[middle + k] >= x {
                    let a = p.x + (isInsertion ? from : from + 1), b = p.y + from - k + (isInsertion ? 1 : 0)
                    if isInsertion { insertions.append(b - 1) } else { removals.append(a - 1) }
                    return (Part(x: p.x, y: p.y, endX: p.x + x, endY: p.y + x - k), Part(x: a, y: b, endX: p.endX, endY: p.endY))
                }
                k -= 2
            }
            d += 1
        }
    }
}
extension BidirectionalCollection {
    func difference<C: BidirectionalCollection>(from other: C, by areEquivalent: (C.Element, Element) -> Bool) -> CollectionDifference<Element> where C.Element == Element {
        return withoutActuallyEscaping(areEquivalent) { same in
            let old = Array(other), new = Array(self)
            var work = _Differing(old, new, same)
            work.go(work.trimmed(_Differing.Part(x: 0, y: 0, endX: old.count, endY: new.count)))
            work.removals.sort()
            work.insertions.sort()
            return CollectionDifference(_insertions: work.insertions.map { .insert(offset: $0, element: new[$0], associatedWith: nil) },
                _removals: work.removals.map { .remove(offset: $0, element: old[$0], associatedWith: nil) })
        }
    }
}
extension BidirectionalCollection where Element: Equatable {
    func difference<C: BidirectionalCollection>(from other: C) -> CollectionDifference<Element> where C.Element == Element { return difference(from: other, by: ==) }
}
extension RangeReplaceableCollection {
    // Nothing, when it says a place that isn't there
    func applying(_ difference: CollectionDifference<Element>) -> Self? {
        var out = Self()
        var at = startIndex, from = 0, to = 0, gone = 0, added = 0
        let removals = difference.removals, insertions = difference.insertions
        while true {
            if added < insertions.count && insertions[added]._offset == to {
                out.append(insertions[added]._element)
                added += 1
                to += 1
            } else if at == endIndex {
                return added == insertions.count && gone == removals.count ? out : nil
            } else {
                if gone < removals.count && removals[gone]._offset == from {
                    gone += 1
                } else {
                    out.append(self[at])
                    to += 1
                }
                formIndex(after: &at)
                from += 1
            }
        }
    }
}
