@_spi(Modules) import Observation
@_spi(Modules) import UIKit

// A tree in a view of UIKit: it is asked again when something it read changes, and laid out when its view is.

@MainActor final class Host {
    private weak var own: UIView?
    /// Somebody may still hold a tree whose view is gone: nothing it does shows any more.
    var view: UIView { own ?? nowhere }
    let canvas: Board
    weak var controller: UIViewController?
    private(set) var root: RootNode!
    /// The fingers that are down, and those that lifted and may tap again.
    var fingers: [ObjectIdentifier: Touching] = [:], seconds: [ObjectIdentifier: Touching] = [:], held: [Touching] = []
    /// The view with the focus, when it isn't a field's.
    weak var focused: Node?
    private(set) var focusing: Focusing?
    func hears(_ r: Reader) -> FocusedValues? { let f = focusing ?? Focusing(); focusing = f; return f.add(r) }
    /// For one picture, in no window: its canvases are drawn all the same.
    var still = false
    /// How many bodies were asked for and boxes put, for whoever measures.
    var bodies = 0, puts = 0
    /// What changed together, and how it is to get there.
    private struct Batch { let how: Moving?; var nodes: [Node] }
    private var late: [Batch] = [], watching: [WeakNode] = [], unplaced_ = true, busy = false
    var isBusy: Bool { busy }
    private var last: (CGRect, CGRect, CGFloat?)?
    /// It hasn't been put anywhere yet, as a whole.
    private(set) var isNew = true
    /// The buttons that the app wants over the keys.
    private var keysRow: KeysRow?
    private var overKeys_: (at: Int, all: [Notes.Item])?
    var overKeys: UIView? { keysRow }
    /// What else its views see: a sheet can be dismissed.
    var more: (inout EnvironmentValues) -> Void = { _ in }
    /// In a sheet that lets something through, where grounds of the system are pieces of glass too.
    var onGlass = false

    init(_ view: UIView) { own = view; canvas = Board(view); root = RootNode(RootNode.self, nil, self, EnvironmentValues()) }

    func show(_ v: any View) { root.show(v, environment()); unplaced() }
    /// Whether its lists are being edited, where nobody else says so.
    private let editing: Binding<EditMode> = { let own = Cell(EditMode.inactive); return Binding(get: { own.value }, set: { own.value = $0 }) }()
    func environment() -> EnvironmentValues {
        var e = EnvironmentValues(traits: view.traitCollection)
        e.editMode = editing
        more(&e)
        if onGlass { e[told: "onGlass"] = [true] }
        return e
    }
    func traitsChanged() { root.show(nil, environment()) }
    func wait(_ n: Node) {
        let m = Moving.now
        if late.isEmpty { Self.lates.append(WeakHost(it: self)); _beforeItChanges = Self.parts }
        if let last = late.last, Moving.alike(last.how, m) { late[late.count - 1].nodes.append(n) } else { late.append(Batch(how: m, nodes: [n])) }
        view.setNeedsLayout()
    }
    private struct WeakHost { weak var it: Host? }
    /// Those in which something waits
    private static var lates: [WeakHost] = []
    private func isDone() { Self.lates.removeAll { $0.it == nil || $0.it === self }; if Self.lates.isEmpty { _beforeItChanges = nil } }
    private static let parts: () -> Void = { if Thread.isMainThread { MainActor.assumeIsolated { for one in lates { one.it?.part() } } } }
    /// Something is about to change in another way than what waits: that goes first, also where somebody who is told of the last change makes both.
    func part() {
        guard let last = late.last, !Moving.alike(last.how, Moving.now) else { return }
        if !busy { return pass() }
        guard acting else { return }
        let own = (motion, isStill, overrides, calm, scrolls, saying, changed), now = Moving.now
        acting = false
        Moving.now = nil
        let due = telling.filter { !$0.gone && !$0.isShown && appears($0) }
        while renew() { lays(); parted = true }
        missed += due.filter(\.gone)
        Moving.now = now
        acting = true
        (motion, isStill, overrides, calm, scrolls, saying, changed) = own
    }
    /// The app is told of something in the middle of a turn, and nothing is being made or laid out.
    private var acting = false
    /// Those whose turn to be told comes, and those among them that went before it did
    private var telling: [any Settling] = [], missed: [any Settling] = []
    /// That was done just now: who hears of it does before the next is made anew.
    private var parted = false
    private func acts(_ f: () -> Void) { let was = acting; acting = true; f(); acting = was }
    /// Counts what was changed in the tree: who went through all of it needn't again while nothing was.
    private(set) var changes = 0
    /// Something looks different, and is where it was.
    func redrawn() { changes += 1 }
    /// Who tells where something is that is being turned: once more with each picture.
    private var following: [WeakNode] = []
    func measures(_ n: Node) {
        if following.contains(where: { $0.node === n }) { return }
        following.append(WeakNode(node: n))
        if following.count == 1 { Frame.after(1 / 60) { [weak self] in self?.measuresAgain() } }
    }
    private func measuresAgain() {
        let all = following
        following = []
        Frame.atOnce { for one in all { if let n = one.node, !n.gone { (n as? any Settling)?.settle(self) } } }
    }
    func unplaced() { changes += 1; unplaced_ = true; if !busy { view.setNeedsLayout() } }
    /// Where a scroll view is told to go by a value, what is lazy in it says anew how long it is.
    func asksLengths(in v: UIScrollView) { for w in watching { if let a = w.node as? any Averaging, a.lazyBox?.canvas?.view === v { a.mean.asks = true } } }
    func watch(_ n: Node) { if !n.watched { n.watched = true; watching.append(WeakNode(node: n)) } }
    func count() { puts += 1 }
    /// Settles once more in this frame.
    func again() { once = true }
    private var once = false
    func focusMoved() { for one in watching { ((one.node as? any Told)?.toldValues.first as? Doing)?.look(self) } }

    /// Asks again those that something changed for, from the top down: all that changed in one way.
    @discardableResult func renew() -> Bool {
        guard !late.isEmpty else { return false }
        changes += 1
        (motion, isStill, overrides, calm, scrolls) = (late[0].how?.animation, late[0].how?.isStill == true, [:], [], late[0].how?.scrolls ?? ScrollSaid())
        (saying, changed) = (late[0].how?.said ?? Transaction(), [:])
        turn += 1
        var turns = 0, all: [Node] = []
        while !late[0].nodes.isEmpty, turns < 10_000 {
            turns += 1
            all = late[0].nodes
            late[0].nodes.remove(at: all.indices.min { all[$0].isBefore(all[$1]) }!).renew()
        }
        late.removeFirst()
        for i in late.indices { late[i].nodes.removeAll { $0.gone } }
        late.removeAll { $0.nodes.isEmpty }
        if late.isEmpty { isDone() }
        return true
    }

    // MARK: How it gets there
    /// Counts the times that something was changed, for boxes to know where they were before.
    private(set) var turn = 0
    /// How what has changed since the last frame changes.
    private(set) var motion: Animation?
    /// The keyboard comes or goes, and what it moves goes with it.
    var sways = false { didSet { if sways, busy { sway() } } }
    private func sway() { if sways, motion == nil { motion = .keys }; sways = false }
    private(set) var isStill = false
    /// What was said of scrolling with it
    private(set) var scrolls = ScrollSaid()
    /// What `animation` and `transaction` say for those under them, in this turn.
    private var overrides: [ObjectIdentifier: Animation?] = [:]
    /// Those under whom nothing is to move in this turn, and who said it
    private var calm: Set<ObjectIdentifier> = []
    func isStill(for n: Node) -> Bool { isStill || !calm.isEmpty && n.told { calm.contains(ObjectIdentifier($0)) ? true : nil } == true }
    var stirs: Bool { busy && (motion != nil || !overrides.isEmpty) }
    func motion(for n: Node) -> Animation? {
        guard busy else { return nil }
        if !overrides.isEmpty, let a = n.told({ overrides[ObjectIdentifier($0)] }) { return a }
        return motion
    }
    /// All that is said of this change, and what `transaction` makes of it for those under it
    private var saying = Transaction(), changed: [ObjectIdentifier: Transaction] = [:]
    func transaction(for n: Node) -> Transaction {
        guard busy else { return Transaction() }
        var t = (changed.isEmpty ? nil : n.told { changed[ObjectIdentifier($0)] }) ?? saying
        (t.animation, t.disablesAnimations) = (motion(for: n), isStill(for: n))
        return t
    }
    func moves(under n: Node, _ a: Animation?) { if busy, !isStill { overrides[ObjectIdentifier(n)] = .some(a) } }
    func change(under n: Node, _ f: (inout Transaction) -> Void) {
        guard busy else { return }
        var t = transaction(for: n)
        t.disablesAnimations = isStill
        let was = t.animation
        f(&t)
        for (isAway, end) in t.ends { Frame.after((isAway ? t.animation?.rests : t.animation?.lasts) ?? 0, end) }
        t.ends = []
        if !t.isPlain || !saying.isPlain { changed[ObjectIdentifier(n)] = t }
        if t.disablesAnimations { calm.insert(ObjectIdentifier(n)) }
        let now = t.disablesAnimations && !isStill ? nil : t.animation
        if now != was { overrides[ObjectIdentifier(n)] = .some(now) }
    }
    /// Nodes that have to be asked again for every picture.
    private var beating: [WeakNode] = [], beats: Timer?
    func beat(_ n: Node) {
        beating.append(WeakNode(node: n))
        guard beats == nil else { return }
        let t = Timer(timeInterval: 1 / 60, repeats: true) { _ in if Frame.stands == nil { Frame.beatsIfLate() } else { Frame.beat() } }
        beats = t
        Frame.beats { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.beating.isEmpty else { t.invalidate(); self?.beats = nil; return false }
                let all = self.beating
                self.beating = []
                for one in all { one.node?.changed() }
                return true
            }
        }
        RunLoop.main.add(t, forMode: .common)
    }
    /// Those that come in with something around them, which is to go once they have been in their place.
    private var arriving: [WeakNode] = []
    func settled(_ n: Node) { arriving.append(WeakNode(node: n)) }
    /// Views that are new under one that isn't, and those that are gone and still seen.
    private var entered: [Node] = [], flowing = false
    var leaving: [Leaving] = []
    /// Rows that come into sight aren't new to anybody.
    var isWaking = false
    func enters(_ n: Node, under up: Node) { if busy, !isWaking, up.born != turn { entered.append(n) } }
    func leave(_ l: Leaving, _ wait: Double) {
        leaving.append(l)
        flowing = true
        guard wait.isFinite else { return }
        Frame.after(wait) { [weak self, weak l] in
            guard let self, let l, let i = leaving.firstIndex(where: { $0 === l }) else { return }
            leaving.remove(at: i)
            l.node.end()
            view.setNeedsDisplay()
        }
    }
    /// Where the sources are, now and when all was last put in its place.
    private var matching: [WeakMatch] = [], places: [MatchName: (at: CGRect, canvas: Board)] = [:]
    private struct WeakMatch { weak var box: Matching? }
    func matches(_ b: Matching) { matching.append(WeakMatch(box: b)) }
    private func match(_ new: [Node]) {
        guard !matching.isEmpty || !places.isEmpty else { return }
        let all = matching.compactMap(\.box), was = places
        matching = []
        places = [:]
        for b in all where b.isSource { if let c = b.canvas { places[b.name] = (b.spot, c) } }
        for b in all where !b.isSource { if let at = places[b.name], at.canvas === b.canvas { b.follow(at.at) } }
        guard stirs else { return }
        // One that takes the place of another comes from there, and that one goes where the new one is.
        let fresh = Set(new.flatMap { n in var all: [ObjectIdentifier] = []; n.each { all.append(ObjectIdentifier($0)) }; return all })
        for b in all where b.isSource { if let n = b.node, fresh.contains(ObjectIdentifier(n)), let at = was[b.name], at.canvas === b.canvas { b.each(b.spot, at.at) { $0.before = $1 } } }
        for l in leaving {
            func visit(_ b: Box) {
                if let b = b as? Matching, let n = b.node, let at = places[b.name], at.canvas === b.canvas {
                    let a = motion(for: n)
                    b.each(b.spot, at.at) { one, r in let g = one.going ?? Going(one.spot); g.flow.go(to: r.animatableData, a); one.going = g }
                } else { for one in b.inside { visit(one) } }
            }
            for b in l.boxes { visit(b) }
        }
    }
    /// All is in its place: what is elsewhere than before is sent there, and what is new comes in.
    private func stir() {
        let new = entered
        entered = []
        var pour = Pouring()
        for l in leaving where !l.glasses.isEmpty { pour.gone += l.glasses; l.glasses = [] }
        for n in new where !n.gone {
            let a = n.up.flatMap { motion(for: $0) }
            for b in n.boxes where b.canvas != nil && b.coming == nil {
                for g in Pouring.glasses(b, a) where !pour.fresh.contains(where: { $0.box === g.box }) { pour.fresh.append(g) }
                let c = Coming(b.ways(goes: false, a), goes: false)
                if c.isMoving { b.coming = c; flowing = true }
            }
        }
        if !pour.fresh.isEmpty || !pour.gone.isEmpty { pour.go() }
        for l in leaving {
            for b in l.boxes {
                // It goes to where the other one will be.
                b.glasses { m in if let g = m.coming?.glass, let o = g.other, o.canvas === m.canvas { g.at = m.here(o.spot) } }
            }
        }
        if !arriving.isEmpty {
            let all = arriving, a = motion
            arriving = []
            Moving.now = Moving(a)
            for one in all { if let n = one.node, !n.gone { n.changed() } }
            Moving.now = nil
        }
        match(new)
        guard stirs || flowing else { return }
        flowing = flowing || stirs
        // `within`: the group around it that is on its way.
        func visit(_ b: Box, _ by: Node?, _ within: Box?) {
            guard b.canvas != nil else { return }
            let isGroup = (b as? Marked)?.name == "geometryGroup", group = isGroup && b.isElsewhere(self) ? b.node : nil
            b.moved(self, by: by, within: within)
            let by = by ?? group, within = isGroup && b.going != nil ? b : within
            for one in b.inside { visit(one, by, within) }
        }
        visit(shown, nil, nil)
    }
    /// The screens of stacks that have just come. Apple's hear that they came before they have their size: a first screen has none yet, and one that is pushed all of the phone.
    /// So a `scrollTo` said there to what is in a lazy stack of a first screen leads nowhere, and whoever reads sizes reads those.
    /// `isRead` once it has a place: whether somebody in it reads sizes.
    private struct Fresh { let screen: WeakNode, how: Early; var step = 0, isRead: Bool? }
    private var fresh: [Fresh] = []
    func begins(_ screen: Node, _ how: Early) { fresh.append(Fresh(screen: WeakNode(node: screen), how: how)) }
    private func at(_ n: Node) -> Fresh? { fresh.isEmpty ? nil : n.ups().lazy.compactMap { up in self.fresh.first { $0.screen.node === up } }.first }
    func early(_ n: Node) -> Early? { at(n).flatMap { $0.step == 0 ? $0.how : nil } }
    func isFresh(_ n: Node) -> Bool { early(n) == .first }
    /// Which room a screen has now: that of its beginning as long as somebody reads it, in one that is seen.
    func step(of screen: Node, _ isLarge: Bool) -> (how: Early, step: Int)? {
        guard let i = fresh.firstIndex(where: { $0.screen.node === screen }) else { return nil }
        if fresh[i].isRead == nil { fresh[i].isRead = view.window != nil && watching.contains { ($0.node is any Sizing || ($0.node as? any Settling)?.measures == true) && $0.node!.ups().contains { $0 === screen } } }
        if fresh[i].step == 1, isLarge || fresh[i].how == .pushed { fresh[i].step = 2 }
        return fresh[i].step == 2 || fresh[i].isRead == false ? nil : (fresh[i].how, fresh[i].step)
    }
    private func advance() {
        for i in fresh.indices.reversed() where fresh[i].screen.node.map(appears) ?? true {
            if fresh[i].step == 2 || fresh[i].isRead != true || fresh[i].screen.node == nil { fresh.remove(at: i) } else { fresh[i].step += 1; unplaced() }
        }
    }
    /// All that has to be done before a frame shows, again while something it does changes something else.
    func pass() { view.seen { go() }; if last != nil { isNew = false } }
    private func go() { if !busy { Frame.atOnce { goes() } } }
    private func goes() {
        busy = true
        defer { busy = false; (motion, overrides, calm, isStill, scrolls) = (nil, [:], [], false, ScrollSaid()); (saying, changed) = (Transaction(), [:]) }
        turn += 1
        sway()
        // A menu that is open says what has changed too.
        var changed = false
        for round in 0..<60 {
            if parted { (parted, changed) = (false, true) } else if renew() { changed = true }
            // Who asked for a change hears of other elements before they are laid out: the scroll view still stands where it did.
            if follows, round < 20, view.window != nil {
                // By then all is where it will be, as far as nothing is scrolled and no scroll view knows yet how long all has become.
                if laysAhead {
                    laysAhead = false
                    for one in watching { if let n = one.node as? any Lazy, !n.gone { n.begins() } }
                    isAhead = true
                    lays()
                    isAhead = false
                    unplaced_ = true
                }
                inWaves(watching.compactMap { ($0.node as? any Settling).flatMap { $0.acts && !$0.isTold && !$0.gone ? $0 : nil } }) { n in tellsAhead = true; acts { _ = n.hears() }; tellsAhead = false }
                if !late.isEmpty { continue }
            }
            lays()
            watching.removeAll { $0.node == nil || $0.node!.gone || !$0.node!.watched }
            let all = watching.compactMap { one in (one.node as? any Settling).map { (node: $0, acts: $0.acts || $0.isTold) } }
            // The rows that come into sight are made before anybody hears of how far it scrolled.
            for one in all where !one.acts && one.node is any Lazy && !one.node.gone { one.node.settle(self) }
            if unplaced_, round < 40 { rouses = true; continue }
            for one in all where !one.acts && !(one.node is any Lazy) && !one.node.measures && !one.node.gone { one.node.settle(self) }
            // How large they are is told from outside to inside, and of what stands beside each other the last first.
            // What is in a list, on a page or on a screen of a stack is in a tree of its own, and comes after all that isn't.
            let measured = all.reversed().filter { !$0.acts && $0.node.measures && !($0.node is any Lazy) }, deep = measured.map(\.node.inTrees)
            for k in Set(deep).sorted() { for (i, one) in measured.enumerated() where deep[i] == k && !one.node.gone { one.node.settle(self) } }
            let more = grown; grown = []
            for f in more { f() }
            // Who has just got a view has no place yet: whether it shows isn't known before that.
            let again = back; back = []
            if unplaced_, round < 40 { continue }
            for f in again { f() }
            let heard = !fresh.isEmpty
            var isHeard = true
            telling = all.compactMap { $0.acts && !$0.node.gone && !$0.node.isTold ? $0.node : nil }
            acts { isHeard = tell(telling, mayWait: round < 20) }
            telling = []
            if !missed.isEmpty { let all = missed; missed = []; acts { for n in all { n.misses() } } }
            if !isHeard { continue }
            acts { for one in all.reversed() where one.node.isTold && !one.node.gone { one.node.settle(self) } }
            rouses = false
            if heard { advance() }
            // Who came is told before who went.
            let left = went; went = []
            acts { for f in left { f() } }
            focusing?.settle(self)
            if once { once = false; continue }
            // What was made anew in between hears of it too.
            if parted, round < 50 { continue }
            if late.isEmpty, !unplaced_, changed, let menu = MenuReader.shown, menu.isIn(self) { changed = false; after.append { [weak menu] in menu?.again() } }
            if late.isEmpty, !unplaced_ { if after.isEmpty { draw(); return overKeysLook() }; let all = after; after = []; acts { for f in all { f() } } }
        }
        // Sizes that never come to rest are no reason to leave a canvas empty.
        draw()
    }
    /// All gets its place once before anybody is told, and then again.
    private(set) var isAhead = false
    /// Somebody is told of a change that no scroll view has gone along with yet: where they are to scroll to counts after that.
    private(set) var tellsAhead = false
    /// What has been made anew gets its place.
    private func lays() {
        let whole = view.bounds, i = safeInsets, keys = keysTop
        // Where the margins are more than there is, what is clear begins after the first of them and is nothing.
        let all = CGRect(x: whole.minX + i.left, y: whole.minY + i.top, width: max(0, whole.width - i.left - i.right), height: max(0, whole.height - i.top - i.bottom))
        // The keyboard takes from the room at the bottom; how far it would go without is kept for those who don't mind.
        let covered = keys.map { $0 < all.maxY } ?? false, safe = covered ? CGRect(x: all.minX, y: all.minY, width: all.width, height: max(0, keys! - all.minY)) : all, own = covered ? all.maxY : nil
        if unplaced_ || last.map({ $0 != (whole, safe, own) }) ?? true { unplaced_ = false; last = (whole, safe, own); place(whole, safe, own); if !isAhead { follow(); stir() } }
    }
    /// Those of lazy containers that are in sight again and say where they are, if they still are once all is in its place
    var back: [() -> Void] = []
    /// What scroll views say of how long all has become, once who asked for places has heard of them
    var grown: [() -> Void] = []
    /// Elements of a lazy container come or go before what is in sight of it.
    var follows = false
    /// And its elements get their places before anybody is told.
    var laysAhead = false
    /// The turn in which that was last so
    var others = -1
    private func follow() {
        guard follows else { return }
        follows = false
        for one in watching { if let n = one.node as? any Lazy, !n.gone { n.follow(self) } }
    }
    /// A lazy container scrolled, or its rows got their views, since anybody was told.
    var rouses = false
    private func inWaves(_ all: [any Settling], _ f: (any Settling) -> Void) {
        var waves: [[any Settling]] = [[]]
        for n in all { let w = Int(n.tells ? n.turns : n.wave); while waves.count <= w { waves.append([]) }; waves[w].append(n) }
        for wave in waves { for n in wave.reversed() where !n.gone { f(n) } }
    }
    /// Of what was made together, the last is told first; what is in a tree of its own was made after all that is around it.
    private func tell(_ all: [any Settling], mayWait: Bool) -> Bool {
        if all.isEmpty { return true }
        var waits = false
        func each(_ all: [any Settling]) {
            // Each tab is told by itself: what changed in all of them, the one made last first, before what came or went in any.
            if Trees.made > 0, case let trees = Set(all.map(\.tree)), trees.count > 1 {
                let own = trees.sorted { $1 != 0 && ($0 == 0 || $0 > $1) }.map { t in all.filter { $0.tree == t } }
                for some in own { inWaves(some) { $0.hears() } }
                // What the app makes of that is there before those who came hear it.
                if !late.isEmpty, mayWait { waits = true; return }
                for some in own { inWaves(some) { $0.settle(self) } }
            } else { inWaves(all) { $0.settle(self) } }
        }
        // The first screen of a stack was there before what lies over it from the beginning.
        func inOrder(_ all: [any Settling]) { if fresh.count > 1 { each(all.filter { isFresh($0) }); each(all.filter { !isFresh($0) }) } else { each(all) } }
        if view.window != nil {
            guard rouses else { inOrder(all); return !waits }
            // Rows that go out of sight hear it before new ones that come. Rows of a stack that come back hear it before those that go.
            func lazy(_ n: Node) -> Node? { n.ups().dropFirst().first { $0 is any Lazy } }
            var new: Set<ObjectIdentifier> = [], back: [any Settling] = [], gone: [any Settling] = [], others: [any Settling] = []
            for n in all where !n.isShown && n.born == turn { if let l = lazy(n) { new.insert(ObjectIdentifier(l)) } }
            for n in all {
                guard let l = lazy(n) else { others.append(n); continue }
                if n.isShown { if appears(n) { others.append(n) } else { gone.append(n) } }
                else if l is ListNode || new.contains(ObjectIdentifier(l)) || !appears(n) { others.append(n) }
                else { back.append(n) }
            }
            each(back); each(gone); inOrder(others)
            return true
        }
        // All goes: screens of their own before what is around them, and the rows of a list from the first on.
        var deep: [[any Settling]] = [[]]
        for n in all { var d = 0; for up in n.ups().dropFirst() where up.hosts { d += 1 }; while deep.count <= d { deep.append([]) }; deep[d].append(n) }
        for some in deep.reversed() {
            var rows: [(row: ObjectIdentifier?, all: [any Settling])] = []
            for n in some { let r = (n.ups().dropFirst().first { $0.hosts } as? ListNode)?.row(of: n)?.key; if let last = rows.last, last.row == r { rows[rows.count - 1].all.append(n) } else { rows.append((r, [n])) } }
            for one in rows { each(one.all) }
        }
        return true
    }
    /// The canvases that are to be drawn, once all is in its place.
    private var blank: [InkBox] = []
    func draws(_ b: InkBox) { changes += 1; blank.append(b); if !busy { view.setNeedsLayout() } }
    private func draw() { let all = blank; blank = []; blank += all.filter { !$0.draw(self) } }
    var regions = SafeAreaRegions.all
    /// Without a window there are no edges to keep clear of: who has left one stays as it was there, and nothing is told to the app.
    private var lastSafe: UIEdgeInsets?
    var safeInsets: UIEdgeInsets {
        guard regions.contains(.container) else { return .zero }
        if view.window != nil { lastSafe = view.safeAreaInsets }
        return lastSafe ?? view.safeAreaInsets
    }
    /// Where the keyboard begins, in this view.
    private var keysTop: CGFloat? {
        guard regions.contains(.keyboard), let w = view.window, w !== Keyboard.window, Keyboard.isThere else { return nil }
        return view.convert(CGPoint(x: 0, y: Keyboard.top(in: w)), from: w).y
    }
    /// Who has the focus in this tree has the buttons over the keys that the views on the screen want there; and it is brought into sight.
    private func overKeysLook() {
        guard let w = view.window, w !== Keyboard.window, let first = w.holder, let here = first as? UIView, here.isDescendant(of: view) else { keysRow = nil; return }
        if overKeys_?.at != changes { overKeys_ = (changes, Notes(keysOf: root).items) }
        let items = overKeys_!.all, had = keysRow
        if items.isEmpty { keysRow = nil } else { let r = keysRow ?? KeysRow(self); r.fill(items, root); keysRow = r }
        if had !== keysRow { first.reloadInputViews() }
        guard lastTop != keysTop || lastFocus !== first else { return }
        (lastTop, lastFocus) = (keysTop, first)
        // Of what is written in only the line of the caret.
        let caret = (here as? any UITextInput).flatMap { i in i.selectedTextRange.map { i.textInputView.convert(i.caretRect(for: $0.end), to: here) } } ?? here.bounds
        for v in sequence(first: here, next: \.superview) { if let s = v as? HostingScrollView, s.isScrollEnabled { s.scrollRectToVisible(here.convert(caret.insetBy(dx: 0, dy: -4), to: s), animated: false) }; if v === view { break } }
    }
    private var lastTop: CGFloat?
    private weak var lastFocus: UIResponder?
    /// The boxes as they were last put in their places. They stay until the next time, so that where something is can be asked while what heard of it already changes the tree.
    private var placed: Box?
    /// What is on the screen: a change shows once it is in its place.
    var shown: Box { placed ?? root.box }
    /// What a screen reader finds: nothing is read before it was put in its place.
    func read() -> [NSObject] {
        if placed == nil, !busy { view.layoutIfNeeded() }
        return far { shown.spoken() }.dotsLast
    }
    func far(_ words: () -> [NSObject]) -> [NSObject] {
        guard Asked.isOn, !busy else { return words() }
        Self.reads = true
        if !isFar, watching.contains(where: { $0.node is any Lazy && !($0.node is ListNode) }) { isFar = true; pass() }
        return words()
    }
    /// A test has read what is on the screen. From then on, for as long as the app runs, what is a page away gets its views too, and counts as if it showed.
    private(set) static var reads = false
    private var isFar = false
    var leads = false
    private func place(_ whole: CGRect, _ safe: CGRect, _ own: CGFloat?) {
        redrawn()
        canvas.start()
        placed = root.box
        let p = ProposedViewSize(safe.size), s = root.box.size(p)
        // Smaller or larger than its room, it is in the middle of it; in a cell at the side that one reads from.
        root.box.put(CGPoint(x: !leads ? safe.midX - s.width / 2 : view.effectiveUserInterfaceLayoutDirection == .rightToLeft ? safe.maxX - s.width : safe.minX, y: safe.midY - s.height / 2), p, Ground(canvas: canvas, whole: whole, safe: safe, own: own), by: nil)
        canvas.settle()
    }
    func size(_ p: ProposedViewSize) -> CGSize { while renew() {}; return root.box.size(p) }
    var rims: ViewSpacing { while renew() {}; return root.box.rims }
    /// What the bar at the top wants the hour and the battery to be written in, once something is under it.
    var hour: UIStatusBarStyle?
    func paint(into list: DisplayList, scale: CGFloat) {
        hour = nil
        kept.write(into: list, scale, seen: nil, self, view) { pen in gone(pen); shown.write(pen) }
    }
    let kept = Written()
    /// Those that go are under those that stay.
    func gone(_ pen: Pen) { for l in leaving where l.was(in: nil) { for one in l.boxes { one.write(pen) } } }

    /// What has nothing to show, an empty `ForEach` say, never appears.
    func appears(_ n: Node) -> Bool { !n.boxes.isEmpty && shows(n) }
    /// On the screen: its view is in a window, and if it is in a lazy stack, near what shows of it.
    func shows(_ n: Node) -> Bool { !n.gone && view.window != nil && !n.ups().contains { $0.folded || $0.mayHide && ($0 as? any Lazy)?.hides(n) ?? ($0 as? any Covers).map { $0.covers(n) && !$0.lingers(n) } ?? false } }
    /// Who is behind another tab or screen hears that after all who came. A page that is turned hears it first.
    func goesLast(_ n: Node) -> Bool { !n.gone && n.ups().contains { ($0 as? any Covers).map { $0.covers(n) && ($0 as? any Tabbed)?.hasRow != false } ?? false } }
    /// The room that `containerRelativeFrame` is part of.
    func room(for box: Box) -> CGSize {
        if let from = box.node { for n in from.ups() { if let s = n as? any Scrolls, let v = s.scroll, v.bounds.width > 0 { return v.bounds.inset(by: (v as? HostingScrollView)?.shown ?? v.adjustedContentInset).size } } }
        return view.bounds.inset(by: safeInsets).size
    }
    func end() { for l in leaving { l.node.end() }; leaving = []; root.end(); placed = nil }
    /// Something scrolled: those that ask where they are, or whether they are seen, look again.
    func scrolled() { guard !busy else { return }; view.setNeedsLayout() }
    private var went: [() -> Void] = []
    /// What one that goes says of it.
    func parts(_ f: @escaping () -> Void) { if busy { went.append(f) } else { f() } }
    private var after: [() -> Void] = []
    /// Once all that has changed is in its place.
    func settled(_ f: @escaping () -> Void) { if busy { after.append(f) } else { pass(); f() } }
}

/// The top of a tree. Several views at the top are one under the other.
final class RootNode: OneNode {
    private var view: any View = EmptyView()
    func show(_ v: (any View)?, _ env: EnvironmentValues) {
        if let v { view = v }
        self.env = env
        func open<V: View>(_ v: V) { kid = grow(kid, v, env, self) }
        open(view)
    }
    var box: Box { boxes[0] }
    override func makeBoxes() -> [Box] { let all = kid?.alone ?? []; return [all.count == 1 ? all[0] : Stack(.vertical, HorizontalAlignment.center.id, nil, all, self)] }
}

extension EnvironmentValues {
    init(traits t: UITraitCollection) {
        self.init()
        outside = t
        if let s = ColorScheme(t.userInterfaceStyle) { colorScheme = s }
        if let s = UserInterfaceSizeClass(t.horizontalSizeClass) { horizontalSizeClass = s }
        if let s = UserInterfaceSizeClass(t.verticalSizeClass) { verticalSizeClass = s }
        if let s = DynamicTypeSize(t.preferredContentSizeCategory) { dynamicTypeSize = s }
        if t.layoutDirection == .rightToLeft { layoutDirection = .rightToLeft }
        if t.accessibilityContrast == .high { _colorSchemeContrast = .increased }
        if t.legibilityWeight == .bold { legibilityWeight = .bold }
        if t.displayScale > 0 { displayScale = t.displayScale }
        if t.sceneCaptureState == .active { isSceneCaptured = true }
    }
}

// MARK: In UIKit

final class HostView: UIView, AskedHost {
    override var looksAtModels: Bool { false }
    private(set) lazy var host = Host(self)
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { host.paint(into: list, scale: scale) }
    override func setNeedsDisplay() { super.setNeedsDisplay(); host.kept.drop() }
    override func isOthers(_ d: CGPoint) -> Bool { host.drags(hypot(d.x, d.y)) }
    override var canBecomeFirstResponder: Bool { host.focused != nil }
    @discardableResult override func resignFirstResponder() -> Bool { let was = isFirstResponder, ok = super.resignFirstResponder(); if was, ok { host.focused = nil; setNeedsLayout() }; return ok }
    override func pressesBegan(_ p: Set<UIPress>, with e: UIPressesEvent?) { let rest = host.presses(p, .down); if !rest.isEmpty { super.pressesBegan(rest, with: e) } }
    override func pressesChanged(_ p: Set<UIPress>, with e: UIPressesEvent?) { let rest = host.presses(p, .repeat); if !rest.isEmpty { super.pressesChanged(rest, with: e) } }
    override func pressesEnded(_ p: Set<UIPress>, with e: UIPressesEvent?) { let rest = host.presses(p, .up); if !rest.isEmpty { super.pressesEnded(rest, with: e) } }
    override func canPerformAction(_ a: Selector, withSender s: Any?) -> Bool { host.can(a.name) ?? super.canPerformAction(a, withSender: s) }
    override func copy(_ s: Any?) { host.copies("copyable") }
    override func cut(_ s: Any?) { host.copies("cuttable") }
    override func paste(_ s: Any?) { host.pastes() }
    override func layoutSubviews() { super.layoutSubviews(); host.pass() }
    @objc(_performShortcutKeyCommand:) private func pressed(_ c: Any?) { if let c = c as? UIKeyCommand { host.press(c) } }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled, !isHidden, alpha >= 0.01, bounds.contains(p) else { return nil }
        return host.shown.under(p, self, event)
    }
    override var isMultipleTouchEnabled: Bool { get { true } set {} }
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { !host.keeps(g) && super.gestureRecognizerShouldBegin(g) }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { host.finger(t, self, host.shown) }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { host.finger(t, self, host.shown) }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { host.finger(t, self, host.shown) }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { host.finger(t, self, host.shown) }
    override var accessibilityElements: [Any]? { get { read() } set {} }
    /// A ground of the app's own that is under it, and heard with it
    weak var under: HostView?
    private func read() -> [NSObject] { (under?.host.read() ?? []) + host.read() }
    override var part: AskedPart? {
        guard Asked.isDeep else { return AskedPart(byPlace: true) }
        let b = host.shown, r = convert(bounds, to: nil), all = b.shell(r, read(), byPlace: true)
        guard let words = host.canvas.chosen?.told(by: b) else { return AskedPart(nil, [all], byPlace: true) }
        // Measured: two that are as large as a handle, and nowhere.
        var p = AskedPart(nil, [words, all])
        p.before = [0, 1].map { _ in b.shell(CGRect(x: 0, y: 0, width: 16.5, height: 16.5)) }
        return p
    }
    override func sizeThatFits(_ size: CGSize) -> CGSize { around(ProposedViewSize(size)) }
    /// What it shows and the margins around that, which the bars, the hour and the app's own make.
    private func around(_ p: ProposedViewSize) -> CGSize {
        let i = host.safeInsets, s = host.size(ProposedViewSize(width: p.width.map { max(0, $0 - i.left - i.right) }, height: p.height.map { max(0, $0 - i.top - i.bottom) }))
        return CGSize(width: whole(s.width + i.left + i.right), height: whole(s.height + i.top + i.bottom))
    }
    /// In whole pixels as Apple's makes them: by how many times a pixel goes into it, so that a third that the computer holds a hair too large, as it does those
    /// of 18.67 and of 35.33, is a pixel more.
    private func whole(_ v: CGFloat) -> CGFloat { let one = 1 / traitCollection.displayScale; return v.isFinite ? (v / one).rounded(.up) * one : v }
    override func takes(_ url: URL) -> Bool {
        var found = false
        func look(_ n: Node) { if let t = n as? any Told, t.toldName == "onOpenURL", let f = t.toldValues.first as? (URL) -> Void { found = true; f(url) }; n.kids.forEach(look) }
        look(host.root)
        return found
    }
    override var intrinsicContentSize: CGSize { around(.unspecified) }
    override func traitCollectionDidChange(_ old: UITraitCollection?) { super.traitCollectionDidChange(old); host.traitsChanged() }
    override func safeAreaInsetsDidChange() { super.safeAreaInsetsDidChange(); invalidateIntrinsicContentSize(); setNeedsLayout() }
    override func keyboardMoved() { super.keyboardMoved(); if Keyboard.sways, window != nil { host.sways = true }; setNeedsLayout() }
    override var inputAccessoryView: UIView? { host.overKeys }
    override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { host.pass() } else { host.traitsChanged(); setNeedsLayout() } }
}
public struct UIHostingControllerSizingOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let preferredContentSize = Self(rawValue: 1), intrinsicContentSize = Self(rawValue: 2) }
@MainActor open class UIHostingController<Content: View>: UIViewController {
    public var rootView: Content { didSet { if isViewLoaded { hostView.host.show(rootView) } } }
    public init(rootView: Content) { self.rootView = rootView; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { unready("a controller out of a nib") }
    /// For a class of an app's own that a storyboard makes: it says itself what it shows.
    public init?(coder: NSCoder, rootView: Content) { self.rootView = rootView; super.init(coder: coder) }
    private var hostView: HostView { loadViewIfNeeded(); return own }
    private lazy var own = HostView(frame: .zero)
    var tells: (inout EnvironmentValues) -> Void = { _ in } { didSet { if isViewLoaded { own.host.more = tells; own.host.traitsChanged() } } }
    open override func loadView() {
        own.host.controller = self
        // One for as long as it is here: what has it in its environment isn't laid out again for another.
        let goes = DismissAction { [weak self] in self?.presentingViewController?.dismiss(animated: true) }
        own.host.more = { [weak self] e in
            e.dismiss = goes
            e.isPresented = self?.presentingViewController != nil
            self?.tells(&e)
        }
        own.host.regions = safeAreaRegions
        own.backgroundColor = .systemBackground
        own.host.show(rootView)
        view = own
    }
    @_spi(Modules) open override func stands(onGlass: Bool, over ground: Bool) {
        super.stands(onGlass: onGlass, over: ground)
        own.backgroundColor = onGlass || ground ? nil : .systemBackground
        let seen = onGlass && !ground
        if own.host.onGlass != seen { own.host.onGlass = seen; own.host.traitsChanged() }
    }
    /// The scheme that its views want is that of the whole window, or of the sheet that they are in.
    private func scheme() {
        guard own.window != nil else { return }
        let said = own.host.said(["preferredColorScheme"])["preferredColorScheme"]?.first as? ColorScheme, want: UIUserInterfaceStyle = said == .dark ? .dark : said == .light ? .light : .unspecified, on: UIView = presentingViewController == nil && parent == nil ? own.window! : own
        if on.overrideUserInterfaceStyle != want, want != .unspecified || wanted { on.overrideUserInterfaceStyle = want; wanted = want != .unspecified }
    }
    private var wanted = false
    open override var prefersStatusBarHidden: Bool { (isViewLoaded ? own.host.statusBar.hidden : nil) ?? super.prefersStatusBarHidden }
    open override var prefersHomeIndicatorAutoHidden: Bool { (isViewLoaded ? own.host.said(["persistentSystemOverlays"])["persistentSystemOverlays"]?.first as? Visibility : nil).map { $0 == .hidden } ?? super.prefersHomeIndicatorAutoHidden }
    open override var preferredStatusBarStyle: UIStatusBarStyle { (isViewLoaded ? own.host.statusBar.style ?? own.host.hour : nil) ?? super.preferredStatusBarStyle }
    open func sizeThatFits(in size: CGSize) -> CGSize { hostView.sizeThatFits(size) }
    open override var keyCommands: [UIKeyCommand]? { let all = (super.keyCommands ?? []) + (isViewLoaded ? own.host.commands : []); return all.isEmpty ? nil : all }
    public var sizingOptions: UIHostingControllerSizingOptions = []
    public var _disableSafeArea: Bool { get { safeAreaRegions == [] } set { safeAreaRegions = newValue ? [] : .all } }
    public var safeAreaRegions = SafeAreaRegions.all { didSet { if isViewLoaded { own.host.regions = safeAreaRegions; own.host.unplaced() } } }
    open override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); scheme(); if sizingOptions.contains(.preferredContentSize) { let s = own.host.size(.unspecified); if s != preferredContentSize { preferredContentSize = s } } }
}
final class HostContent: UIView, UIContentView, LineStarts {
    /// Under the first words in it, as in a list
    var lineStart: CGFloat? {
        layoutIfNeeded()
        let turned = effectiveUserInterfaceLayoutDirection == .rightToLeft
        func look(_ b: Box) -> CGFloat? { b is TextBox || b is HostedBox ? turned ? bounds.width - b.frame.maxX : b.frame.minX : b.inside.lazy.compactMap(look).first { _ in true } }
        return look(host.shown)
    }
    private lazy var host = Host(self)
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { host.paint(into: list, scale: scale) }
    override func setNeedsDisplay() { super.setNeedsDisplay(); host.kept.drop() }
    var configuration: any UIContentConfiguration { didSet { show() } }
    init(_ c: any UIContentConfiguration) { configuration = c; super.init(frame: .zero); (host.regions, host.leads, preservesSuperviewLayoutMargins) = (.container, true, true); show() }
    required init?(coder: NSCoder) { unready() }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled, !isHidden, alpha >= 0.01, bounds.contains(p) else { return nil }
        return host.shown.under(p, self, event)
    }
    override var isMultipleTouchEnabled: Bool { get { true } set {} }
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { !host.keeps(g) && super.gestureRecognizerShouldBegin(g) }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { host.finger(t, self, host.shown) }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { host.finger(t, self, host.shown) }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { host.finger(t, self, host.shown) }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { host.finger(t, self, host.shown) }
    override var accessibilityElements: [Any]? { get { host.read() } set {} }
    override var part: AskedPart? { AskedPart(byPlace: true) }
    /// The margins of what it is in, and how high that is at least
    private var room: (margins: EdgeInsets, least: CGFloat) {
        let m = superview?.directionalLayoutMargins ?? NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8)
        return (EdgeInsets(m), superview?.superview is UITableViewCell ? 52 : 0)
    }
    private var was = EdgeInsets(), low: CGFloat = 0
    private func show() { (was, low) = room; host.show((configuration as! any Showing).shown(was, low)) }
    private func moved() { let now = room; if now.margins != was || now.least != low { show(); invalidateIntrinsicContentSize() } }
    override func didMoveToSuperview() { super.didMoveToSuperview(); moved() }
    override func layoutMarginsDidChange() { super.layoutMarginsDidChange(); moved() }
    override func layoutSubviews() { super.layoutSubviews(); host.pass() }
    override func sizeThatFits(_ size: CGSize) -> CGSize { host.size(ProposedViewSize(size)) }
    override var intrinsicContentSize: CGSize { host.size(.unspecified) }
    override func systemLayoutSizeFitting(_ s: CGSize, withHorizontalFittingPriority x: UILayoutPriority, verticalFittingPriority y: UILayoutPriority) -> CGSize { host.size(ProposedViewSize(width: x == .required ? s.width : nil, height: y == .required ? s.height : nil)) }
}
@MainActor protocol Showing { func shown(_ margins: EdgeInsets, _ least: CGFloat) -> any View }
extension UIHostingConfiguration: Showing {
    func shown(_ margins: EdgeInsets, _ low: CGFloat) -> any View {
        ZStack(alignment: .leading) { under.ignoresSafeArea(); content.padding(EdgeInsets(top: top ?? margins.top, leading: leading ?? margins.leading, bottom: bottom ?? margins.bottom, trailing: trailing ?? margins.trailing)).frame(minWidth: least.width, minHeight: least.height ?? low, alignment: .leading) }
    }
}

// MARK: What a view keeps, in its node

extension State: Kept__ {}
extension State: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { if let c = slot as? Cell<Value> { own = c } else { own = own.fresh; slot = own } } }
extension LateState: Kept__ {}
extension LateState: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { if let c = slot as? Cell<Value> { own = c } else { own = own.fresh; slot = own } } }
extension SceneStorage: Kept__ {}
extension SceneStorage: Installed {
    mutating func install(_ node: Node, _ slot: inout AnyObject?) {
        if let c = slot as? Cell<Value> { own = c; return }
        let name = "\(Value.self) \(key)"
        own = sceneKept[name] as? Cell<Value> ?? Cell(own.quiet)
        (slot, sceneKept[name]) = (own, own)
    }
}
extension FocusState: Kept__ {}
extension FocusState: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { if let c = slot as? FocusCell<Value> { own = c } else { own = FocusCell(own.now.quiet); slot = own }; own.home = node } }
extension AccessibilityFocusState: Kept__ {}
extension AccessibilityFocusState: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { if let c = slot as? Cell<Value> { own = c } else { own = Cell(own.quiet); slot = own } } }
extension GestureState: Kept__ {}
extension GestureState: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { if let c = slot as? Cell<Value> { own = c } else { own = Cell(own.quiet); slot = own } } }
extension Namespace: Kept__ {}
extension Namespace: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { if let c = slot as? Cell<ID> { id = c.quiet } else { slot = Cell(id) } } }
private final class Followed { let object: AnyObject, link: AnyCancellable; init(_ o: AnyObject, _ l: AnyCancellable) { (object, link) = (o, l) } }
@MainActor func follow<T: ObservableObject>(_ o: T, _ node: Node, _ slot: inout AnyObject?) { if (slot as? Followed)?.object !== o { slot = Followed(o, o.objectWillChange.sink { [weak node] _ in node?.changedFromAnywhere() }) } }
extension StateObject: Kept__ {}
extension StateObject: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { if let f = slot as? Followed { own = Box_(f.object as? ObjectType) } else { follow(wrappedValue, node, &slot) } } }
extension ObservedObject: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { follow(wrappedValue, node, &slot) } }
extension EnvironmentObject: Kept__ {}
extension EnvironmentObject: Installed, Asking {
    mutating func install(_ node: Node, _ slot: inout AnyObject?) { given = node.env[objectOf: ObjectType.self]; if let given { follow(given, node, &slot) } }
    func moved(_ old: EnvironmentValues, _ new: EnvironmentValues) -> Bool { old[objectOf: ObjectType.self] !== new[objectOf: ObjectType.self] }
}
extension Environment: Kept__ {}
extension Environment: Installed, Asking {
    mutating func install(_ node: Node, _ slot: inout AnyObject?) { given = node.env }
    func moved(_ old: EnvironmentValues, _ new: EnvironmentValues) -> Bool {
        if case .path(let p) = own { return !alike(old[keyPath: p], new[keyPath: p]) }
        return true
    }
}
extension ScaledMetric: Kept__ {}
extension ScaledMetric: Installed, Asking {
    mutating func install(_ node: Node, _ slot: inout AnyObject?) { given = node.env }
    func moved(_ old: EnvironmentValues, _ new: EnvironmentValues) -> Bool { old.dynamicTypeSize != new.dynamicTypeSize }
}
private final class Watch {
    let store: UserDefaults
    var link: (any NSObjectProtocol)?
    init(_ s: UserDefaults) { store = s }
    deinit { if let link { NotificationCenter.default.removeObserver(link) } }
}
extension AppStorage: Kept__ {}
extension AppStorage: Installed, Asking {
    mutating func install(_ node: Node, _ slot: inout AnyObject?) {
        given = node.env.told("defaultAppStorage")
        guard (slot as? Watch)?.store !== store else { return }
        let w = Watch(store), get = reader
        nonisolated(unsafe) var last = get()
        w.link = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { [weak node] _ in let now = get(); if !alike(last, now) { last = now; node?.changedFromAnywhere() } }
        slot = w
    }
    func moved(_ old: EnvironmentValues, _ new: EnvironmentValues) -> Bool { (old.told("defaultAppStorage") as UserDefaults?) !== (new.told("defaultAppStorage") as UserDefaults?) }
}
struct Handed<T>: @unchecked Sendable { let v: T; init(_ v: T) { self.v = v } }

// MARK: Where things are

extension GeometryProxy {
    @MainActor init(_ box: Box, _ safe: EdgeInsets = EdgeInsets()) { let size = box.frame.size; self.init(size: size, safeAreaInsets: safe, own: Spot(box: box)) }
    /// Where a view is. One that was kept for later goes on saying it, whatever the view was made of meanwhile.
    final class Spot: @unchecked Sendable {
        private weak var first: Box?
        private weak var node: Node?
        var asked = false
        @MainActor var box: Box? { if let first, first.canvas != nil { return first }; return node?.boxes.first { $0.canvas != nil } ?? first }
        @MainActor init(box: Box) { (first, node) = (box, box.node) }
        func same(_ s: Spot) -> Bool { first === s.first }
    }
}
extension Box {
    /// Its frame in a space: its own, the window's, or one that a view around it named.
    /// How far all is scrolled is no part of where something lies in it, nor is what adding and taking that away loses.
    func frame(in s: CoordinateSpace) -> CGRect { place(in: s).tidy(env.displayScale) }
    private func place(in s: CoordinateSpace) -> CGRect {
        switch s {
        case .local: return CGRect(origin: .zero, size: frame.size)
        case .global: return shown(frame)
        case .named(let n):
            if let m = named(s) {
                let d = m.toPixels, r = converted(to: m).offsetBy(dx: -d.width, dy: -d.height)
                return CGRect(x: abs(r.minX) < 1e-9 ? 0 : r.minX, y: abs(r.minY) < 1e-9 ? 0 : r.minY, width: r.width, height: r.height)
            }
            if n == AnyHashable("scrollView"), let r = scrolledRoom { return CGRect(x: -r.minX, y: -r.minY, width: frame.width, height: frame.height) }
            return frame(in: .global)
        }
    }
    /// The view around it that named a space so. What is around a list, the pages of a `TabView` or a stack of screens is of no use to who is in one: those are trees of their own.
    func named(_ s: CoordinateSpace) -> Box? {
        var at: Box? = self
        while let b = at {
            if let m = b as? Marked, m.name == "coordinateSpace", (m.values[0] as? NamedCoordinateSpace)?.own == s { return m }
            if b is RowBox || b is PageBox || b is ScreenBox || b.node is any Listing || b.node is any Tabbed { return nil }
            at = b.over
        }
        return nil
    }
    /// From where it begins to the whole px nearest to that on the screen, which is where a space begins that it names.
    private var toPixels: CGSize {
        let k = env.displayScale, p = isTurned(below: nil) ? frame.origin : shown(frame).origin
        guard k > 0, p.x.isFinite, p.y.isFinite else { return .zero }
        func way(_ v: CGFloat) -> CGFloat { (v * k + (v < 0 ? 0 : 1e-4)).rounded() / k - v }
        return CGSize(width: way(p.x), height: way(p.y))
    }
    /// Something around it is being turned or made larger, or goes elsewhere with what it is turned in.
    var isOnItsWay: Bool {
        var at: Box? = self, turned = false
        while let b = at { if b.bends, b !== self || b.coming?.bends == true { if b.isBending || b.coming?.bends == true { return true }; turned = true }; if turned, b.going?.flow.isMoving == true { return true }; at = b.over }
        return false
    }
    /// What the scroll view it is in shows, from where this box is.
    var scrolledRoom: CGRect? {
        guard let here = canvas?.view, let v = sequence(first: self, next: \.over).lazy.compactMap({ ($0 as? ScrollNode.ScrollBox)?.view }).first(where: { _ in true }) else { return nil }
        let r = v.bounds.inset(by: (v as? HostingScrollView)?.shown ?? v.contentInset)
        return (here === v ? r : v.convert(r, to: here)).offsetBy(dx: -frame.minX, dy: -frame.minY)
    }
    func converted(to other: Box) -> CGRect { converted(frame, to: other) }
    /// A part of its canvas, from where another box begins. What is turned on the way is all that holds it then.
    func converted(_ r: CGRect, to other: Box) -> CGRect {
        guard let a = canvas?.view, let b = other.canvas?.view else { return r }
        let end = meets(other)
        guard isTurned(below: end) || other.isTurned(below: end) else { return (a === b ? r : a.convert(r, to: b)).offsetBy(dx: -other.frame.minX, dy: -other.frame.minY) }
        return r.through { other.into(out($0, end), end) }.offsetBy(dx: -other.frame.minX, dy: -other.frame.minY)
    }
    /// A part of its canvas, or a place there, in the window.
    func shown(_ r: CGRect) -> CGRect {
        guard let canvas else { return r }
        return isTurned(below: nil) ? r.through { out($0, nil) } : canvas.view.convert(r, to: nil)
    }
    /// The nearest box that both are in, or one of them if the other is in it.
    private func meets(_ other: Box) -> Box? {
        if sequence(first: self, next: \.over).contains(where: { $0 === other }) { return other }
        let all = Set(sequence(first: other, next: \.over).map(ObjectIdentifier.init))
        return sequence(first: self, next: \.over).first { all.contains(ObjectIdentifier($0)) }
    }
    /// Whether a view around it, in `end`, is drawn larger, turned or moved with what is in it.
    private func isTurned(below end: Box?) -> Bool {
        guard self !== end else { return false }
        var b = over
        if coming?.bends == true { return true }
        while let one = b, one !== end { if one.bends { return true }; b = one.over }
        return false
    }
    /// No rectangle around it is one to somebody in what is turned.
    func isBent(below end: Box?) -> Bool { isTurned(below: end) }
    /// A place of its canvas on that of a view around it, or in the window, as all between them make it.
    private func out(_ p: CGPoint, _ end: Box?) -> CGPoint {
        guard self !== end else { return p }
        var p = p, here = canvas!.view, b = coming?.bends == true ? self : over, goes = false
        while let one = b, one !== end {
            if let c = one.canvas?.view, c !== here { p = here.convert(p, to: c); here = c }
            // What is turned is where it is now, and not where it goes.
            if let t = one === self ? one.coming.map({ CATransform3DMakeAffineTransform($0.way(one)) }) : one.bend { p = p.after(t); if !goes { goes = true; let d = one.ahead; p.x -= d.width; p.y -= d.height } }
            b = one.over
        }
        return here.convert(p, to: end?.canvas?.view)
    }
    /// How far it still has to go.
    private var ahead: CGSize { guard let r = going?.now else { return .zero }; return CGSize(width: spot.minX - r.minX, height: spot.minY - r.minY) }
    /// The way back.
    private func into(_ p: CGPoint, _ end: Box?) -> CGPoint {
        guard self !== end else { return p }
        var all: [Box] = [], b = over
        while let one = b, one !== end { if one.bends { all.append(one) }; b = one.over }
        var p = p, here = end?.canvas?.view
        for one in all.reversed() {
            guard let c = one.canvas?.view, let t = one.bend else { continue }
            if c !== here { p = c.convert(p, from: here); here = c }
            if one === all.first { let d = one.ahead; p.x += d.width; p.y += d.height }
            p = p.before(t) ?? p
        }
        return canvas!.view.convert(p, from: here)
    }
    /// Where a place in the window or on its canvas is in a space: as those between it and that space make it.
    func place(_ p: CGPoint, in s: CoordinateSpace) -> CGPoint {
        func own(_ b: Box, _ p: CGPoint) -> CGPoint { let p = b.brought(p); return CGPoint(x: p.x - b.frame.minX, y: p.y - b.frame.minY) }
        guard let canvas else { return p }
        switch s {
        case .local: return own(self, p)
        case .global: return canvas.view.convert(p, to: nil)
        case .named:
            if let m = named(s), let c = m.canvas { let q = own(m, c === canvas ? p : canvas.view.convert(p, to: c.view)), d = m.toPixels; return CGPoint(x: q.x - d.width, y: q.y - d.height) }
            // A name that nobody has given is the view itself, for a finger.
            let q = own(self, p)
            guard s == NamedCoordinateSpace.scrollView.own else { return q }
            let there = frame(in: s)
            return CGPoint(x: q.x + there.minX, y: q.y + there.minY)
        }
    }
}
extension CGRect {
    /// What holds its corners once they went through this.
    func through(_ f: (CGPoint) -> CGPoint) -> CGRect {
        let a = f(origin), b = f(CGPoint(x: maxX, y: minY)), c = f(CGPoint(x: minX, y: maxY)), d = f(CGPoint(x: maxX, y: maxY))
        let x = min(a.x, b.x, c.x, d.x), y = min(a.y, b.y, c.y, d.y)
        return CGRect(x: x, y: y, width: max(a.x, b.x, c.x, d.x) - x, height: max(a.y, b.y, c.y, d.y) - y)
    }
}

/// Hands a place in a view to those outside it, as a preference.
final class Anchors<A, Key: PreferenceKey>: Doing, Preferring {
    let source: Anchor<A>.Source, put: (inout Key.Value?, Anchor<A>) -> Void
    private weak var box: Box?
    nonisolated init(_ s: Anchor<A>.Source, _ f: @escaping (inout Key.Value?, Anchor<A>) -> Void) { (source, put) = (s, f) }
    override func began(after old: Doing?) { box = (old as? Anchors<A, Key>)?.box }
    override var key: ObjectIdentifier? { ObjectIdentifier(Key.self) }
    override func wrap(_ b: Box, _ n: Node) -> Box { let s = Said(b, n); box = s; return s }
    func change<K: PreferenceKey>(_ key: K.Type, _ now: K.Value?) -> K.Value? {
        guard K.self == Key.self, let box = box ?? node?.boxes.first, box.over != nil || box.canvas != nil else { return now }
        var v = now as! Key.Value?
        put(&v, Anchor(source: source, spot: GeometryProxy.Spot(box: box), at: box.frame(in: .global)))
        return v as! K.Value?
    }
}
