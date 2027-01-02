import Foundation

// How each kind of model makes its outputs of its inputs. What a kind does with its numbers is written in coremltools' format files.

protocol Runner: AnyObject { func run(_ given: [String: MLFeatureValue]) throws -> [String: MLFeatureValue] }

func numbers(_ v: MLFeatureValue) -> [Double] {
    switch v.own {
    case .int64(let n): [Double(n)]
    case .double(let n): [n]
    case .array(let a): a.doubles
    default: []
    }
}
func array(_ d: [Double], _ s: [Int]? = nil, _ t: MLMultiArrayDataType = .double) -> MLFeatureValue {
    let a = MLMultiArray(s ?? [d.count], t, zeros: false)
    for (i, v) in d.enumerated() { a.set(i, v) }
    return MLFeatureValue(multiArray: a)
}
extension MLFeatureDescription {
    /// Numbers in the form that an output has.
    func value(_ d: [Double]) -> MLFeatureValue {
        switch type {
        case .double: return MLFeatureValue(double: d.first ?? 0)
        case .int64: return MLFeatureValue(int64: Int64(d.first ?? 0))
        default:
            let s = multiArrayConstraint?.shape.map(\.intValue) ?? []
            return array(d, s.reduce(1, *) == d.count && !s.isEmpty ? s : nil, multiArrayConstraint?.dataType ?? .double)
        }
    }
}
extension MLModelDescription {
    /// The class with the highest number, and the numbers of all.
    func classes(_ labels: [AnyHashable], _ p: [Double]) -> [String: MLFeatureValue] {
        var out: [String: MLFeatureValue] = [:], best = 0
        for i in p.indices where p[i] > p[best] { best = i }
        if let n = predictedFeatureName, best < labels.count { out[n] = MLFeatureValue(label: labels[best]) }
        if let n = predictedProbabilitiesName { out[n] = MLFeatureValue(.dictionary(Dictionary(zip(labels, p.map { $0 as NSNumber }), uniquingKeysWith: { a, _ in a })), .dictionary) }
        return out
    }
}
extension MLFeatureValue { convenience init(label l: AnyHashable) { if let s = l.base as? String { self.init(string: s) } else { self.init(int64: whole(l) ?? 0) } } }

/// What goes in by one door and comes out by one.
class One: Runner {
    let d: MLModelDescription, from: String
    init(_ d: MLModelDescription) { (self.d, from) = (d, d.inputs.first?.name ?? "") }
    func run(_ g: [String: MLFeatureValue]) throws -> [String: MLFeatureValue] { guard let v = g[from] else { return [:] }; return try out(v) }
    func out(_ v: MLFeatureValue) throws -> [String: MLFeatureValue] { guard let o = d.outputs.first else { return [:] }; return [o.name: o.value(try make(numbers(v)))] }
    func make(_ x: [Double]) throws -> [Double] { x }
}
private func sized(_ x: [Double], _ n: Int) throws { if x.count != n { throw wrong(.generic, "The size of the input is \(x.count), and the model takes \(n).") } }
private func logistic(_ x: Double) -> Double { 1 / (1 + exp(-x)) }
private func probit(_ x: Double) -> Double { 0.5 * erfc(-x / 2.0.squareRoot()) }
func softmax(_ x: [Double]) -> [Double] { let m = x.max() ?? 0, e = x.map { exp($0 - m) }, s = e.reduce(0, +); return e.map { $0 / s } }
private func dot(_ a: [Double], _ b: [Double]) -> Double { var s = 0.0; for i in 0..<min(a.count, b.count) { s += a[i] * b[i] }; return s }

final class Identity: Runner {
    let d: MLModelDescription
    init(_ d: MLModelDescription) { self.d = d }
    func run(_ g: [String: MLFeatureValue]) -> [String: MLFeatureValue] { zip(d.inputs, d.outputs).reduce(into: [:]) { $0[$1.1.name] = g[$1.0.name] } }
}
/// One model after another: each finds what those before it made by its name.
final class Row: Runner {
    let d: MLModelDescription, all: [(Runner, MLModelDescription)]
    init(_ d: MLModelDescription, _ w: Wire, _ folder: URL, _ c: MLModelConfiguration) throws { self.d = d; all = try w.all(1).map { try runner($0.wire, folder, c) } }
    func run(_ g: [String: MLFeatureValue]) throws -> [String: MLFeatureValue] {
        var known = g
        for (one, d) in all { for (k, v) in try one.run(known) { known[k] = d.outputDescriptionsByName[k] == nil ? known[k] ?? v : v } }
        return d.outputs.reduce(into: [:]) { $0[$1.name] = known[$1.name] }
    }
}

// MARK: Lines

final class Linear: One {
    let weights: [[Double]], offset: [Double], way: Int
    init(_ d: MLModelDescription, _ w: Wire) { (weights, offset, way) = (w.all(1).map { $0.wire.doubles(1) }, w.doubles(2), w.int(3)); super.init(d) }
    override func make(_ x: [Double]) throws -> [Double] {
        try sized(x, weights.first?.count ?? 0)
        return weights.indices.map { let y = dot(weights[$0], x) + ($0 < offset.count ? offset[$0] : 0); return way == 1 ? logistic(y) : way == 2 ? probit(y) : y }
    }
}
final class LinearClasses: One {
    let weights: [[Double]], offset: [Double], isProbit: Bool, oneByOne: Bool, labels: [AnyHashable]
    init(_ d: MLModelDescription, _ w: Wire) { (weights, offset, isProbit, oneByOne, labels) = (w.all(1).map { $0.wire.doubles(1) }, w.doubles(2), w.int(3) == 1, w.int(4) == 1, w.labels(100, 101) ?? []); d.classLabels = listed(labels); super.init(d) }
    override func out(_ v: MLFeatureValue) throws -> [String: MLFeatureValue] {
        let x = numbers(v)
        try sized(x, weights.first?.count ?? 0)
        let y = weights.indices.map { dot(weights[$0], x) + ($0 < offset.count ? offset[$0] : 0) }, squash = isProbit ? probit : logistic
        // Two classes need one line: the first is what the second isn't.
        if y.count == 1 { let p = squash(y[0]); return d.classes(labels, [1 - p, p]) }
        guard !oneByOne else { let p = y.map(squash), s = p.reduce(0, +); return d.classes(labels, p.map { $0 / s }) }
        return d.classes(labels, softmax([0] + y))
    }
}

// MARK: Trees

final class Trees {
    private struct Node { var way = 0, feature = 0, value = 0.0, yes = 0, no = 0, missing = false, gives: [(Int, Double)] = [] }
    private var nodes: [Node] = [], roots: [Int] = []
    let base: [Double], size: Int
    init(_ w: Wire) {
        (size, base) = (max(1, w.int(2)), w.doubles(3))
        struct Name: Hashable { let tree: Int, node: Int }
        var at: [Name: Int] = [:], names: [Name] = []
        for f in w.all(1) {
            var n = Node(), tree = 0, id = 0
            f.wire.each { k, v in
                switch k {
                case 1: tree = v.int
                case 2: id = v.int
                case 3: n.way = v.int
                case 10: n.feature = v.int
                case 11: n.value = v.double
                case 12: n.yes = v.int
                case 13: n.no = v.int
                case 14: n.missing = v.isTrue
                case 20: n.gives.append((v.wire.int(1), v.wire.double(2)))
                default: break
                }
            }
            at[Name(tree: tree, node: id)] = nodes.count
            names.append(Name(tree: tree, node: id)); nodes.append(n)
        }
        var isChild = [Bool](repeating: false, count: nodes.count)
        for i in nodes.indices where nodes[i].way != 6 {
            nodes[i].yes = at[Name(tree: names[i].tree, node: nodes[i].yes)] ?? i; nodes[i].no = at[Name(tree: names[i].tree, node: nodes[i].no)] ?? i
            isChild[nodes[i].yes] = true; isChild[nodes[i].no] = true
        }
        roots = nodes.indices.filter { !isChild[$0] }
    }
    func run(_ x: [Double]) throws -> [Double] {
        var out = [Double](repeating: 0, count: size)
        for i in base.indices where i < size { out[i] = base[i] }
        for r in roots {
            var i = r
            while nodes[i].way != 6 {
                guard nodes[i].feature < x.count else { throw wrong(.generic, "The size of the input is \(x.count), and the model takes more.") }
                let v = x[nodes[i].feature], t = nodes[i].value
                let yes = v.isNaN ? nodes[i].missing : switch nodes[i].way { case 0: v <= t; case 1: v < t; case 2: v >= t; case 3: v > t; case 4: v == t; default: v != t }
                i = yes ? nodes[i].yes : nodes[i].no
            }
            for (k, v) in nodes[i].gives where k < size { out[k] += v }
        }
        return out
    }
}
/// 1: shares of one, 2: each by itself, 3: shares of one where the first class is the nought.
private func after(_ way: Int, _ y: [Double]) -> [Double] { way == 1 ? softmax(y) : way == 2 ? y.map(logistic) : way == 3 ? softmax([0] + y) : y }
final class Wood: One {
    let trees: Trees, way: Int
    init(_ d: MLModelDescription, _ w: Wire) { (trees, way) = (Trees(w[1]?.wire ?? w), w.int(2)); super.init(d) }
    override func make(_ x: [Double]) throws -> [Double] { after(way, try trees.run(x)) }
}
final class WoodClasses: One {
    let trees: Trees, way: Int, labels: [AnyHashable]
    init(_ d: MLModelDescription, _ w: Wire) { (trees, way, labels) = (Trees(w[1]?.wire ?? w), w.int(2), w.labels(100, 101) ?? []); d.classLabels = listed(labels); super.init(d) }
    override func out(_ v: MLFeatureValue) throws -> [String: MLFeatureValue] {
        let y = after(way, try trees.run(numbers(v)))
        return d.classes(labels, y.count == 1 && labels.count == 2 ? [1 - y[0], y[0]] : y)
    }
}

// MARK: Vectors that hold up a border

private final class Kernel {
    let way: Int, gamma: Double, c: Double, degree: Int, vectors: [[(Int, Double)]], squares: [Double]
    init(_ w: Wire, sparse: Int, dense: Int) {
        var (way, gamma, c, degree) = (1, 0.0, 0.0, 0)
        w[1]?.wire.each { n, f in
            way = n
            switch n { case 2: gamma = f.wire.double(1); case 3: (degree, c, gamma) = (f.wire.int(1), f.wire.double(2), f.wire.double(3)); case 4: (gamma, c) = (f.wire.double(1), f.wire.double(2)); default: break }
        }
        (self.way, self.gamma, self.c, self.degree) = (way, gamma, c, degree)
        vectors = if let s = w[sparse] { s.wire.all(1).map { $0.wire.all(1).map { ($0.wire.int(1) - 1, $0.wire.double(2)) } } } else { w[dense]?.wire.all(1).map { $0.wire.doubles(1).enumerated().map { ($0.offset, $0.element) } } ?? [] }
        squares = vectors.map { $0.reduce(0) { $0 + $1.1 * $1.1 } }
    }
    func all(_ x: [Double]) -> [Double] {
        let own = dot(x, x)
        return vectors.indices.map { i in
            var d = 0.0
            for (k, v) in vectors[i] where k < x.count { d += v * x[k] }
            return switch way { case 2: exp(-gamma * (own + squares[i] - 2 * d)); case 3: pow(gamma * d + c, Double(degree)); case 4: tanh(gamma * d + c); default: d }
        }
    }
}
final class Supported: One {
    private let kernel: Kernel, alpha: [Double], rho: Double
    init(_ d: MLModelDescription, _ w: Wire) { (kernel, alpha, rho) = (Kernel(w, sparse: 2, dense: 3), w[4]?.wire.doubles(1) ?? [], w.double(5)); super.init(d) }
    override func make(_ x: [Double]) -> [Double] { [dot(alpha, kernel.all(x)) - rho] }
}
final class SupportedClasses: One {
    private let kernel: Kernel, counts: [Int], alpha: [[Double]], rho: [Double], a: [Double], b: [Double], labels: [AnyHashable]
    init(_ d: MLModelDescription, _ w: Wire) {
        (kernel, counts, alpha, rho) = (Kernel(w, sparse: 3, dense: 4), w.ints(2), w.all(5).map { $0.wire.doubles(1) }, w.doubles(6))
        (a, b, labels) = (w.doubles(7), w.doubles(8), w.labels(100, 101) ?? [])
        d.classLabels = listed(labels)
        super.init(d)
    }
    /// Each class against each other, as libsvm's file has them: the class with the most votes, and shares where the file says how sure a vote is.
    override func out(_ v: MLFeatureValue) -> [String: MLFeatureValue] {
        let k = kernel.all(numbers(v)), n = counts.count
        var begin = [0], votes = [Double](repeating: 0, count: n), sure = [[Double]](repeating: [Double](repeating: 0, count: n), count: n), p = 0
        for c in counts { begin.append(begin.last! + c) }
        for i in 0..<n { for j in i + 1..<max(i + 1, n) {
            var y = -rho[p]
            for s in begin[i]..<begin[i + 1] { y += alpha[j - 1][s] * k[s] }
            for s in begin[j]..<begin[j + 1] { y += alpha[i][s] * k[s] }
            votes[y > 0 ? i : j] += 1
            if p < a.count { let q = min(max(logistic(-(a[p] * y + b[p])), 1e-7), 1 - 1e-7); (sure[i][j], sure[j][i]) = (q, 1 - q) }
            p += 1
        } }
        guard !a.isEmpty else { let all = votes.reduce(0, +); return d.classes(labels, votes.map { $0 / max(1, all) }) }
        return d.classes(labels, n == 2 ? [sure[0][1], sure[1][0]] : Self.shares(sure))
    }
    /// Shares that agree best with what every two say of each other (Wu, Lin and Weng, 2004, the second method).
    private static func shares(_ r: [[Double]]) -> [Double] {
        let n = r.count
        var p = [Double](repeating: 1 / Double(n), count: n), q = r
        for t in 0..<n { q[t][t] = 0; for j in 0..<n where j != t { q[t][t] += r[j][t] * r[j][t]; q[t][j] = -r[j][t] * r[t][j] } }
        for _ in 0..<max(100, n) {
            var qp = q.map { dot($0, p) }, all = dot(p, qp)
            if qp.allSatisfy({ abs($0 - all) < 0.005 / Double(n) }) { break }
            for t in 0..<n {
                let d = (all - qp[t]) / q[t][t]
                p[t] += d
                all = (all + d * (d * q[t][t] + 2 * qp[t])) / (1 + d) / (1 + d)
                for j in 0..<n { qp[j] = (qp[j] + d * q[t][j]) / (1 + d); p[j] /= 1 + d }
            }
        }
        return p
    }
}

// MARK: What makes other numbers of numbers

final class Columns: Runner {
    let d: MLModelDescription, all: [(String, Int)]
    init(_ d: MLModelDescription, _ w: Wire) { self.d = d; all = w.all(1).map { ($0.wire.text(1), max(1, $0.wire.int(2))) } }
    func run(_ g: [String: MLFeatureValue]) throws -> [String: MLFeatureValue] {
        var out: [Double] = []
        for (name, n) in all {
            guard let v = g[name] else { throw wrong(.featureType, "Feature \(name) is required but not specified.") }
            if v.type == .dictionary { var x = [Double](repeating: 0, count: n); for (k, one) in v.dictionaryValue { if let i = whole(k), i >= 0, i < n { x[Int(i)] = one.doubleValue } }; out += x; continue }
            let x = numbers(v)
            try sized(x, n)
            out += x
        }
        return d.outputs.first.map { [$0.name: $0.value(out)] } ?? [:]
    }
}
final class Places: One {
    let at: [AnyHashable: Int], n: Int
    init(_ d: MLModelDescription, _ w: Wire) { let all = w.labels(1, 2) ?? []; (at, n) = (Dictionary(zip(all, all.indices), uniquingKeysWith: { a, _ in a }), all.count); super.init(d) }
    override func out(_ v: MLFeatureValue) -> [String: MLFeatureValue] {
        var x = [Double](repeating: 0, count: n)
        for (k, one) in v.dictionaryValue { if let i = at[whole(k).map { AnyHashable($0) } ?? k] { x[i] = one.doubleValue } }
        guard let o = d.outputs.first else { return [:] }
        if o.type == .dictionary { return [o.name: MLFeatureValue(.dictionary(x.indices.reduce(into: [:]) { if x[$1] != 0 { $0[AnyHashable(Int64($1))] = x[$1] as NSNumber } }), .dictionary)] }
        return [o.name: o.value(x)]
    }
}
final class Hot: One {
    let at: [AnyHashable: Int], n: Int, sparse: Bool, ignores: Bool
    init(_ d: MLModelDescription, _ w: Wire) { let all = w.labels(1, 2) ?? []; (at, n, sparse, ignores) = (Dictionary(zip(all, all.indices), uniquingKeysWith: { a, _ in a }), all.count, w.isTrue(10), w.int(11) == 1); super.init(d) }
    override func out(_ v: MLFeatureValue) throws -> [String: MLFeatureValue] {
        guard let o = d.outputs.first else { return [:] }
        let key: AnyHashable = v.type == .string ? AnyHashable(v.stringValue) : AnyHashable(Int64(numbers(v).first ?? 0)), i = at[key]
        if i == nil, !ignores { throw wrong(.generic, "MLOneHotEncoder: unknown category \(v), expected one of {\((listed(at.keys.sorted { at[$0]! < at[$1]! }) as NSArray).description)}") }
        if sparse || o.type == .dictionary { return [o.name: MLFeatureValue(.dictionary(i.map { [AnyHashable(Int64($0)): 1] } ?? [:]), .dictionary)] }
        var x = [Double](repeating: 0, count: n)
        if let i { x[i] = 1 }
        return [o.name: o.value(x)]
    }
}
final class Scale: One {
    let shift: [Double], scale: [Double]
    init(_ d: MLModelDescription, _ w: Wire) { (shift, scale) = (w.doubles(1), w.doubles(2)); super.init(d) }
    override func make(_ x: [Double]) -> [Double] { x.indices.map { (x[$0] + (shift.count == 1 ? shift[0] : $0 < shift.count ? shift[$0] : 0)) * (scale.count == 1 ? scale[0] : $0 < scale.count ? scale[$0] : 1) } }
}
final class Mended: One {
    private let numbers: [Double], word: String?, missing: Double?, missingWord: String?
    init(_ d: MLModelDescription, _ w: Wire) {
        numbers = if let v = w[1] { [v.double] } else if let v = w[2] { [Double(v.int)] } else if let v = w[4] { v.wire.doubles(1) } else if let v = w[5] { v.wire.ints(1).map(Double.init) } else { [] }
        (word, missing, missingWord) = (w[3]?.text, w[11]?.double ?? w[12].map { Double($0.int) }, w[13]?.text)
        if w.has(6) || w.has(7) { unready("a model of CoreML's that puts something else into a dictionary") }
        super.init(d)
    }
    override func out(_ v: MLFeatureValue) throws -> [String: MLFeatureValue] {
        guard v.type == .string, let o = d.outputs.first else { return try super.out(v) }
        return [o.name: MLFeatureValue(string: v.stringValue == missingWord ?? "" ? word ?? "" : v.stringValue)]
    }
    override func make(_ x: [Double]) -> [Double] { x.indices.map { let v = x[$0], gone = missing.map { $0.isNaN ? v.isNaN : v == $0 } ?? v.isNaN; return gone ? numbers.count == 1 ? numbers[0] : $0 < numbers.count ? numbers[$0] : v : v } }
}
final class Norm: One {
    let way: Int
    init(_ d: MLModelDescription, _ w: Wire) { way = w.int(1); super.init(d) }
    override func make(_ x: [Double]) -> [Double] { let n = way == 0 ? x.max() ?? 0 : way == 1 ? x.reduce(0) { $0 + abs($1) } : dot(x, x).squareRoot(); return n == 0 ? x : x.map { $0 / n } }
}
final class Named: One {
    let to: [AnyHashable: AnyHashable], other: AnyHashable?
    init(_ d: MLModelDescription, _ w: Wire) {
        var to: [AnyHashable: AnyHashable] = [:]
        w[1]?.wire.all(1).forEach { to[$0.wire.text(1)] = Int64($0.wire.int(2)) }
        w[2]?.wire.all(1).forEach { to[Int64($0.wire.int(1))] = $0.wire.text(2) }
        (self.to, other) = (to, w[101].map { AnyHashable($0.text) } ?? w[102].map { AnyHashable(Int64($0.int)) })
        super.init(d)
    }
    override func out(_ v: MLFeatureValue) throws -> [String: MLFeatureValue] {
        guard let o = d.outputs.first else { return [:] }
        let key: AnyHashable = v.type == .string ? AnyHashable(v.stringValue) : AnyHashable(Int64(numbers(v).first ?? 0))
        guard let l = to[key] ?? other else { throw wrong(.generic, "The model doesn't know the category \(key.base).") }
        return [o.name: MLFeatureValue(label: l)]
    }
}
final class Picked: One {
    let at: [Int]
    init(_ d: MLModelDescription, _ w: Wire) { at = w.ints(1); super.init(d) }
    override func make(_ x: [Double]) throws -> [Double] { try at.map { guard $0 < x.count else { throw wrong(.generic, "The input has no number at \($0).") }; return x[$0] } }
}

// MARK: Neighbours

final class Neighbours: One {
    let samples: [[Float]], k: Int, labels: [AnyHashable], other: AnyHashable?, near: Bool
    init(_ d: MLModelDescription, _ w: Wire) {
        samples = w[1]?.wire.all(2).map { $0.wire.floats(1) } ?? []
        (k, labels, other, near) = (w[3]?.wire.int(1) ?? 5, w.labels(100, 101) ?? [], w[110].map { AnyHashable($0.text) } ?? w[111].map { AnyHashable(Int64($0.int)) }, w.has(210))
        d.classLabels = listed(labels)
        super.init(d)
    }
    override func out(_ v: MLFeatureValue) -> [String: MLFeatureValue] {
        let x = numbers(v).map { Float($0) }
        var all: [(far: Float, at: Int)] = []
        for (i, s) in samples.enumerated() { var far: Float = 0; for j in 0..<min(s.count, x.count) { let e = s[j] - x[j]; far += e * e }; all.append((far, i)) }
        all.sort { ($0.far, $0.at) < ($1.far, $1.at) }
        var order: [AnyHashable] = [], votes: [AnyHashable: Double] = [:]
        for l in labels where votes[l] == nil { votes[l] = 0; order.append(l) }
        for one in all.prefix(k) { votes[labels[one.at], default: 0] += self.near ? 1 / (Double(one.far) + 1e-6) : 1 }
        let sum = votes.values.reduce(0, +), near = all.prefix(k)
        // Apple's gives these too, though the model doesn't name them.
        let more: [String: MLFeatureValue] = ["_debugNearestDistances": MLFeatureValue(sequence: MLSequence(int64s: near.map { $0.far as NSNumber })), "_debugNearestFeatureIndices": MLFeatureValue(sequence: MLSequence(int64s: near.map { $0.at as NSNumber })),
            "_debugNearestLabels": MLFeatureValue(sequence: labels.first?.base is String ? MLSequence(strings: near.map { labels[$0.at].base as? String ?? "" }) : MLSequence(int64s: near.map { (whole(labels[$0.at]) ?? 0) as NSNumber }))]
        guard sum > 0 else { return more.merging(other.flatMap { l in d.predictedFeatureName.map { [$0: MLFeatureValue(label: l)] } } ?? [:]) { a, _ in a } }
        return d.classes(order, order.map { votes[$0]! / sum }).merging(more) { a, _ in a }
    }
}

// MARK: Boxes that cover each other

final class Boxes: Runner {
    let d: MLModelDescription, labels: [AnyHashable]?, names: [Int: String], perClass: Bool, overlap: Double, least: Double
    init(_ d: MLModelDescription, _ w: Wire) {
        self.d = d
        (labels, perClass, overlap, least) = (w.labels(100, 101), w[1]?.wire.isTrue(1) ?? false, w.double(110), w.double(111))
        names = [200, 201, 202, 203, 210, 211].reduce(into: [:]) { $0[$1] = w.text($1) }
        if let labels { d.classLabels = listed(labels) }
    }
    func run(_ g: [String: MLFeatureValue]) throws -> [String: MLFeatureValue] {
        guard let c = g[names[200]!]?.multiArrayValue, let b = g[names[201]!]?.multiArrayValue else { throw wrong(.featureType, "Feature \(names[200]!) is required but not specified.") }
        let n = b.count / 4, classes = n == 0 ? 0 : c.count / n, sure = c.doubles, box = b.doubles
        func number(_ k: Int, _ other: Double) -> Double { g[names[k]!].flatMap { numbers($0).first } ?? other }
        let (overlap, least) = (number(202, overlap), number(203, least))
        var all: [(Double, Int, Int)] = []
        for i in 0..<n { var best = 0; for k in 0..<classes where sure[i * classes + k] > sure[i * classes + best] { best = k }; if classes > 0, sure[i * classes + best] >= least { all.append((sure[i * classes + best], i, best)) } }
        all.sort { $0.0 > $1.0 }
        var kept: [(Double, Int, Int)] = []
        func share(_ a: Int, _ b: Int) -> Double {
            let (p, q) = (a * 4, b * 4), w = min(box[p] + box[p + 2] / 2, box[q] + box[q + 2] / 2) - max(box[p] - box[p + 2] / 2, box[q] - box[q + 2] / 2), h = min(box[p + 1] + box[p + 3] / 2, box[q + 1] + box[q + 3] / 2) - max(box[p + 1] - box[p + 3] / 2, box[q + 1] - box[q + 3] / 2)
            guard w > 0, h > 0 else { return 0 }
            return w * h / (box[p + 2] * box[p + 3] + box[q + 2] * box[q + 3] - w * h)
        }
        for one in all where !kept.contains(where: { (!perClass || $0.2 == one.2) && share($0.1, one.1) > overlap }) { kept.append(one) }
        func rows(_ name: String, _ a: [Double], _ wide: Int) -> (String, MLFeatureValue) { (name, array(kept.flatMap { k in (0..<wide).map { a[k.1 * wide + $0] } }, [kept.count, wide], d.outputDescriptionsByName[name]?.multiArrayConstraint?.dataType ?? .double)) }
        return Dictionary(uniqueKeysWithValues: [rows(names[210]!, sure, classes), rows(names[211]!, box, 4)])
    }
}

/// What carries out a model of a file, by its kind.
func runner(_ w: Wire, _ folder: URL, _ c: MLModelConfiguration) throws -> (Runner, MLModelDescription) {
    guard let about = w[2]?.wire else { throw wrong(.io, "The model has no description.") }
    let d = MLModelDescription(about, updatable: w.isTrue(10))
    var kind = 0, own = w
    w.each { if $0 >= 200 { (kind, own) = ($0, $1.wire) } }
    func inner(_ n: Int) -> Wire { own[n]?.wire ?? own }
    let made: Runner = switch kind {
    case 200, 201: try Row(d, inner(1), folder, c)
    case 202: try Row(d, own, folder, c)
    case 300: Linear(d, own)
    case 301: Supported(d, own)
    case 302: Wood(d, own)
    case 400: LinearClasses(d, own)
    case 401: SupportedClasses(d, own)
    case 402: WoodClasses(d, own)
    case 303, 403, 500: try Network(d, own, folder, c)
    case 404: Neighbours(d, own)
    case 600: Hot(d, own)
    case 601: Mended(d, own)
    case 602: Columns(d, own)
    case 603: Places(d, own)
    case 604: Scale(d, own)
    case 606: Named(d, own)
    case 607: Norm(d, own)
    case 609: Picked(d, own)
    case 610: Boxes(d, own)
    case 900: Identity(d)
    case 555: unready("a model of CoreML's that an app's own class works out")
    case 502: unready("a model of CoreML's that is a program (an ML Program, as coremltools writes them since iOS 15)")
    case 304: unready("a regressor of CoreML's that goes by Bayes and probit")
    case 501: unready("a model of CoreML's that recommends things")
    case 2000, 2001, 2004, 2005: unready("a model of CoreML's that knows words, which is made by Apple's own language models")
    case 2002: unready("a model of CoreML's that is taught on Vision's own look at pictures")
    case 2003, 2006: unready("a model of CoreML's that hears sounds")
    default: unready("a model of CoreML's of the kind \(kind)")
    }
    if d.classLabels == nil, let last = (made as? Row)?.all.last?.1 { d.classLabels = last.classLabels }
    return (made, d)
}
