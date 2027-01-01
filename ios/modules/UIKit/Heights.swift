import CoreGraphics

/// How high the rows of a section are. All are as high as is thought of a row, but for those that somebody has seen or measured:
/// only these are written down, so a hundred thousand rows cost what the few cost that were on the screen.
nonisolated struct Heights {
    private(set) var count: Int
    /// What is thought of a row that nobody measured.
    let each: CGFloat
    /// The measured ones in order: which, how high, and how much all before it are higher than thought.
    private var rows: [Int] = [], highs: [CGFloat] = [], more: [CGFloat] = []
    /// Of these, the ones that are as high as an app says it thinks, and not yet measured
    private var loose: Set<Int> = []
    /// From here on `more` is to be worked out again.
    private var old = 0
    init(_ n: Int, each e: CGFloat) { (count, each) = (n, e) }

    /// The first of the measured that isn't before `row`.
    private func place(_ row: Int) -> Int {
        var (a, b) = (0, rows.count)
        while a < b { let m = (a + b) / 2; if rows[m] < row { a = m + 1 } else { b = m } }
        return a
    }
    private mutating func sum() {
        guard old < rows.count else { return }
        for i in old..<rows.count { more[i] = i == 0 ? 0 : more[i - 1] + highs[i - 1] - each }
        old = rows.count
    }
    mutating func y(_ row: Int) -> CGFloat {
        sum()
        let i = place(row)
        return CGFloat(row) * each + (i < rows.count ? more[i] : i > 0 ? more[i - 1] + highs[i - 1] - each : 0)
    }
    var all: CGFloat { mutating get { y(count) } }
    func isSure(_ row: Int) -> Bool { let i = place(row); return i < rows.count && rows[i] == row && !loose.contains(row) }
    func high(_ row: Int) -> CGFloat { let i = place(row); return i < rows.count && rows[i] == row ? highs[i] : each }
    mutating func think(_ row: Int, _ h: CGFloat) { set(row, h); loose.insert(row) }
    /// It is to be measured again.
    mutating func doubt(_ row: Int) { if isSure(row) { loose.insert(row) } }
    mutating func doubt() { loose.formUnion(rows) }
    mutating func set(_ row: Int, _ h: CGFloat) {
        loose.remove(row)
        let i = place(row)
        if i < rows.count, rows[i] == row { if highs[i] != h { highs[i] = h; old = min(old, i + 1) } } else { rows.insert(row, at: i); highs.insert(h, at: i); more.insert(0, at: i); old = min(old, i) }
    }
    /// The row that is at `y`; the last one that is before it where there is none.
    mutating func row(at y: CGFloat) -> Int {
        guard count > 0 else { return 0 }
        sum()
        // The last measured one that begins before it, and then as many as fit
        var (a, b) = (0, rows.count)
        while a < b { let m = (a + b) / 2; if CGFloat(rows[m]) * each + more[m] <= y { a = m + 1 } else { b = m } }
        guard a > 0 else { return max(0, min(count - 1, each > 0 ? Int((y / each).rounded(.down)) : 0)) }
        let i = a - 1, end = CGFloat(rows[i]) * each + more[i] + highs[i]
        if y < end { return rows[i] }
        let next = rows[i] + 1 + (each > 0 ? Int(((y - end) / each).rounded(.down)) : 0)
        return min(count - 1, a < rows.count ? min(next, rows[a]) : next)
    }
    /// The same rows after some went, some came and some are elsewhere: `to` says where one is now.
    func moved(count n: Int, _ to: (Int) -> Int?) -> Heights {
        var h = Heights(n, each: each)
        let all = zip(rows, highs).compactMap { r, s in to(r).map { ($0, s) } }.sorted { $0.0 < $1.0 }
        (h.rows, h.highs, h.more) = (all.map(\.0), all.map(\.1), Array(repeating: 0, count: all.count))
        h.loose = Set(loose.compactMap(to))
        return h
    }
}
/// Where what was there is after some of it was taken out, some put in, and some moved.
nonisolated struct Shift {
    /// The places that are empty then, and those that are new, in order
    private let gone: [Int], new: [Int], moved: [Int: Int]
    init(gone g: [Int], new n: [Int], moved m: [Int: Int] = [:]) { (gone, new, moved) = ((g + m.keys).sorted(), (n + m.values).sorted(), m) }
    func to(_ i: Int) -> Int? {
        if let m = moved[i] { return m }
        var at = i
        for g in gone { if g == i { return nil }; if g > i { break }; at -= 1 }
        for n in new { if n > at { break }; at += 1 }
        return at
    }
    /// Where it was
    func from(_ i: Int) -> Int? {
        if let m = moved.first(where: { $0.value == i }) { return m.key }
        var at = i
        for n in new { if n == i { return nil }; if n > i { break }; at -= 1 }
        for g in gone { if g > at { break }; at += 1 }
        return at
    }
}
