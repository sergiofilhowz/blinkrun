// Numbers that satisfy equations and bounds, those that matter most first: the simplex method, one priority after the other. What
// constraints say of the places of views comes to this (`Ties`).

/// So much of each unknown, and a number. The unknowns are in order.
nonisolated struct Sum {
    struct Part { var of: Int32, k: Double }
    private(set) var parts: [Part] = []
    var n = 0.0
    init(_ n: Double = 0) { self.n = n }
    init(_ v: Int32, _ k: Double = 1, _ n: Double = 0) { (parts, self.n) = (k == 0 ? [] : [Part(of: v, k: k)], n) }
    /// Less than this of something is nothing, and what rounding left.
    static let least = 1e-9
    mutating func add(_ v: Int32, _ k: Double) {
        if k == 0 { return }
        var i = parts.count
        while i > 0, parts[i - 1].of >= v { i -= 1 }
        if i < parts.count, parts[i].of == v { parts[i].k += k; if abs(parts[i].k) < Self.least { parts.remove(at: i) } } else { parts.insert(Part(of: v, k: k), at: i) }
    }
    mutating func add(_ s: Sum, times k: Double = 1) {
        n += s.n * k
        if s.parts.isEmpty || k == 0 { return }
        if parts.isEmpty { parts = s.parts; if k != 1 { for i in parts.indices { parts[i].k *= k } }; return }
        var out: [Part] = [], i = 0, j = 0
        let a = parts, b = s.parts
        out.reserveCapacity(a.count + b.count)
        while i < a.count, j < b.count {
            if a[i].of < b[j].of { out.append(a[i]); i += 1 }
            else if b[j].of < a[i].of { out.append(Part(of: b[j].of, k: b[j].k * k)); j += 1 }
            else { let both = a[i].k + b[j].k * k; if abs(both) >= Self.least { out.append(Part(of: a[i].of, k: both)) }; i += 1; j += 1 }
        }
        while i < a.count { out.append(a[i]); i += 1 }
        while j < b.count { out.append(Part(of: b[j].of, k: b[j].k * k)); j += 1 }
        parts = out
    }
    mutating func scale(_ k: Double) { n *= k; for i in parts.indices { parts[i].k *= k } }
    func share(of v: Int32) -> Double { for p in parts { if p.of >= v { return p.of == v ? p.k : 0 } }; return 0 }
    mutating func take(_ v: Int32) -> Double { for i in parts.indices where parts[i].of >= v { if parts[i].of > v { return 0 }; let k = parts[i].k; parts.remove(at: i); return k }; return 0 }
    mutating func drop(_ gone: [Bool]) { if parts.contains(where: { gone[Int($0.of)] }) { parts.removeAll { gone[Int($0.of)] } } }
}

/// The unknowns that have a row are known by the others, which stand at zero. A row is never below zero, unless its unknown may be.
nonisolated final class Simplex {
    private var rows: [(of: Int32, is: Sum)] = []
    /// By unknown: whether it may be below zero, the row it has, and whether it stays at zero for good.
    private var free: [Bool] = [], home: [Int32] = [], stays: [Bool] = [], isLength: [Bool] = []
    private var goal = Sum()
    /// What is missing of each that ought to be, in the order that they were said.
    private var missing: [Int32] = []
    private static let near = 1e-7

    func unknown(free f: Bool, length: Bool = false) -> Int32 { free.append(f); home.append(-1); stays.append(false); isLength.append(length); return Int32(free.count - 1) }
    func value(_ s: Sum) -> Double { s.parts.reduce(s.n) { let r = home[Int($1.of)]; return r < 0 ? $0 : $0 + $1.k * rows[Int(r)].is.n } }

    private func known(_ s: Sum) -> Sum {
        guard s.parts.contains(where: { home[Int($0.of)] >= 0 || stays[Int($0.of)] }) else { return s }
        var out = Sum(s.n)
        for p in s.parts { let r = home[Int(p.of)]; if r >= 0 { out.add(rows[Int(r)].is, times: p.k) } else if !stays[Int(p.of)] { out.add(p.of, p.k) } }
        return out
    }
    private func put(_ v: Int32, _ s: Sum) { home[Int(v)] = Int32(rows.count); rows.append((v, s)) }
    private func removeRow(_ i: Int) {
        home[Int(rows[i].of)] = -1
        let last = rows.removeLast()
        if i < rows.count { rows[i] = last; home[Int(last.of)] = Int32(i) }
    }
    /// From now on `v` is what this says, wherever it is.
    private func replace(_ v: Int32, _ s: Sum, but row: Int = -1) {
        for i in rows.indices where i != row { let k = rows[i].is.take(v); if k != 0 { rows[i].is.add(s, times: k) } }
        let k = goal.take(v)
        if k != 0 { goal.add(s, times: k) }
    }
    /// The unknown of a row goes to zero, and `v` gets its row.
    private func swap(_ i: Int, _ v: Int32) {
        var s = rows[i].is
        let k = s.take(v), was = rows[i].of
        s.add(was, -1)
        s.scale(-1 / k)
        (home[Int(was)], home[Int(v)]) = (-1, Int32(i))
        rows[i] = (v, s)
        replace(v, s, but: i)
    }
    /// How far `v` can go up (or down) until a row is at zero, and which.
    private func room(_ v: Int32, _ way: Double, but row: Int = -1) -> (far: Double, row: Int)? {
        var out: (far: Double, row: Int)?
        for i in rows.indices where i != row && !free[Int(rows[i].of)] {
            let k = rows[i].is.share(of: v) * way
            guard k < -Sum.least else { continue }
            let far = max(0, rows[i].is.n) / -k
            if out == nil || far < out!.far - 1e-12 || far < out!.far + 1e-12 && rows[i].of < rows[out!.row].of { out = (far, i) }
        }
        return out
    }
    /// Brings a row that is below zero to zero, with every other one where it may be.
    private func raise(_ v: Int32) -> Bool {
        for turn in 0..<10_000 {
            let i = Int(home[Int(v)]), s = rows[i].is
            if s.n >= -Self.near { return true }
            var best: Sum.Part?
            // What a bound leaves goes before how long something is.
            func counts(_ p: Sum.Part) -> Double { abs(p.k) + (isLength[Int(p.of)] ? 0 : 1e-9) }
            for p in s.parts where p.k > Sum.least || free[Int(p.of)] { if best == nil || turn < 200 && counts(p) > counts(best!) { best = p } }
            guard let best else { return false }
            let way: Double = best.k > 0 ? 1 : -1, own = -s.n / abs(best.k)
            if let other = room(best.of, way, but: i), other.far < own { swap(other.row, best.of) } else { swap(i, best.of); return true }
        }
        return false
    }
    /// Whether something is said of it already, besides what it is itself.
    private func isUsed(_ v: Int32) -> Bool { rows.contains { $0.is.share(of: v) != 0 } }
    /// Which unknown of an equation it is that the others say, `s` being zero. One that may be anything; or a length of which nothing
    /// was said yet, where it is not below zero with the others at zero: so `v.width <= 50` makes `v` as wide, and where its width had
    /// been spoken of before it stays as it is, which is nothing if nothing takes it from there.
    private func subject(_ s: Sum, _ most: Bool) -> Sum.Part? {
        var any: Sum.Part?
        for p in s.parts where free[Int(p.of)] { if !isUsed(p.of) { return p }; if any == nil { any = p } }
        if let any { return any }
        let way: Double = abs(s.n) < Sum.least ? (most ? 1 : -1) : s.n > 0 ? -1 : 1
        return s.parts.first { isLength[Int($0.of)] && $0.k * way > 0 && !isUsed($0.of) }
    }
    /// `s` is `more` less `less`, or zero: one unknown is known by the others then. `most`: it was said as something not above another.
    private func settle(_ s: Sum, most: Bool = false, more: Int32? = nil, less: Int32? = nil) -> Bool {
        guard let p = subject(s, most) else { return false }
        var s = s
        if let more { s.add(more, -1) }
        if let less { s.add(less, 1) }
        _ = s.take(p.of)
        s.scale(-1 / p.k)
        replace(p.of, s)
        put(p.of, s)
        return true
    }
    /// What has to be: this sum is zero, or not below it. False if that can't be.
    func require(_ s: Sum, equal: Bool, most: Bool = false) -> Bool {
        var s = known(s)
        if s.parts.isEmpty { return equal ? abs(s.n) < 1e-4 : s.n > -1e-4 }
        if equal {
            if settle(s) { return true }
            if s.n > 0 { s.scale(-1) }
        }
        let y = unknown(free: false)
        if !equal, settle(s, most: most, more: y) { return true }
        put(y, s)
        guard raise(y) else { removeRow(Int(home[Int(y)])); return false }
        if equal {
            if home[Int(y)] >= 0 { let i = Int(home[Int(y)]); if let p = rows[i].is.parts.first { swap(i, p.of) } else { removeRow(i); return true } }
            forget([y])
        }
        return true
    }
    private func forget(_ all: [Int32]) {
        for v in all { stays[Int(v)] = true }
        for i in rows.indices { rows[i].is.drop(stays) }
    }
    /// What ought to be, all with the same weight: as little as possible is missing of it. Nothing that comes later takes from it.
    func wish(_ all: [(is: Sum, equal: Bool, most: Bool)]) {
        goal = Sum()
        for one in all {
            var s = known(one.is)
            if s.parts.isEmpty || one.equal && all.count == 1 && settle(s) { continue }
            if one.equal {
                if s.n < 0 { s.scale(-1) }
                let more = unknown(free: false), less = unknown(free: false)
                s.add(less, 1)
                goal.add(s); goal.add(less, 1)
                put(more, s)
                missing += [more, less]
            } else {
                let y = unknown(free: false), less = unknown(free: false)
                missing.append(less)
                if settle(s, most: one.most, more: y, less: less) { goal.add(less, 1); continue }
                if s.n >= 0 { s.add(less, 1); goal.add(less, 1); put(y, s) } else { s.scale(-1); s.add(y, 1); goal.add(s); put(less, s) }
            }
        }
        lower()
    }
    /// Where more than one place would do, what was said last is kept, and what was said first gives way.
    func decide() {
        goal = Sum()
        for (i, v) in missing.enumerated() { goal.add(known(Sum(v)), times: Double(i + 1)) }
        if !goal.parts.isEmpty { lower() }
    }
    private func lower() {
        for turn in 0..<10_000 {
            var best: Sum.Part?
            for p in goal.parts where p.k < -Sum.least || free[Int(p.of)] { if best == nil || turn < 500 && abs(p.k) > abs(best!.k) { best = p } }
            guard let best, let row = room(best.of, best.k < 0 ? 1 : -1) else { break }
            swap(row.row, best.of)
        }
        forget(goal.parts.filter { !free[Int($0.of)] }.map(\.of))
        goal = Sum()
    }
}
