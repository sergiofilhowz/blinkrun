import Foundation

// A network of layers, one after the other, on this machine's processor. What each layer does with its numbers is what
// coremltools' NeuralNetwork.proto says of it. The last three sizes of a blob are channels, rows and columns for layers that see pictures.

final class Blob {
    let shape: [Int], count: Int, p: UnsafeMutablePointer<Float>
    init(_ s: [Int]) { (shape, count) = (s, s.reduce(1, *)); p = .allocate(capacity: max(1, count)) }
    convenience init(_ s: [Int], all v: Float) { self.init(s); p.initialize(repeating: v, count: count) }
    convenience init(_ s: [Int], _ v: [Float]) { self.init(s); for i in 0..<min(count, v.count) { p[i] = v[i] } }
    deinit { p.deallocate() }
    /// The same numbers in another shape
    func shaped(_ s: [Int]) -> Blob { if s == shape { return self }; let b = Blob(s); b.p.update(from: p, count: min(count, b.count)); return b }
    func map(_ f: (Float) -> Float) -> Blob { let b = Blob(shape); for i in 0..<count { b.p[i] = f(p[i]) }; return b }
    /// How many pictures, and their channels, rows and columns
    var seen: (n: Int, c: Int, h: Int, w: Int) {
        let r = shape.count, w = r > 0 ? shape[r - 1] : 1, h = r > 1 ? shape[r - 2] : 1, c = r > 2 ? shape[r - 3] : 1
        return (count / max(1, w * h * c), c, h, w)
    }
    func picture(_ c: Int, _ h: Int, _ w: Int) -> [Int] { Array(shape.dropLast(3)) + [c, h, w] }
    /// What is before an axis, along it and after it
    func along(_ a: Int) -> (before: Int, n: Int, after: Int) { let a = a < 0 ? a + shape.count : a; return (shape[..<a].reduce(1, *), shape[a], shape[(a + 1)...].reduce(1, *)) }
    func moved(_ axes: [Int]) -> Blob {
        let b = Blob(axes.map { shape[$0] }), far = steps(shape), step = axes.map { far[$0] }, r = axes.count
        guard r > 0 else { return self }
        var i = [Int](repeating: 0, count: r), from = 0
        for k in 0..<b.count { b.p[k] = p[from]; var d = r - 1; while d >= 0 { i[d] += 1; from += step[d]; if i[d] < b.shape[d] { break }; from -= step[d] * b.shape[d]; i[d] = 0; d -= 1 } }
        return b
    }
}
/// Both in the shape that they have together: what is 1 in one of them is there again and again.
func together(_ a: Blob, _ b: Blob, _ f: (Float, Float) -> Float) -> Blob {
    if a.shape == b.shape { let o = Blob(a.shape); for i in 0..<o.count { o.p[i] = f(a.p[i], b.p[i]) }; return o }
    let r = max(a.shape.count, b.shape.count), s = [Int](repeating: 1, count: r - a.shape.count) + a.shape, t = [Int](repeating: 1, count: r - b.shape.count) + b.shape
    let o = Blob(zip(s, t).map { $0 == 1 ? $1 : $0 }), (x, y) = (steps(s), steps(t))
    let (sx, sy) = (s.indices.map { s[$0] == 1 ? 0 : x[$0] }, t.indices.map { t[$0] == 1 ? 0 : y[$0] })
    var i = [Int](repeating: 0, count: r), (at, bt) = (0, 0)
    for k in 0..<o.count {
        o.p[k] = f(a.p[at], b.p[bt])
        var d = r - 1
        while d >= 0 { i[d] += 1; at += sx[d]; bt += sy[d]; if i[d] < o.shape[d] { break }; at -= sx[d] * o.shape[d]; bt -= sy[d] * o.shape[d]; i[d] = 0; d -= 1 }
    }
    return o
}
/// Numbers of a layer: as they are, as halves, or as a few bits that stand for them, which are unpacked to halves.
func weights(_ w: Wire?, channels: Int = 1) -> [Float] {
    guard let w else { return [] }
    if let h = w[2]?.wire, h.count > 0 { return (0..<h.count / 2).map { Float(h.at.loadUnaligned(fromByteOffset: $0 * 2, as: Float16.self)) } }
    guard let q = w[40]?.wire, let raw = w[30]?.wire, raw.count > 0 else { if w.has(31) { unready("a network of CoreML's that counts in bytes") }; return w.floats(1) }
    let bits = max(1, q.int(1)), n = raw.count * 8 / bits
    func code(_ i: Int) -> Int {
        if bits == 8 { return Int(raw.at.load(fromByteOffset: i, as: UInt8.self)) }
        var v = 0
        for b in i * bits..<(i + 1) * bits { v = v << 1 | Int(raw.at.load(fromByteOffset: b >> 3, as: UInt8.self) >> UInt8(7 - b & 7)) & 1 }
        return v
    }
    if let table = q[102]?.wire.floats(1) { return (0..<n).map { let c = code($0); return c < table.count ? Float(Float16(table[c])) : 0 } }
    let scale = q[101]?.wire.floats(1) ?? [1], bias = q[101]?.wire.floats(2) ?? [0], each = max(1, n / max(1, max(scale.count, bias.count)))
    return (0..<n).map { let k = min($0 / each, max(scale.count, bias.count) - 1); return Float(Float16(Float(code($0)) * scale[scale.count == 1 ? 0 : k] + (bias.isEmpty ? 0 : bias[bias.count == 1 ? 0 : k]))) }
}
/// What bends a number, if it bends all in the same way.
private func bend(_ w: Wire?) -> (Float) -> Float {
    var way = 5, own = w
    w?.each { (way, own) = ($0, $1.wire) }
    let a = own?.float(1) ?? 0, b = own?.float(2) ?? 0
    return switch way {
    case 5: { a * $0 + b }
    case 10: { max(0, $0) }
    case 15: { $0 >= 0 ? $0 : a * $0 }
    case 20: { $0 >= a ? $0 : 0 }
    case 30: { tanhf($0) }
    case 31: { a * tanhf(b * $0) }
    case 40: { 1 / (1 + expf(-$0)) }
    case 41: { min(max(a * $0 + b, 0), 1) }
    case 50: { $0 >= 0 ? $0 : a * (expf($0) - 1) }
    case 60: { $0 / (1 + abs($0)) }
    case 70: { log1pf(expf($0)) }
    default: unready("the activation \(way) of a network of CoreML's")
    }
}
private func edges(_ w: Wire?) -> [(Int, Int)] { let e = w?.all(10).map { ($0.wire.int(1), $0.wire.int(2)) } ?? []; return e.count == 2 ? e : [(0, 0), (0, 0)] }

/// Where the numbers between are that a picture of another size has.
private func grid(_ x: Int, _ n: Int, _ way: Int) -> [Float] {
    let (a, b) = (Float(x), Float(n))
    return (0..<n).map { i in
        let k = Float(i)
        let v: Float = switch way {
        case 0: n == 1 ? 0 : k * (a - 1) / (b - 1)
        case 1: n == 1 ? (a - 1) / 2 : k * (a - 1) / (b - 1)
        case 2: n == 1 ? 0 : k * (a - a / b) / (b - 1)
        case 3: (k + 0.5) * max(1, a - 1) / b
        default: k * a / b + 0.5 * a / b - 0.5
        }
        return min(a - 1, max(0, v))
    }
}
private func resized(_ b: Blob, _ h: Int, _ w: Int, _ way: Int) -> Blob {
    let s = b.seen, o = Blob(b.picture(s.c, h, w)), (ys, xs) = (grid(s.h, h, way), grid(s.w, w, way))
    for k in 0..<s.n * s.c {
        let from = b.p + k * s.h * s.w, to = o.p + k * h * w
        for y in 0..<h {
            let a = Int(ys[y]), fy = ys[y] - Float(a), top = from + a * s.w, low = from + min(a + 1, s.h - 1) * s.w
            for x in 0..<w { let c = Int(xs[x]), fx = xs[x] - Float(c), d = min(c + 1, s.w - 1); to[y * w + x] = (top[c] * (1 - fx) + top[d] * fx) * (1 - fy) + (low[c] * (1 - fx) + low[d] * fx) * fy }
        }
    }
    return o
}

/// A window that goes over a picture: how large it is, how far each step goes, and what is free around the picture.
private struct Window {
    var kernel = [3, 3], stride = [1, 1], dilation = [1, 1], pads = [(0, 0), (0, 0)], same = false, heavyAbove = false, last = false
    /// How many steps there are along a side, and where the first begins
    func steps(_ n: Int, _ d: Int) -> (n: Int, from: Int) {
        let k = (kernel[d] - 1) * dilation[d] + 1, s = stride[d]
        if same { let o = (n + s - 1) / s, all = max(0, (o - 1) * s + k - n); return (o, heavyAbove ? all - all / 2 : all / 2) }
        let (a, b) = pads[d], room = n + a + b - k
        guard last else { return (max(0, room / s + 1), a) }
        var o = (room + s - 1) / s + 1
        if a > 0, (o - 1) * s >= n + a { o -= 1 }
        return (o, a)
    }
}
private func folded(_ b: Blob, _ o: Int, _ groups: Int, _ win: Window, _ w: UnsafePointer<Float>, _ bias: [Float]) -> Blob {
    let s = b.seen, (h, top) = win.steps(s.h, 0), (wide, left) = win.steps(s.w, 1), out = Blob(b.picture(o, h, wide)), plane = h * wide, each = s.c / groups, (kh, kw) = (win.kernel[0], win.kernel[1]), (sy, sx) = (win.stride[0], win.stride[1]), (dy, dx) = (win.dilation[0], win.dilation[1])
    for n in 0..<s.n { for c in 0..<o {
        let to = out.p + (n * o + c) * plane, g = c / (o / groups)
        to.initialize(repeating: c < bias.count ? bias[c] : 0, count: plane)
        let from = b.p + (n * s.c + g * each) * s.h * s.w, k = w + c * each * kh * kw
        // A window of one point takes four channels at once.
        if kh == 1, kw == 1, sy == 1, sx == 1, top == 0, left == 0 {
            var i = 0
            while i + 4 <= each { let (a, b, c, d) = (k[i], k[i + 1], k[i + 2], k[i + 3]), p = from + i * plane, q = p + plane, r = q + plane, t = r + plane; for x in 0..<plane { to[x] += a * p[x] + b * q[x] + c * r[x] + d * t[x] }; i += 4 }
            while i < each { let a = k[i], p = from + i * plane; for x in 0..<plane { to[x] += a * p[x] }; i += 1 }
            continue
        }
        for i in 0..<each { let p = from + i * s.h * s.w; for ky in 0..<kh { for kx in 0..<kw {
            let v = k[(i * kh + ky) * kw + kx]
            if v == 0 { continue }
            let off = kx * dx - left, x0 = off >= 0 ? 0 : (sx - 1 - off) / sx, x1 = s.w - 1 - off < 0 ? -1 : min(wide - 1, (s.w - 1 - off) / sx)
            if x1 < x0 { continue }
            for y in 0..<h {
                let fy = y * sy + ky * dy - top
                if fy < 0 || fy >= s.h { continue }
                let d = to + y * wide, f = p + fy * s.w + off
                if sx == 1 { for x in x0...x1 { d[x] += v * f[x] } } else { for x in x0...x1 { d[x] += v * f[x * sx] } }
            }
        } } }
    } }
    return out
}
/// The other way: each point of the small picture is spread out.
private func unfolded(_ b: Blob, _ o: Int, _ groups: Int, _ win: Window, _ size: [Int], _ w: UnsafePointer<Float>, _ bias: [Float]) -> Blob {
    let s = b.seen, (kh, kw) = (win.kernel[0], win.kernel[1]), full = [(s.h - 1) * win.stride[0] + (kh - 1) * win.dilation[0] + 1, (s.w - 1) * win.stride[1] + (kw - 1) * win.dilation[1] + 1]
    let want = size.count == 2 ? size : win.same ? [s.h * win.stride[0], s.w * win.stride[1]] : [full[0] - win.pads[0].0 - win.pads[0].1, full[1] - win.pads[1].0 - win.pads[1].1]
    let cut = (0..<2).map { d -> Int in let all = max(0, full[d] - want[d]); return win.same || size.count == 2 ? win.heavyAbove ? all - all / 2 : all / 2 : win.pads[d].0 }
    let out = Blob(b.picture(o, want[0], want[1])), plane = want[0] * want[1], (each, gives) = (s.c / groups, o / groups)
    for n in 0..<s.n {
        for c in 0..<o { (out.p + (n * o + c) * plane).initialize(repeating: c < bias.count ? bias[c] : 0, count: plane) }
        for i in 0..<s.c { let g = i / each, p = b.p + (n * s.c + i) * s.h * s.w; for c in 0..<gives {
            let to = out.p + (n * o + g * gives + c) * plane, k = w + (i * gives + c) * kh * kw
            for y in 0..<s.h { for ky in 0..<kh { let ty = y * win.stride[0] + ky * win.dilation[0] - cut[0]; if ty < 0 || ty >= want[0] { continue }; for x in 0..<s.w { let v = p[y * s.w + x]; for kx in 0..<kw { let tx = x * win.stride[1] + kx * win.dilation[1] - cut[1]; if tx >= 0, tx < want[1] { to[ty * want[1] + tx] += v * k[ky * kw + kx] } } } } }
        } }
    }
    return out
}
/// A mean is of what lies in the picture, whether the file asks for that (`avgPoolExcludePadding`) or not.
private func pooled(_ b: Blob, _ win: Window, _ way: Int) -> Blob {
    let s = b.seen, (h, top) = win.steps(s.h, 0), (w, left) = win.steps(s.w, 1), o = Blob(b.picture(s.c, h, w))
    for k in 0..<s.n * s.c {
        let from = b.p + k * s.h * s.w, to = o.p + k * h * w
        for y in 0..<h { let a = max(0, y * win.stride[0] - top), z = min(s.h, y * win.stride[0] - top + win.kernel[0]); for x in 0..<w {
            let c = max(0, x * win.stride[1] - left), d = min(s.w, x * win.stride[1] - left + win.kernel[1])
            var v: Float = way == 0 ? -.greatestFiniteMagnitude : 0
            for i in a..<max(a, z) { let row = from + i * s.w; for j in c..<max(c, d) { let e = row[j]; if way == 0 { if e > v { v = e } } else if way == 1 { v += e } else { v += e * e } } }
            to[y * w + x] = way == 0 ? v : way == 2 ? v.squareRoot() : v / Float(max(1, (z - a) * (d - c)))
        } }
    }
    return o
}
/// By a table: `o` rows that are as long as the input.
private func times(_ x: UnsafePointer<Float>, _ n: Int, _ w: UnsafePointer<Float>, _ o: Int, _ bias: [Float], _ to: UnsafeMutablePointer<Float>) {
    for r in 0..<o {
        let k = w + r * n
        var (a, b, c, d) = (Float(0), Float(0), Float(0), Float(0)), i = 0
        while i + 4 <= n { a += k[i] * x[i]; b += k[i + 1] * x[i + 1]; c += k[i + 2] * x[i + 2]; d += k[i + 3] * x[i + 3]; i += 4 }
        while i < n { a += k[i] * x[i]; i += 1 }
        to[r] = a + b + c + d + (r < bias.count ? bias[r] : 0)
    }
}
private func shares(_ b: Blob, _ axis: Int) -> Blob {
    let (before, n, after) = b.along(axis), o = Blob(b.shape)
    for i in 0..<before { for k in 0..<after {
        let at = i * n * after + k
        var top = -Float.greatestFiniteMagnitude, sum: Float = 0
        for j in 0..<n { top = max(top, b.p[at + j * after]) }
        for j in 0..<n { let e = expf(b.p[at + j * after] - top); o.p[at + j * after] = e; sum += e }
        for j in 0..<n { o.p[at + j * after] /= sum }
    } }
    return o
}
/// All along some axes made one: 0 sum, 1 mean, 2 product, 3 sum of logarithms, 4 of squares, 5 of sizes, 6 length, 7 most, 8 least, 9 where the most is, 10 logarithm of the sum of powers
private func reduced(_ b: Blob, _ axes: [Int], _ way: Int, keeps: Bool = true, _ e: Float = 0) -> Blob {
    let axes = Set(axes.map { $0 < 0 ? $0 + b.shape.count : $0 }), s = b.shape.indices.map { axes.contains($0) ? 1 : b.shape[$0] }, far = steps(s), step = s.indices.map { axes.contains($0) ? 0 : far[$0] }
    let o = Blob(s, all: way == 2 ? 1 : way == 7 || way == 9 ? -.greatestFiniteMagnitude : way == 8 ? .greatestFiniteMagnitude : 0), best = way == 9 ? Blob(s, all: 0) : o, n = Float(b.count / max(1, o.count)), only = axes.first ?? 0
    var i = [Int](repeating: 0, count: s.count), at = 0
    for k in 0..<b.count {
        let v = b.p[k]
        switch way {
        case 2: o.p[at] *= v
        case 3: o.p[at] += logf(v + e)
        case 4, 6: o.p[at] += v * v
        case 5: o.p[at] += abs(v)
        case 7: o.p[at] = max(o.p[at], v)
        case 8: o.p[at] = min(o.p[at], v)
        case 9: if v > o.p[at] { o.p[at] = v; best.p[at] = Float(i[only]) }
        case 10: o.p[at] += expf(v)
        default: o.p[at] += v
        }
        var d = s.count - 1
        while d >= 0 { i[d] += 1; at += step[d]; if i[d] < b.shape[d] { break }; at -= step[d] * b.shape[d]; i[d] = 0; d -= 1 }
    }
    let out = way == 1 ? o.map { $0 / n } : way == 6 ? o.map { $0.squareRoot() } : way == 10 ? o.map { logf($0) } : best
    if keeps { return out }
    let left = s.indices.filter { !axes.contains($0) }.map { s[$0] }
    return out.shaped(left.isEmpty ? [1] : left)
}
private func joined(_ all: [Blob], _ axis: Int) -> Blob {
    var s = all[0].shape
    let a = axis < 0 ? axis + s.count : axis
    s[a] = all.reduce(0) { $0 + $1.shape[a] }
    let o = Blob(s), rows = s[..<a].reduce(1, *)
    var at = 0
    for r in 0..<rows { for b in all { let n = b.count / max(1, rows); (o.p + at).update(from: b.p + r * n, count: n); at += n } }
    return o
}
private func cut(_ b: Blob, _ axis: Int, _ from: Int, _ n: Int, by step: Int = 1) -> Blob {
    let a = axis < 0 ? axis + b.shape.count : axis, (before, all, after) = b.along(a)
    var s = b.shape
    s[a] = n
    let o = Blob(s)
    for r in 0..<before { for k in 0..<n { (o.p + (r * n + k) * after).update(from: b.p + (r * all + from + k * step) * after, count: after) } }
    return o
}
/// The shape that is asked for: a nought keeps what is there, and -1 is what is left.
private func shape(_ want: [Int], _ b: Blob, zeros: Bool = false) -> [Int] {
    var s = want.enumerated().map { $1 == 0 && zeros && $0 < b.shape.count ? b.shape[$0] : $1 }
    if let i = s.firstIndex(of: -1) { s[i] = 1; s[i] = b.count / max(1, s.reduce(1, *)) }
    return s
}

final class Network: Runner {
    private struct Layer { let name: String, from: [String], to: [String], run: ([Blob]) throws -> [Blob] }
    private let d: MLModelDescription, layers: [Layer], before: [String: Wire], exact: Bool, flat: Bool, labels: [AnyHashable]?, sure: String
    private var last: [String: Int] = [:]
    init(_ d: MLModelDescription, _ w: Wire, _ folder: URL, _ c: MLModelConfiguration) throws {
        self.d = d
        (exact, flat, labels, sure) = (w.int(5) == 1, w.int(6) == 1, w.labels(100, 101), w.text(200))
        layers = w.all(1).map { Self.layer($0.wire) }
        before = w.all(2).reduce(into: [:]) { all, f in all[f.wire.text(1).isEmpty ? d.inputs.first { $0.type == .image }?.name ?? "" : f.wire.text(1)] = f.wire }
        for (i, l) in layers.enumerated() { for n in l.from { last[n] = i } }
        for o in d.outputs { last[o.name] = nil }
        if !sure.isEmpty { last[sure] = nil } else if let l = layers.last?.to.first { last[l] = nil }
        if let labels { d.classLabels = listed(labels) }
    }

    func run(_ g: [String: MLFeatureValue]) throws -> [String: MLFeatureValue] {
        var all: [String: Blob] = [:]
        for i in d.inputs { all[i.name] = try blob(g[i.name], i) }
        for (i, l) in layers.enumerated() {
            let made = try l.run(l.from.map { n in guard let b = all[n] else { throw wrong(.generic, "Blob \(n) of the layer \(l.name) isn't there.") }; return b })
            // What nobody needs any more doesn't stay.
            for n in l.from where last[n] == i { all[n] = nil }
            for (n, b) in zip(l.to, made) { all[n] = b }
        }
        var out: [String: MLFeatureValue] = [:]
        if let labels, let b = all[sure.isEmpty ? layers.last?.to.first ?? "" : sure] { out = d.classes(labels, (0..<b.count).map { Double(b.p[$0]) }) }
        // What the classes' shares were before they had names comes along.
        if labels != nil, d.predictedProbabilitiesName != nil, let n = sure.isEmpty ? layers.last?.to.first : sure, out[n] == nil, let b = all[n] { out[n] = array((0..<b.count).map { Double(b.p[$0]) }, b.shape, .double) }
        for o in d.outputs where out[o.name] == nil { if let b = all[o.name] { out[o.name] = value(b, o) } }
        return out
    }
    private func blob(_ v: MLFeatureValue?, _ i: MLFeatureDescription) throws -> Blob {
        guard let v, !v.isUndefined else { let s = i.multiArrayConstraint?.shape.map(\.intValue) ?? [1]; return Blob(exact ? s : five(s), all: 0) }
        if let b = v.imageBufferValue {
            let (w, h, row, p) = (CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b), CVPixelBufferGetBytesPerRow(b), CVPixelBufferGetBaseAddress(b)!), grey = CVPixelBufferGetPixelFormatType(b) == kCVPixelFormatType_OneComponent8
            let wire = before[i.name], scale = wire?[10]?.wire, mean = wire?[11]?.wire.floats(1), k = scale?.float(10, 1) ?? 1, o = Blob((flat ? [1] : [1, 1]) + [grey ? 1 : 3, h, w])
            // Where red, green and blue are in a point, in the order that the model has them
            let front = CVPixelBufferGetPixelFormatType(b) == kCVPixelFormatType_32ARGB, colours: [(at: Int, bias: Float)] = [(front ? 1 : 2, scale?.float(22) ?? 0), (front ? 2 : 1, scale?.float(21) ?? 0), (front ? 3 : 0, scale?.float(20) ?? 0)]
            let order = grey ? [(at: 0, bias: scale?.float(30) ?? 0)] : i.isBlueFirst ? colours.reversed() : colours
            for (c, one) in order.enumerated() { for y in 0..<h { let from = p.advanced(by: y * row).assumingMemoryBound(to: UInt8.self), to = o.p + (c * h + y) * w; for x in 0..<w { to[x] = Float(from[grey ? x : x * 4 + one.at]) * k + one.bias } } }
            if let mean, mean.count == o.count { for j in 0..<o.count { o.p[j] -= mean[j] } }
            return o
        }
        let x = numbers(v), s = v.multiArrayValue?.sizes ?? [1], o = Blob(exact ? s : five(s))
        for (j, n) in x.enumerated() { o.p[j] = Float(n) }
        return o
    }
    /// One size is channels, three are a picture.
    private func five(_ s: [Int]) -> [Int] { switch s.count { case 1: [1, 1, s[0], 1, 1]; case 2: [1, s[0], s[1], 1, 1]; case 5: s; default: [Int](repeating: 1, count: max(0, 5 - s.count)) + s } }
    private func value(_ b: Blob, _ o: MLFeatureDescription) -> MLFeatureValue {
        switch o.type {
        case .double: return MLFeatureValue(double: Double(b.p[0]))
        case .int64: return MLFeatureValue(int64: Int64(b.p[0]))
        case .image:
            let s = b.seen
            var made: CVPixelBuffer?
            _ = CVPixelBufferCreate(nil, s.w, s.h, s.c == 1 ? kCVPixelFormatType_OneComponent8 : kCVPixelFormatType_32BGRA, nil, &made)
            let p = CVPixelBufferGetBaseAddress(made!)!.assumingMemoryBound(to: UInt8.self), row = CVPixelBufferGetBytesPerRow(made!), plane = s.h * s.w
            func byte(_ f: Float) -> UInt8 { UInt8(max(0, min(255, f.rounded()))) }
            for y in 0..<s.h { for x in 0..<s.w {
                let i = y * s.w + x
                if s.c == 1 { p[y * row + x] = byte(b.p[i]); continue }
                let q = p + y * row + x * 4, blue = o.isBlueFirst
                (q[0], q[1], q[2], q[3]) = (byte(b.p[i + (blue ? 0 : 2 * plane)]), byte(b.p[i + plane]), byte(b.p[i + (blue ? 2 * plane : 0)]), 255)
            } }
            return MLFeatureValue(pixelBuffer: made!)
        default:
            let want = o.multiArrayConstraint?.shape.map(\.intValue) ?? [], t = o.multiArrayConstraint?.dataType ?? .float32
            var s = b.shape
            if want.reduce(1, *) == b.count, !want.isEmpty { s = want } else if !exact, s.count == 5, s[0] == 1, s[1] == 1 { s = s[3] == 1 && s[4] == 1 ? [s[2]] : Array(s[2...]) }
            let a = MLMultiArray(s, t, zeros: false)
            for i in 0..<b.count { a.set(i, Double(b.p[i])) }
            return MLFeatureValue(multiArray: a)
        }
    }

    // MARK: What each layer does

    private static func layer(_ l: Wire) -> Layer {
        let name = l.text(1), (from, to) = (l.texts(2), l.texts(3))
        var kind = 0, w = l
        l.each { if $0 >= 100 { (kind, w) = ($0, $1.wire) } }
        func one(_ f: @escaping (Blob) throws -> Blob) -> Layer { Layer(name: name, from: from, to: to) { [try f($0[0])] } }
        func two(_ f: @escaping (Float, Float) -> Float) -> Layer { Layer(name: name, from: from, to: to) { a in [a.count == 1 ? a[0].map { f($0, w.float(1)) } : a.dropFirst(2).reduce(together(a[0], a[1], f)) { together($0, $1, f) }] } }
        /// A question, whose second side may stand in the file
        func asks(_ field: Int, _ f: @escaping (Float, Float) -> Bool) -> Layer { let v = w.float(field); return Layer(name: name, from: from, to: to) { a in [a.count == 1 ? a[0].map { f($0, v) ? 1 : 0 } : together(a[0], a[1]) { f($0, $1) ? 1 : 0 }] } }
        func each(_ f: @escaping (Float) -> Float) -> Layer { one { $0.map(f) } }
        func pair(_ n: Int, _ other: [Int]) -> [Int] { let v = w.ints(n); return v.count == 2 ? v : other }

        switch kind {
        case 100:
            let o = w.int(1), groups = max(1, w.int(10)), back = w.isTrue(60), bias = w.isTrue(70) ? weights(w[91]?.wire) : [], k = weights(w[90]?.wire), size = w.ints(100)
            let win = Window(kernel: pair(20, [3, 3]), stride: pair(30, [1, 1]), dilation: pair(40, [1, 1]), pads: edges(w[50]?.wire[1]?.wire), same: w.has(51), heavyAbove: w[51]?.wire.int(1) == 1)
            return Layer(name: name, from: from, to: to) { a in
                if a.count == 2 { return [folded(a[0], a[1].shape[0], groups, win, a[1].p, bias)] }
                return [k.withUnsafeBufferPointer { back ? unfolded(a[0], o, groups, win, size, $0.baseAddress!, bias) : folded(a[0], o, groups, win, $0.baseAddress!, bias) }]
            }
        case 120:
            let way = w.int(1), all = w.isTrue(60), more = w[32]?.wire.ints(10) ?? []
            let win = Window(kernel: pair(10, [3, 3]), stride: pair(20, [1, 1]), pads: w.has(32) ? more.count == 2 ? [(more[0], more[0]), (more[1], more[1])] : [(0, 0), (0, 0)] : edges(w[30]?.wire[1]?.wire), same: w.has(31), heavyAbove: w[31]?.wire.int(1) == 1, last: w.has(32))
            return one { b in all ? pooled(b, Window(kernel: [b.seen.h, b.seen.w]), way) : pooled(b, win, way) }
        case 130:
            // Two kinds have numbers for each channel.
            if let p = w[25] ?? w[71] {
                let a = weights(p.wire[1]?.wire), b = weights(p.wire[2]?.wire), soft = w.has(71)
                return one { x in
                    let s = x.seen, o = Blob(x.shape), plane = s.h * s.w
                    for i in 0..<x.count { let c = i / plane % s.c, v = x.p[i], k = a[a.count == 1 ? 0 : c]; o.p[i] = soft ? k * log1pf(expf(b[b.count == 1 ? 0 : c] * v)) : v >= 0 ? v : k * v }
                    return o
                }
            }
            return each(bend(w))
        case 140:
            let (n, o) = (w.int(1), w.int(2)), k = weights(w[20]?.wire, channels: o), bias = w.isTrue(10) ? weights(w[21]?.wire) : []
            return one { b in
                let rows = b.count / max(1, n), r = b.shape.count, out = Blob(r == 4 ? [b.shape[0], o, 1, 1] : r == 5 ? [b.shape[0], b.shape[1], o, 1, 1] : Array(b.shape.dropLast()) + [o])
                guard rows * n == b.count, out.count == rows * o else { throw wrong(.generic, "The layer \(name) takes \(n) numbers, and not \(b.count).") }
                k.withUnsafeBufferPointer { for i in 0..<rows { times(b.p + i * n, n, $0.baseAddress!, o, bias, out.p + i * o) } }
                return out
            }
        case 150, 1040:
            let (n, o) = (w.int(1), w.int(2)), k = weights(w[20]?.wire), bias = w.isTrue(kind == 150 ? 10 : 3) ? weights(w[21]?.wire) : []
            return one { b in
                let out = Blob(kind == 150 ? Array(b.shape.dropLast(3)) + [o, 1, 1] : Array(b.shape.dropLast()) + [o])
                for i in 0..<b.count { let c = Int(b.p[i]); for j in 0..<o { out.p[i * o + j] = (c >= 0 && c < n ? k[j * n + c] : 0) + (j < bias.count ? bias[j] : 0) } }
                return out
            }
        case 160:
            let g = weights(w[15]?.wire), e = weights(w[16]?.wire), mean = weights(w[17]?.wire), wide = weights(w[18]?.wire), small = w.float(10, 1e-5), own = w.isTrue(5) || w.isTrue(6)
            return one { b in
                let s = b.seen, plane = s.h * s.w, o = Blob(b.shape)
                for k in 0..<s.n * s.c {
                    let c = k % s.c, p = b.p + k * plane, q = o.p + k * plane
                    var (m, v) = (c < mean.count ? mean[c] : 0, c < wide.count ? wide[c] : 1)
                    if own { m = 0; v = 0; for i in 0..<plane { m += p[i] }; m /= Float(plane); for i in 0..<plane { v += (p[i] - m) * (p[i] - m) }; v /= Float(plane) }
                    let a = (c < g.count ? g[c] : 1) / (v + small).squareRoot(), d = (c < e.count ? e[c] : 0) - m * a
                    for i in 0..<plane { q[i] = p[i] * a + d }
                }
                return o
            }
        case 165, 170:
            let across = kind == 170 || w.isTrue(1), by = w.isTrue(2), small = w.float(kind == 165 ? 3 : 1, 1e-6)
            return one { b in
                let s = b.seen, size = across ? s.c * s.h * s.w : s.h * s.w, o = Blob(b.shape)
                for k in 0..<b.count / size {
                    let p = b.p + k * size, q = o.p + k * size
                    var m: Float = 0, v: Float = 0
                    if kind == 165 { for i in 0..<size { m += p[i] }; m /= Float(size) }
                    for i in 0..<size { v += (p[i] - m) * (p[i] - m) }
                    let a: Float = kind == 170 ? 1 / (v + small).squareRoot() : by ? 1 / (v / Float(size) + small).squareRoot() : 1
                    for i in 0..<size { q[i] = (p[i] - m) * a }
                }
                return o
            }
        case 175: return one { shares($0, $0.shape.count >= 3 ? -3 : -1) }
        case 950: let a = w.int(1); return one { shares($0, a) }
        case 180:
            let (a, b, n, k) = (w.float(1), w.float(2), max(1, w.int(3)), w.float(4, 1))
            return one { x in
                let s = x.seen, plane = s.h * s.w, o = Blob(x.shape)
                for i in 0..<s.n { for c in 0..<s.c { for j in 0..<plane {
                    var sum: Float = 0
                    for m in max(0, c - n / 2)...min(s.c - 1, c + n / 2) { let v = x.p[(i * s.c + m) * plane + j]; sum += v * v }
                    let at = (i * s.c + c) * plane + j
                    o.p[at] = x.p[at] / powf(k + a / Float(n) * sum, b)
                } } }
                return o
            }
        case 190:
            let e = edges(w[1]?.wire), at = pair(5, [0, 0])
            return Layer(name: name, from: from, to: to) { a in
                let s = a[0].seen
                if a.count == 2 { let t = a[1].seen; return [cut(cut(a[0], -2, at[0], t.h), -1, at[1], t.w)] }
                return [cut(cut(a[0], -2, e[0].0, s.h - e[0].0 - e[0].1), -1, e[1].0, s.w - e[1].0 - e[1].1)]
            }
        case 200:
            let e = edges(w[10]?.wire), way = w.has(2) ? 1 : w.has(3) ? 2 : 0, v = w[1]?.wire.float(1) ?? 0
            return one { b in
                let s = b.seen, (h, wide) = (s.h + e[0].0 + e[0].1, s.w + e[1].0 + e[1].1), o = Blob(b.picture(s.c, h, wide), all: v)
                func at(_ i: Int, _ n: Int) -> Int { way == 2 ? min(max(i, 0), n - 1) : i < 0 ? -i : i >= n ? 2 * n - 2 - i : i }
                for k in 0..<s.n * s.c { for y in 0..<h { for x in 0..<wide {
                    let (fy, fx) = (y - e[0].0, x - e[1].0)
                    if way == 0, fy < 0 || fx < 0 || fy >= s.h || fx >= s.w { continue }
                    o.p[(k * h + y) * wide + x] = b.p[(k * s.h + at(fy, s.h)) * s.w + at(fx, s.w)]
                } } }
                return o
            }
        case 210:
            let k = pair(1, [1, 1]), f = w.floats(7), smooth = w.int(5) == 1, way = [2, 0, 4][min(2, w.int(6))]
            return one { b in
                let s = b.seen, (h, wide) = f.count == 2 ? (Int(Float(s.h) * f[0]), Int(Float(s.w) * f[1])) : (s.h * k[0], s.w * k[1])
                if smooth { return resized(b, h, wide, way) }
                let o = Blob(b.picture(s.c, h, wide))
                for i in 0..<s.n * s.c { for y in 0..<h { for x in 0..<wide { o.p[(i * h + y) * wide + x] = b.p[(i * s.h + y * s.h / h) * s.w + x * s.w / wide] } } }
                return o
            }
        case 211: let t = pair(1, [1, 1]), way = w[2]?.wire.int(1) ?? 0; return one { resized($0, t[0], t[1], way) }
        case 220:
            let way = w.int(1), (a, e, shift, k) = (w.float(2), w.float(3, 1e-6), w.float(4), w.float(5, 1))
            return each { v in
                let x = k * v + shift
                return switch way { case 0: x.squareRoot(); case 1: 1 / (x + e).squareRoot(); case 2: 1 / (x + e); case 3: powf(x, a); case 4: expf(x); case 5: logf(x + e); case 6: abs(x); default: max(a, x) }
            }
        case 230, 880: return two { $0 + $1 }
        case 231, 900: return two { $0 * $1 }
        case 240: return Layer(name: name, from: from, to: to) { a in [a.dropFirst().reduce(a[0]) { together($0, $1) { $0 + $1 } }.map { $0 / Float(a.count) }] }
        case 245, 250:
            let isBias = kind == 250, s = w.ints(1), k = weights(w[2]?.wire), t = w.ints(4), plus = !isBias && w.isTrue(3) ? weights(w[5]?.wire) : []
            /// One number, one for each channel, or one for each point
            func own(_ s: [Int], _ v: [Float]) -> Blob { Blob(s.isEmpty ? [v.count] + (v.count == 1 ? [] : [1, 1]) : s, v) }
            return one { b in
                if isBias { return together(b, own(s, k)) { $0 + $1 } }
                let o = together(b, own(s, k)) { $0 * $1 }
                return plus.isEmpty ? o : together(o, own(t, plus)) { $0 + $1 }
            }
        case 260, 875: return two { max($0, $1) }
        case 261, 870: return two { min($0, $1) }
        case 270:
            let cosine = w.isTrue(1)
            return Layer(name: name, from: from, to: to) { a in
                let s = a[0].seen, size = s.c * s.h * s.w, o = Blob(a[0].picture(1, 1, 1))
                for i in 0..<s.n { var (x, y, z) = (Float(0), Float(0), Float(0)); for j in i * size..<(i + 1) * size { let (p, q) = (a[0].p[j], a[1].p[j]); x += p * q; y += p * p; z += q * q }; o.p[i] = cosine ? x / (y * z).squareRoot() : x }
                return [o]
            }
        case 280: let way = w.int(1), e = w.float(2, 1e-6), axes = [[-3, -2, -1], [-2, -1], [-3], [-2], [-1]][min(4, w.int(3))]; return one { reduced($0, axes, way, e) }
        case 290, 1070: let s = w.ints(1), v = weights(w[2]?.wire), b = Blob(kind == 290 && s.count == 3 ? [1, 1] + s : s, v); return Layer(name: name, from: from, to: to) { _ in [b] }
        case 300:
            let t = w.ints(1), last = w.int(2) == 1
            return one { b in
                let s = t.count == 4 ? [t[0], 1] + t[1...] : Array(b.shape.dropLast(3)) + t
                if !last { return b.shaped(s) }
                let r = b.shape.count, by = Array(0..<r - 3) + [r - 2, r - 1, r - 3], back = Array(0..<r - 3) + [r - 1, r - 3, r - 2]
                return b.moved(by).shaped(Array(s.dropLast(3)) + [s[s.count - 2], s[s.count - 1], s[s.count - 3]]).moved(back)
            }
        case 301:
            let last = w.int(1) == 1
            return one { b in
                let s = b.seen, r = b.shape.count
                return (last && r >= 3 ? b.moved(Array(0..<r - 3) + [r - 2, r - 1, r - 3]) : b).shaped(Array(b.shape.dropLast(3)) + [s.c * s.h * s.w, 1, 1])
            }
        case 310:
            // Sequence, channels, rows and columns: how many go together stays where it is.
            let axes = w.ints(1)
            let at = [0, 2, 3, 4]
            return one { b in b.shape.count == 5 ? b.moved([at[axes[0]], 1, at[axes[1]], at[axes[2]], at[axes[3]]]) : b.moved(axes) }
        case 985: let axes = w.ints(1); return one { $0.moved(axes) }
        case 320: let over = w.isTrue(100); return Layer(name: name, from: from, to: to) { [joined($0, over ? 0 : -3)] }
        case 980: let a = w.int(1); if w.isTrue(2) { unready("a network of CoreML's that puts blobs together by turns") }; return Layer(name: name, from: from, to: to) { [joined($0, a)] }
        case 330, 975:
            let axis = kind == 330 ? -3 : w.int(1), n = max(1, w.int(kind == 330 ? 1 : 2)), sizes = kind == 330 ? [] : w.ints(3)
            return Layer(name: name, from: from, to: to) { a in
                let all = a[0].along(axis).n, s = sizes.isEmpty ? [Int](repeating: all / n, count: n) : sizes
                var at = 0
                return s.map { defer { at += $0 }; return cut(a[0], axis, at, $0) }
            }
        case 340: let n = max(1, w.int(1)); return one { b in joined([Blob](repeating: b, count: n), 0) }
        case 345:
            let way = w.int(1), k = max(1, w.int(2))
            return one { b in
                let s = b.seen, down = way == 0, o = Blob(down ? b.picture(s.c * k * k, s.h / k, s.w / k) : b.picture(s.c / k / k, s.h * k, s.w * k)), big = down ? (c: s.c, h: s.h, w: s.w) : (c: s.c / k / k, h: s.h * k, w: s.w * k), (lh, lw) = (big.h / k, big.w / k), size = s.c * s.h * s.w
                for n in 0..<s.n { for c in 0..<big.c { for y in 0..<big.h { for x in 0..<big.w {
                    let deep = way == 2 ? c * k * k + y % k * k + x % k : (y % k * k + x % k) * big.c + c, (i, j) = (n * size + (c * big.h + y) * big.w + x, n * size + (deep * lh + y / k) * lw + x / k)
                    if down { o.p[j] = b.p[i] } else { o.p[i] = b.p[j] }
                } } } }
                return o
            }
        case 350:
            let (a, z, step, axis) = (w.int(1), w.int(2), max(1, w.int(3)), w.int(4) - 3)
            return one { b in let n = b.along(axis).n, from = a < 0 ? a + n : a, to = min(n, z < 0 ? z + n : z == 0 ? n : z); return cut(b, axis, from, max(0, (to - from + step - 1) / step), by: step) }
        case 400, 410, 420, 430: return Repeating(kind, w).layer(name, from, to)
        case 600: return one { $0 }
        case 660: let (a, b) = (w.float(1), w.float(2)); return each { min(max($0, a), b) }
        case 665: return each { $0.rounded(.up) }
        case 670: return each { $0.rounded(.down) }
        case 680: return each { $0 > 0 ? 1 : $0 < 0 ? -1 : 0 }
        case 685: return each { $0.rounded(.toNearestOrEven) }
        case 700: return each { exp2f($0) }
        case 710: return each { sinf($0) }
        case 715: return each { cosf($0) }
        case 720: return each { tanf($0) }
        case 730: return each { asinf($0) }
        case 735: return each { acosf($0) }
        case 740: return each { atanf($0) }
        case 750: return each { sinhf($0) }
        case 755: return each { coshf($0) }
        case 760: return each { tanhf($0) }
        case 770: return each { asinhf($0) }
        case 775: return each { acoshf($0) }
        case 780: return each { atanhf($0) }
        case 790: return each { erff($0) }
        case 795:
            let way = w.int(1)
            return each { x in way == 0 ? 0.5 * x * (1 + erff(x / Float(2).squareRoot())) : way == 1 ? 0.5 * x * (1 + tanhf((2 / Float.pi).squareRoot() * (x + 0.044715 * x * x * x))) : x / (1 + expf(-1.702 * x)) }
        case 815: return asks(1) { $0 == $1 }
        case 820: return asks(1) { $0 != $1 }
        case 825: return asks(2) { $0 < $1 }
        case 827: return asks(2) { $0 <= $1 }
        case 830: return asks(2) { $0 > $1 }
        case 832: return asks(2) { $0 >= $1 }
        case 840: return two { $0 != 0 || $1 != 0 ? 1 : 0 }
        case 845: return two { ($0 != 0) != ($1 != 0) ? 1 : 0 }
        case 850: return each { $0 == 0 ? 1 : 0 }
        case 855: return two { $0 != 0 && $1 != 0 ? 1 : 0 }
        case 865: return two { $0 - ($0 / $1).rounded(.down) * $1 }
        case 885: return two { powf($0, $1) }
        case 890: return two { $0 / $1 }
        case 895: return two { ($0 / $1).rounded(.down) }
        case 905: return two { $0 - $1 }
        case 920: let n = w.ints(1); return one { b in n.indices.reduce(b) { o, i in n[i] == 1 ? o : joined([Blob](repeating: o, count: n[i]), i) } }
        case 925: let a = w.int(1); return Layer(name: name, from: from, to: to) { all in let r = all[0].shape.count, k = a < 0 ? a + r + 1 : a; var s = all[0].shape; s.insert(1, at: k); return [joined(all.map { $0.shaped(s) }, k)] }
        case 930:
            let axis = w.int(1)
            return Layer(name: name, from: from, to: to) { a in
                let k = axis < 0 ? axis + a[0].shape.count : axis, n = a[0].shape[k], s = Array(a[0].shape[..<k]) + a[1].shape + a[0].shape[(k + 1)...]
                return [joined((0..<a[1].count).map { let i = Int(a[1].p[$0]); return cut(a[0], k, i < 0 ? i + n : i, 1) }, k).shaped(s)]
            }
        case 960: let r = w.ints(1); return one { b in r.indices.reduce(b) { o, i in r[i] == 0 ? o : cut(o, i, o.shape[i] - 1, o.shape[i], by: -1) } }
        case 995:
            let (a, am, z, zm, step, gone) = (w.ints(1), w.ints(2), w.ints(3), w.ints(4), w.ints(5), w.ints(6))
            return one { b in
                var o = b, s: [Int] = []
                for i in b.shape.indices {
                    let n = b.shape[i], k = step[i]
                    func at(_ v: Int) -> Int { v < 0 ? v + n : v }
                    if i < gone.count, gone[i] != 0 { o = cut(o, i, at(a[i]), 1); continue }
                    let from = am[i] != 0 ? k > 0 ? 0 : n - 1 : min(max(at(a[i]), 0), k > 0 ? n : n - 1), end = zm[i] != 0 ? k > 0 ? n : -1 : min(max(at(z[i]), -1), n), count = max(0, k > 0 ? (end - from + k - 1) / k : (from - end - k - 1) / -k)
                    o = cut(o, i, from, count, by: k); s.append(count)
                }
                return o.shaped(s.isEmpty ? [1] : s)
            }
        case 1015:
            let axis = w.int(1), k = w.int(2), low = w.isTrue(3)
            return Layer(name: name, from: from, to: to) { a in
                let b = a[0], (before, n, after) = b.along(axis), m = a.count > 1 ? Int(a[1].p[0]) : k
                var s = b.shape
                s[axis < 0 ? axis + s.count : axis] = m
                let (v, at) = (Blob(s), Blob(s))
                for i in 0..<before { for j in 0..<after {
                    let order = (0..<n).sorted { let (p, q) = (b.p[(i * n + $0) * after + j], b.p[(i * n + $1) * after + j]); return p == q ? $0 < $1 : low ? p < q : p > q }
                    for r in 0..<min(m, n) { v.p[(i * m + r) * after + j] = b.p[(i * n + order[r]) * after + j]; at.p[(i * m + r) * after + j] = Float(order[r]) }
                } }
                return [v, at]
            }
        case 1020, 1025: let axis = w.int(1), goes = w.isTrue(2), least = kind == 1020; return one { reduced(least ? $0.map { -$0 } : $0, [axis], 9, keeps: !goes) }
        case 1045:
            let (ta, tb, x1, x2) = (w.isTrue(1), w.isTrue(2), w.int(5), w.int(6)), k = weights(w[8]?.wire), bias = w.isTrue(7) ? weights(w[9]?.wire) : []
            func turned(_ b: Blob) -> Blob { let r = b.shape.count; return r < 2 ? b : b.moved(Array(0..<r - 2) + [r - 1, r - 2]) }
            // Numbers of the file are turned once, so that each row is what a row of the other is multiplied with.
            let own = k.isEmpty ? nil : turned(Blob([x1, x2], k))
            return Layer(name: name, from: from, to: to) { a in
                let p = ta ? turned(a[0]) : a[0], r = p.shape.count
                if let own { let n = p.count / x1, o = Blob(r == 1 ? [x2] : Array(p.shape.dropLast()) + [x2]); for i in 0..<n { times(p.p + i * x1, x1, own.p, x2, bias, o.p + i * x2) }; return [o] }
                let q = tb ? a[1] : turned(a[1]), x = p.shape.count == 1 ? p.shaped([1] + p.shape) : p, y = q.shape.count == 1 ? q.shaped([1] + q.shape) : q
                let (m, n, c) = (x.shape[x.shape.count - 2], x.shape[x.shape.count - 1], y.shape[y.shape.count - 2]), (bx, by) = (x.count / (m * n), y.count / (c * n)), b = max(bx, by)
                guard bx == by || bx == 1 || by == 1 else { unready("a network of CoreML's that multiplies heaps of tables of different shapes") }
                let o = Blob(Array((bx >= by ? x : y).shape.dropLast(2)) + [m, c])
                for i in 0..<b { for row in 0..<m { times(x.p + ((bx == 1 ? 0 : i) * m + row) * n, n, y.p + (by == 1 ? 0 : i) * c * n, c, [], o.p + (i * m + row) * c) } }
                return [o]
            }
        case 1065: return one { b in Blob([b.shape.count], b.shape.map(Float.init)) }
        case 1080: let v = w.float(1); return one { Blob($0.shape, all: v) }
        case 1085: let v = w.float(1), s = w.ints(2); return Layer(name: name, from: from, to: to) { _ in [Blob(s, all: v)] }
        case 1100: return Layer(name: name, from: from, to: to) { [together($0[0], Blob($0[1].shape, all: 0)) { a, _ in a }] }
        case 1105: let s = w.ints(1); return one { together($0, Blob(s, all: 0)) { a, _ in a } }
        case 1120: let axes = w.ints(1), all = w.isTrue(2); return one { b in let r = b.shape.count, gone = Set(axes.map { $0 < 0 ? $0 + r : $0 }), s = b.shape.indices.filter { all ? b.shape[$0] != 1 : !gone.contains($0) }.map { b.shape[$0] }; return b.shaped(s.isEmpty ? [1] : s) }
        case 1125: let axes = w.ints(1); return one { b in var s = b.shape; let r = s.count + axes.count; for a in axes.map({ $0 < 0 ? $0 + r : $0 }).sorted() { s.insert(1, at: a) }; return b.shaped(s) }
        case 1130: let a = w.int(1); return one { b in let k = a < 0 ? a + b.shape.count : a, n = b.shape[..<k].reduce(1, *); return b.shaped([n, b.count / max(1, n)]) }
        case 1135: return Layer(name: name, from: from, to: to) { [$0[0].shaped($0[1].shape)] }
        case 1140: let t = w.ints(1); return one { $0.shaped(shape(t, $0)) }
        case 1145: return Layer(name: name, from: from, to: to) { a in [a[0].shaped(shape((0..<a[1].count).map { Int(a[1].p[$0]) }, a[0]))] }
        case 1150: let t = w.ints(1); return one { $0.shaped(shape(t, $0, zeros: true)) }
        case 1155:
            let v = w.float(1), e = w.ints(2)
            if w.isTrue(3) || e.isEmpty { unready("a network of CoreML's that puts edges around a blob until it has a size") }
            return one { b in
                let o = Blob(b.shape.indices.map { b.shape[$0] + e[2 * $0] + e[2 * $0 + 1] }, all: v), (near, far) = (steps(b.shape), steps(o.shape))
                for i in 0..<b.count { var at = 0; for d in b.shape.indices { at += (i / near[d] % b.shape[d] + e[2 * d]) * far[d] }; o.p[at] = b.p[i] }
                return o
            }
        case 1250...1295:
            let way = [5, 6, 7, 8, 0, 2, 1, 3, 4, 10][(kind - 1250) / 5], axes = w.ints(1), keeps = w.isTrue(2), all = w.isTrue(3)
            return one { b in reduced(b, all || axes.isEmpty ? Array(b.shape.indices) : axes, way, keeps: keeps) }
        case 1330: return Layer(name: name, from: from, to: to) { a in let yes = together(a[0], a[1]) { $0 != 0 ? $1 : .nan }, no = together(a[0], a[2]) { $0 != 0 ? .nan : $1 }; return [together(yes, no) { $0.isNaN ? $1 : $0 }] }
        case 1350:
            let n = w.ints(1).count, e = w.float(2), g = weights(w[3]?.wire), d = weights(w[4]?.wire)
            return one { b in
                let size = b.shape.suffix(n).reduce(1, *), o = Blob(b.shape)
                for k in 0..<b.count / size {
                    let p = b.p + k * size, q = o.p + k * size
                    var m: Float = 0, v: Float = 0
                    for i in 0..<size { m += p[i] }; m /= Float(size)
                    for i in 0..<size { v += (p[i] - m) * (p[i] - m) }
                    let a = 1 / (v / Float(size) + e).squareRoot()
                    for i in 0..<size { q[i] = (p[i] - m) * a * (i < g.count ? g[i] : 1) + (i < d.count ? d[i] : 0) }
                }
                return o
            }
        case 1460: let (a, b) = (w.float(1), w.float(2)); return each { min($0 >= 0 ? $0 : a * $0, b) }
        default: unready("the layer \(name) of a network of CoreML's, which is of the kind \(kind) of NeuralNetwork.proto")
        }
    }

    /// Layers that remember: each step has what the one before it made.
    private final class Repeating {
        struct Gate { let w: [Float], r: [Float], b: [Float], peep: [Float] }
        let kind: Int, n: Int, o: Int, bends: [[(Float) -> Float]], gates: [[Gate]], whole: Bool, turned: Bool, coupled: Bool, clip: Float
        init(_ k: Int, _ w: Wire) {
            (kind, n, o, turned) = (k, w.int(1), w.int(2), w.isTrue(100) && k != 430)
            func gate(_ w: Wire, _ a: Int, _ b: Int, _ c: Int, _ d: Int = 0, plus: Float = 0) -> Gate { let bias = weights(w[c]?.wire); return Gate(w: weights(w[a]?.wire), r: weights(w[b]?.wire), b: plus == 0 ? bias : (bias.isEmpty ? [Float](repeating: 0, count: w.int(2)) : bias).map { $0 + plus }, peep: d == 0 ? [] : weights(w[d]?.wire)) }
            let p = w[15]?.wire
            switch k {
            case 400: (bends, gates, whole, coupled, clip) = ([[bend(w[10]?.wire)]], [[gate(w, 30, 31, 32)]], w.isTrue(15), false, 0)
            case 410: (bends, gates, whole, coupled, clip) = ([w.all(10).map { bend($0.wire) }], [[gate(w, 30, 50, 70), gate(w, 31, 51, 71), gate(w, 32, 52, 72)]], w.isTrue(15), false, 0)
            default:
                let forget = p?.isTrue(30) ?? false
                bends = k == 420 ? [w.all(10).map { bend($0.wire) }] : [w.all(10).map { bend($0.wire) }, w.all(11).map { bend($0.wire) }]
                // In, forget, new, out
                gates = w.all(20).map { let g = $0.wire; return [gate(g, 1, 20, 40, 60), gate(g, 2, 21, 41, 61, plus: forget ? 1 : 0), gate(g, 3, 22, 42), gate(g, 4, 23, 43, 62)] }
                (whole, coupled, clip) = (p?.isTrue(10) ?? false, p?.isTrue(50) ?? false, p?.float(60) ?? 0)
            }
        }
        func layer(_ name: String, _ from: [String], _ to: [String]) -> Layer { Layer(name: name, from: from, to: to) { self.run($0) } }
        private func run(_ a: [Blob]) -> [Blob] {
            let x = a[0], seq = x.shape[0], batch = x.shape.count > 1 ? x.shape[1] : 1, ways = gates.count
            let out = Blob([whole ? seq : 1, batch, o * ways, 1, 1]), (o, n) = (self.o, self.n)
            var ends: [Blob] = []
            for way in 0..<ways {
                let (h, c) = (Blob([1, batch, o, 1, 1], all: 0), Blob([1, batch, o, 1, 1], all: 0)), g = gates[way], f = bends[way], back = turned || way == 1
                let at = kind == 430 ? 1 + 2 * way : 1
                if a.count > at { h.p.update(from: a[at].p, count: h.count) }
                if kind >= 420, a.count > at + 1 { c.p.update(from: a[at + 1].p, count: c.count) }
                for b in 0..<batch {
                    let (y, m) = (h.p + b * o, c.p + b * o)
                    func sum(_ g: Gate, _ v: UnsafePointer<Float>, _ y: [Float]) -> [Float] {
                        var s = [Float](repeating: 0, count: o)
                        g.w.withUnsafeBufferPointer { w in s.withUnsafeMutableBufferPointer { times(v, n, w.baseAddress!, o, g.b, $0.baseAddress!) } }
                        for i in 0..<o { for j in 0..<o { s[i] += g.r[i * o + j] * y[j] } }
                        return s
                    }
                    for step in 0..<seq {
                        let t = back ? seq - 1 - step : step, v = x.p + (t * batch + b) * n, was = Array(UnsafeBufferPointer(start: y, count: o))
                        switch kind {
                        case 400: let s = sum(g[0], v, was); for i in 0..<o { y[i] = f[0](s[i]) }
                        case 410:
                            let (z, r) = (sum(g[0], v, was).map { f[0](min(50, max(-50, $0))) }, sum(g[1], v, was).map { f[0](min(50, max(-50, $0))) }), new = sum(g[2], v, zip(was, r).map { $0 * $1 })
                            for i in 0..<o { y[i] = (1 - z[i]) * f[1](min(50, max(-50, new[i]))) + z[i] * was[i] }
                        default:
                            let (gi, gf, gz, go) = (sum(g[0], v, was), sum(g[1], v, was), sum(g[2], v, was), sum(g[3], v, was))
                            for i in 0..<o {
                                let old = m[i], take = f[0](gi[i] + (g[0].peep.isEmpty ? 0 : g[0].peep[i] * old)), keep = coupled ? 1 - take : f[0](gf[i] + (g[1].peep.isEmpty ? 0 : g[1].peep[i] * old))
                                var s = old * keep + f[1](gz[i]) * take
                                if clip > 0 { s = min(clip, max(-clip, s)) }
                                m[i] = s
                                y[i] = f[2](s) * f[0](go[i] + (g[3].peep.isEmpty ? 0 : g[3].peep[i] * s))
                            }
                        }
                        if whole || step == seq - 1 { let row = whole ? t : 0; (out.p + (row * batch + b) * o * ways + way * o).update(from: y, count: o) }
                    }
                }
                ends += kind >= 420 ? [h, c] : [h]
            }
            return [out] + ends
        }
    }
}
extension MLFeatureDescription { var isBlueFirst: Bool { imageConstraint?.isBlueFirst ?? false } }
