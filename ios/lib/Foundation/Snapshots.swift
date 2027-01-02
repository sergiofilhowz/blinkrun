// What a list shows, as an object without types. UIKit has the one with types, and Core Data gives this one without knowing UIKit: it
// stands where both see it.

open class NSDiffableDataSourceSnapshotReference: NSObject, NSCopying {
    public var _sections: [(name: AnyHashable, items: [AnyHashable])] = [], _reloaded: [AnyHashable] = [], _reloadedSections: [AnyHashable] = [], _reconfigured: [AnyHashable] = []
    public override init() {}
    open func copy(with zone: NSZone? = nil) -> Any { let s = NSDiffableDataSourceSnapshotReference(); (s._sections, s._reloaded, s._reloadedSections, s._reconfigured) = (_sections, _reloaded, _reloadedSections, _reconfigured); return s }
    private func key(_ x: Any) -> AnyHashable { guard let k = (x as? AnyHashable) ?? ((x as AnyObject) as? NSObject).map({ AnyHashable($0) }) else { fatalError("\(x) is no identifier: it can't be compared") }; return k }
    private func place(_ section: Any) -> Int { let k = key(section); guard let i = _sections.firstIndex(where: { $0.name == k }) else { fatalError("Invalid parameter not satisfying: section != NSNotFound: there is no section \(section)") }; return i }

    open var numberOfItems: Int { _sections.reduce(0) { $0 + $1.items.count } }
    open var numberOfSections: Int { _sections.count }
    open var sectionIdentifiers: [Any] { _sections.map(\.name.base) }
    open var itemIdentifiers: [Any] { _sections.flatMap { $0.items.map(\.base) } }
    open var reloadedSectionIdentifiers: [Any] { _reloadedSections.map(\.base) }
    open var reloadedItemIdentifiers: [Any] { _reloaded.map(\.base) }
    open var reconfiguredItemIdentifiers: [Any] { _reconfigured.map(\.base) }
    open func numberOfItems(inSection s: Any) -> Int { _sections[place(s)].items.count }
    open func itemIdentifiersInSection(withIdentifier s: Any) -> [Any] { _sections[place(s)].items.map(\.base) }
    open func sectionIdentifier(forSectionContainingItemIdentifier i: Any) -> Any? { let k = key(i); return _sections.first { $0.items.contains(k) }?.name.base }
    open func index(ofItemIdentifier i: Any) -> Int { let k = key(i); return _sections.lazy.flatMap(\.items).firstIndex(of: k) ?? NSNotFound }
    open func index(ofSectionIdentifier s: Any) -> Int { let k = key(s); return _sections.firstIndex { $0.name == k } ?? NSNotFound }

    open func appendSections(withIdentifiers s: [Any]) { _sections += s.map { (key($0), []) } }
    open func appendItems(withIdentifiers i: [Any]) { guard let last = _sections.indices.last else { fatalError("There are currently no sections in the data source. Please add a section first.") }; _sections[last].items += i.map(key) }
    open func appendItems(withIdentifiers i: [Any], intoSectionWithIdentifier s: Any) { _sections[place(s)].items += i.map(key) }
    /// Puts items beside one; those that were elsewhere leave there.
    private func put(_ i: [AnyHashable], _ by: Any, _ off: Int) {
        let b = key(by), gone = Set(i).subtracting([b])
        for n in _sections.indices { _sections[n].items.removeAll(where: gone.contains) }
        guard let n = _sections.firstIndex(where: { $0.items.contains(b) }) else { fatalError("Invalid parameter not satisfying: there is no item \(by) in the snapshot") }
        _sections[n].items.insert(contentsOf: i.filter { $0 != b }, at: _sections[n].items.firstIndex(of: b)! + off)
    }
    private func put(_ s: [(name: AnyHashable, items: [AnyHashable])], _ by: Any, _ off: Int) { _sections.insert(contentsOf: s, at: place(by) + off) }
    private func take(_ s: Any) -> (name: AnyHashable, items: [AnyHashable]) { _sections.remove(at: place(s)) }
    open func insertItems(withIdentifiers i: [Any], beforeItemWithIdentifier b: Any) { put(i.map(key), b, 0) }
    open func insertItems(withIdentifiers i: [Any], afterItemWithIdentifier b: Any) { put(i.map(key), b, 1) }
    open func moveItem(withIdentifier i: Any, beforeItemWithIdentifier b: Any) { put([key(i)], b, 0) }
    open func moveItem(withIdentifier i: Any, afterItemWithIdentifier b: Any) { put([key(i)], b, 1) }
    open func insertSections(withIdentifiers s: [Any], beforeSectionWithIdentifier b: Any) { put(s.map { (key($0), []) }, b, 0) }
    open func insertSections(withIdentifiers s: [Any], afterSectionWithIdentifier b: Any) { put(s.map { (key($0), []) }, b, 1) }
    open func moveSection(withIdentifier s: Any, beforeSectionWithIdentifier b: Any) { if key(s) != key(b) { let one = take(s); put([one], b, 0) } }
    open func moveSection(withIdentifier s: Any, afterSectionWithIdentifier b: Any) { if key(s) != key(b) { let one = take(s); put([one], b, 1) } }
    open func deleteItems(withIdentifiers i: [Any]) { let gone = Set(i.map(key)); for n in _sections.indices { _sections[n].items.removeAll(where: gone.contains) } }
    open func deleteAllItems() { _sections = [] }
    open func deleteSections(withIdentifiers s: [Any]) { let gone = Set(s.map(key)); _sections.removeAll { gone.contains($0.name) } }
    open func reloadItems(withIdentifiers i: [Any]) { _reloaded += i.map(key) }
    open func reloadSections(withIdentifiers s: [Any]) { _reloadedSections += s.map(key) }
    open func reconfigureItems(withIdentifiers i: [Any]) { _reconfigured += i.map(key) }
}
