@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// What is taken up by a long press and let go over something else: which view has it, and which would take it. The way from one to the
// other is UIKit's.

@MainActor @preconcurrency public protocol DropDelegate { func validateDrop(info: DropInfo) -> Bool; func performDrop(info: DropInfo) -> Bool; func dropEntered(info: DropInfo); func dropUpdated(info: DropInfo) -> DropProposal?; func dropExited(info: DropInfo) }
extension DropDelegate { public func validateDrop(info: DropInfo) -> Bool { true }; public func dropEntered(info: DropInfo) {}; public func dropUpdated(info: DropInfo) -> DropProposal? { nil }; public func dropExited(info: DropInfo) {} }
public struct DropInfo {
    public let location: CGPoint
    let drag: Dragging, size: CGSize
    var providers: [NSItemProvider] { MainActor.assumeIsolated { drag.items.map(\.itemProvider) } }
    @MainActor func session(_ p: DropSession.Phase) -> DropSession { drag.session(p, at: location, size) }
    public func hasItemsConforming(to types: [UTType]) -> Bool { !itemProviders(for: types).isEmpty }
    public func itemProviders(for types: [UTType]) -> [NSItemProvider] { providers.filter { p in types.contains { p.hasItemConforming(to: $0) } } }
}
public enum DropOperation: Hashable, Sendable { case cancel, forbidden, copy, move }
extension DropProposal: CustomDebugStringConvertible { public var debugDescription: String { "DropProposal:(operationWithinApplication: \(operation), operationOutsideApplication: \(operationOutsideApplication.map { "\($0)" } ?? "nil"))" } }
public struct DropProposal: Sendable {
    public let operation: DropOperation, operationOutsideApplication: DropOperation?
    public init(operation: DropOperation) { (self.operation, operationOutsideApplication) = (operation, nil) }
    /// There is only one app here.
    public init(withinApplication: DropOperation, outsideApplication: DropOperation) { (operation, operationOutsideApplication) = (withinApplication, outsideApplication) }
}

/// What a view gives to who takes it up, and the picture of it that an app has.
struct Offer {
    let gives: @MainActor () -> Gift?, preview: (any View)?
    /// The container that it is of, if that has a name
    var space: Namespace.ID?
    /// Which of the collections of a `reorderContainer` it is of: only where there is one it is taken up.
    var collection: AnyHashable?
    /// What its container knows it by
    var name: AnyHashable?
    @MainActor static func has(_ b: Box) -> Offer? { guard let m = b as? Marked, m.name == "onDrag", m.env.isEnabled else { return nil }; return m.values[0] as? Offer }
}
extension View {
    public nonisolated func draggable<T: Transferable>(_ v: @autoclosure @escaping () -> T) -> some View { gives { Gift(items: [carried(v())]) } }
    public nonisolated func draggable<T: Transferable, V: View>(_ v: @autoclosure @escaping () -> T, @ViewBuilder preview: () -> V) -> some View { gives(preview: preview()) { Gift(items: [carried(v())]) } }
    /// What was said of a row before `onDrag` was: where there is nothing to give, it isn't lifted.
    public nonisolated func itemProvider(_ f: (() -> NSItemProvider?)?) -> some View { gives { Gift(items: f?().map { [$0] } ?? []) } }
    public nonisolated func onDrag(_ f: @escaping () -> NSItemProvider) -> some View { gives { Gift(items: [f()]) } }
    public nonisolated func onDrag<V: View>(_ f: @escaping () -> NSItemProvider, @ViewBuilder preview: () -> V) -> some View { gives(preview: preview()) { Gift(items: [f()]) } }

    public nonisolated func onDrop(of types: [UTType], delegate: any DropDelegate) -> some View { kept("onDrop", types, delegate) }
    public nonisolated func onDrop(of types: [UTType], isTargeted: Binding<Bool>?, perform: @escaping ([NSItemProvider]) -> Bool) -> some View { onDrop(of: types, isTargeted: isTargeted) { all, _ in perform(all) } }
    public nonisolated func onDrop(of types: [UTType], isTargeted: Binding<Bool>?, perform: @escaping ([NSItemProvider], CGPoint) -> Bool) -> some View {
        kept("onDrop", types, Simple(near: { isTargeted?.wrappedValue = $0 }) { info in perform(info.itemProviders(for: types), info.location) })
    }
    public nonisolated func dropDestination<T: Transferable>(for: T.Type = T.self, action: @escaping ([T], CGPoint) -> Bool, isTargeted: @escaping (Bool) -> Void = { _ in }) -> some View {
        kept("onDrop", T.importedTypes, Simple(near: isTargeted) { info in let at = info.location; Loading(info.providers.filter { $0.carries(T.self) }) { all in _ = action(all, at) }.start(); return true })
    }
}
/// What those that have no delegate are told by.
struct Simple: DropDelegate {
    let near: (Bool) -> Void, gets: (DropInfo) -> Bool
    func dropEntered(info: DropInfo) { near(true) }
    func dropExited(info: DropInfo) { near(false) }
    func performDrop(info: DropInfo) -> Bool { gets(info) }
}
/// What was let go, or pasted, is read, and given once all of it is there.
final class Loading<T: Transferable>: @unchecked Sendable {
    private let from: [NSItemProvider], done: ([T]) -> Void
    private var found: [T?], left: Int
    init(_ from: [NSItemProvider], _ done: @escaping ([T]) -> Void) { (self.from, self.done, found, left) = (from, done, Array(repeating: nil, count: from.count), from.count) }
    func start() {
        for (i, p) in from.enumerated() {
            p.loadTransferable(type: T.self) { r in
                DispatchQueue.main.async { [self] in
                    if case .success(let v) = r { found[i] = v }
                    left -= 1
                    let all = found.compactMap { $0 }
                    if left == 0, !all.isEmpty { done(all) }
                }
            }
        }
    }
}

// MARK: Who has it, and who would take it

/// A modifier under the finger, and the finger's place as it has it.
@MainActor struct Reached {
    let box: Marked, at: CGPoint
    /// Of a list, that it is in.
    var row: RowBox? { sequence(first: box as Box, next: \.over).lazy.compactMap { $0 as? RowBox }.first { _ in true } }
}
extension HostView: DropPlaces, Springing {
    /// All the modifiers around what is under a point, from the inside out, through what scrolls.
    fileprivate func reached(_ p: CGPoint) -> [Reached] { levels(p).flatMap { $0.all } }
    /// The same, with the list that each of them is in, if it is the innermost that scrolls.
    private func levels(_ p: CGPoint) -> [(list: ListNode?, all: [Reached])] {
        var all: [(list: ListNode?, all: [Reached])] = [], on: (top: Box, view: UIView)? = (host.shown, self)
        while let (top, view) = on {
            on = nil
            let p = convert(p, to: view), list = (view as? HostingScrollView)?.node as? ListNode
            guard let b = top.hit(p) ?? list?.rows.first(where: { $0.frame.contains(p) && $0.carries != nil }) else { if let list { all.append((list, [])) }; break }
            func found(_ m: Marked) -> Reached? { m.canvas === b.canvas ? Reached(box: m, at: m.brought(p)) : nil }
            let up = sequence(first: b, next: \.over).compactMap { ($0 as? Marked).flatMap(found) }
            // A row that may go to another place is taken up wherever the finger is on it.
            let whole = up.contains { $0.box.name == "onDrag" } ? nil : sequence(first: b, next: \.over).lazy.compactMap { $0 as? RowBox }.first { _ in true }?.carries
            all.append((list, (whole.flatMap(found).map { [$0] } ?? []) + up))
            if let inner = ((b as? ScrollNode.ScrollBox)?.node as? ScrollNode)?.scroll as? HostingScrollView, let t = inner.top { on = (t, inner) }
        }
        return all.reversed()
    }
    /// A whole row of a list takes nothing, as on Apple's, unless something may be let go between its rows too.
    func dropPlaces(at p: CGPoint) -> [any DropPlace] {
        var own = Reorder.now?.place(convert(p, to: nil))
        func place(_ one: Reached) -> (any DropPlace)? {
            if one.box.name == "reorders", let r = own, r.placeID == one.box.node.map(ObjectIdentifier.init) { own = nil; return r }
            return one.box.name == "onDrop" && one.box.env.isEnabled && one.box.values.dropFirst(2).first as? Bool != false && (one.row?.wears(one.box) != true || one.row!.isOfInserts) ? Taker(one) : nil
        }
        // A list has all that no view in it takes: who is around it hears nothing of that, but for who sorts it.
        let sorts = own != nil, all: [any DropPlace] = levels(p).flatMap { l in l.all.compactMap(place) + (sorts ? [] : l.list.map { [$0.gap] } ?? []) }
        return (own.map { [$0] } ?? []) + all
    }
    /// What can be pressed there, if it opens for who carries something
    func spring(at p: CGPoint) -> Sprung? {
        var on: (top: Box, view: UIView)? = (host.shown, self), found: Sprung?
        while let (top, view) = on {
            on = nil
            guard let b = top.hit(convert(p, to: view)) else { break }
            if let one = sequence(first: b, next: \.over).lazy.compactMap({ $0 as? PressBox }).first(where: { _ in true }), let n = one.pressed {
                // One of a row of segments is as UIKit's are: theirs is a line higher.
                let chosen = one.env.told["inSegment"]?.first as? Bool, part = CGRect(x: one.frame.minX, y: one.frame.minY, width: one.frame.width, height: one.frame.height + 1)
                found = n.isOff || n.opensMenu || chosen == true || one.env.springLoadingBehavior != .enabled ? nil : Sprung(n, chosen != nil && one.canvas != nil ? .shade(one.canvas!.view, part) : .pressed { [weak n] in n?.press($0) }) { [weak n] in n?.fire() }
            }
            if let inner = ((b as? ScrollNode.ScrollBox)?.node as? ScrollNode)?.scroll as? HostingScrollView, let t = inner.top { on = (t, inner) }
        }
        return found
    }
    fileprivate func given(at p: CGPoint) -> Dragging? {
        let all = reached(p)
        guard let i = all.firstIndex(where: { one in one.box.name == "onDrag" && (one.box.values[0] as? Offer)?.collection.map { Reorder.home(all, $0) != nil } != false }), let g = Offer.has(all[i].box), let canvas = all[i].box.canvas, let gift = g.all(Array(all[i...])) else { return nil }
        let one = all[i]
        let d = Dragging(from: self), env = one.box.env, row = one.row, whole = row?.wears(one.box) == true ? row : nil
        d.items = gift.items.map { UIDragItem(itemProvider: $0) }
        // Of a list it is all of the row. It stays as it was when it was taken up, whatever becomes of it.
        let r = whole?.frame ?? one.box.frame
        func kept(_ f: (Pen) -> Void) -> DisplayList {
            let l = DisplayList()
            l.save()
            l.transform(CGAffineTransform(translationX: -r.minX, y: -r.minY))
            f(Pen(list: l, scale: env.displayScale))
            l.restore()
            return l
        }
        d.room = canvas.view.convert(r, to: nil)
        if let whole {
            // Its round corners go as it is taken up.
            let square = kept { whole.face($0, first: false, last: false, lined: false) }, round = whole.first || whole.last ? kept { whole.face($0, first: whole.first, last: whole.last, lined: false) } : nil
            d.picture = DragPicture(size: d.room.size) { list, _, off in
                guard let round, off < 1 else { return list.append(square) }
                for (l, share) in [(round, 1 - off), (square, off)] { list.layer(opacity: share); list.append(l); list.restore() }
            }
        } else {
            let all = kept { one.box.write($0) }, here = [CGAffineTransform(translationX: -r.minX, y: -r.minY)], path = one.box.shape(for: .dragPreview)?.copy(using: here)
            d.picture = DragPicture(size: d.room.size, shape: path) { list, _, _ in
                guard let path else { return list.append(all) }
                list.save()
                list.clip(.path(path))
                list.append(all)
                list.restore()
            }
        }
        if let own = g.preview { d.preview = { HostView.picture(of: own, env) } }
        if let whole, let list = whole.node as? ListNode {
            d.tell = { [weak list, key = whole.key] what in
                switch what { case .begins: list?.given = key; case .ended: if list?.given == key { list?.given = nil }; default: return }
                list?.scroll?.setNeedsDisplay()
            }
        }
        Offer.watched(d, gift.ids, Array(all[i...]))
        if let c = g.collection, let (k, says) = Reorder.home(all, c), let home = all[k].box.node { (d.localContext as? Luggage)?.reorders(d, Reorder(gift.ids, home, says)) }
        if let m = all.first(where: { $0.box.name == "contextMenu" && $0.box.env.isEnabled })?.box ?? row?.menu { d.menu = m.menuOpens(row) } else if let row, let open = (row.node as? ListNode)?.menuOpens(row) { d.menu = open }
        return d
    }
    /// A view of the app's that isn't on the screen.
    private static func picture(of own: any View, _ env: EnvironmentValues) -> DragPicture {
        let v = HostView(frame: .zero)
        v.host.still = true
        v.host.more = { $0 = env }
        v.host.show(own)
        let size = v.host.size(.unspecified)
        v.frame = CGRect(origin: .zero, size: size)
        v.layoutIfNeeded()
        return DragPicture(size: size) { list, scale, _ in v.layer.writeOwn(into: list, scale: scale) }
    }
}
extension Host {
    /// Its view hears a press that lasts, from when something in it can be taken up.
    func givesSome() {
        guard let v = view as? HostView, v.gestureRecognizers?.contains(where: { $0 is DragHold }) != true else { return }
        v.addGestureRecognizer(DragHold { [weak v] in v?.given(at: $0) })
    }
}
/// A view that takes some of what is let go over it.
private final class Taker: DropPlace {
    private let on: Reached, node: Node
    init(_ r: Reached) { (on, node) = (r, r.box.node!) }
    var placeID: ObjectIdentifier { ObjectIdentifier(node) }
    private var types: [UTType] { on.now.values[0] as! [UTType] }
    private var delegate: any DropDelegate { on.now.values[1] as! any DropDelegate }
    /// Something else comes upon those that may be reordered: where it is then is said with what is let go.
    private func comes(_ d: Dragging) { Reorder.comes(d, on.box.node) }
    private func info(_ d: Dragging) -> DropInfo { DropInfo(location: on.place(d), drag: d, size: on.box.frame.size) }
    /// What the views around it say of its drops, or hear of them
    private func around(_ name: String) -> [Reached] { sequence(first: on.now as Box, next: \.over).compactMap { b in (b as? Marked).flatMap { $0.name == name ? Reached(box: $0, at: .zero) : nil } } }
    /// Who says what may become of it is asked first, whatever there is to say.
    @discardableResult private func say(_ p: DropSession.Phase, _ d: Dragging) -> DropOperation? {
        let said = around("dropConfiguration").first.flatMap { one in (one.box.values[0] as? (DropSession) -> DropConfiguration)?(d.session(p, at: one.place(d), one.box.frame.size)).operation }
        for one in around("onDropSessionUpdated") { (one.box.values[0] as? (DropSession) -> Void)?(d.session(p, at: one.place(d), one.box.frame.size)) }
        return said
    }
    var asksAgain: Bool { true }
    func takes(_ d: Dragging) -> Bool { let i = info(d); return i.hasItemsConforming(to: types) && delegate.validateDrop(info: i) }
    func entered(_ d: Dragging) { delegate.dropEntered(info: info(d)); say(.entering, d) }
    func goes(_ d: Dragging) -> UIDropOperation {
        comes(d)
        let said = say(.active, d), own = delegate.dropUpdated(info: info(d))?.operation
        return (said ?? own ?? .copy).kit
    }
    func left(_ d: Dragging) { delegate.dropExited(info: info(d)); say(.exiting, d); Reorder.goes(d) }
    func gets(_ d: Dragging) {
        // A delegate isn't told that what it gets has left, and who only knows whether something is near is told first.
        if let near = delegate as? Simple { near.dropExited(info: info(d)) }
        _ = delegate.performDrop(info: info(d))
        Reorder.goes(d)
    }
    /// Who it came from hears first that it is over.
    func concludes(_ d: Dragging) {
        let then = d.tell
        d.tell = { [unowned d] what in
            then(what)
            if case .ended(let o) = what { self.say(.dataTransferCompleted, d); self.say(.ended(DropOperation(o)), d) }
        }
    }
    func refuses(_ d: Dragging) {
        (delegate as? Simple)?.dropExited(info: info(d))
        say(.ended(.cancel), d)
        Reorder.goes(d)
    }
}

/// It goes along as one of UIKit's, as it is where nothing is said of the surroundings.
extension Color: Transferable {
    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: UTType(importedAs: "com.apple.uikit.color"), exporting: { c in try await withCheckedThrowingContinuation { done in _ = UIColor(c).loadData(withTypeIdentifier: "com.apple.uikit.color") { d, e in done.resume(with: d.map { .success($0) } ?? .failure(e ?? CocoaError(.fileWriteUnknown))) } } }, importing: { Color(uiColor: try UIColor.object(withItemProviderData: $0, typeIdentifier: "com.apple.uikit.color")) })
    }
}

extension Image: Transferable {
    private static func bytes(_ i: Image, _ f: @escaping @Sendable (UIImage) -> Data?) async throws -> Data {
        try await MainActor.run { guard let d = ImageRenderer(content: i).uiImage.flatMap(f) else { throw CocoaError(.fileWriteUnknown) }; return d }
    }
    private static func read(_ d: Data) throws -> Image { guard let i = UIImage(data: d) else { throw CocoaError(.fileReadCorruptFile) }; return Image(uiImage: i) }
    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: .png, exporting: { try await bytes($0) { $0.pngData() } }, importing: { try read($0) })
        DataRepresentation(contentType: .jpeg, exporting: { try await bytes($0) { $0.jpegData(compressionQuality: 1) } }, importing: { try read($0) })
        DataRepresentation(importedContentType: .image) { try read($0) }
    }
}

extension Box {
    /// The shape that an app gives a view for when it is lifted, for a menu or to be taken along: of itself, or of what it is made of.
    func shape(for k: ContentShapeKinds) -> CGPath? {
        var at: Box? = self
        while let m = at as? Marked {
            if m.name == "contentShape", let kinds = m.values[0] as? ContentShapeKinds, kinds.contains(k), let s = m.values[1] as? any Shape { return s.path(in: m.frame).cgPath }
            at = m.own
        }
        return nil
    }
}
