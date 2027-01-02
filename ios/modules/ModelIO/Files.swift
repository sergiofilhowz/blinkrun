import Foundation

// Three kinds of files: Wavefront's (.obj with .mtl), those for printers (.stl) and Stanford's (.ply).

/// Goes through the bytes of a file, word by word.
struct Words {
    let b: UnsafeBufferPointer<UInt8>
    var at = 0
    var isOver: Bool { at >= b.count }
    /// To the next word of this line; no, where the line ends
    mutating func next() -> Bool {
        while at < b.count { let c = b[at]; if c == 32 || c == 9 || c == 13 { at += 1 } else if c == 92, at + 1 < b.count, b[at + 1] == 10 || b[at + 1] == 13 { at += b[at + 1] == 13 ? 3 : 2 } else { return c != 10 && c != 35 } }
        return false
    }
    mutating func line() { while at < b.count, b[at] != 10 { at += 1 }; at += 1 }
    mutating func word() -> String { guard next() else { return "" }; let from = at; while at < b.count, b[at] > 32 { at += 1 }; return String(decoding: b[from..<at], as: UTF8.self) }
    /// All that is left of a line
    mutating func rest() -> String { guard next() else { return "" }; let from = at; while at < b.count, b[at] != 10 { at += 1 }; return String(decoding: b[from..<min(at, b.count)], as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines) }
    private static let tens: [Double] = [1, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, 1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22]
    mutating func number() -> Double? {
        guard next() else { return nil }
        let from = at
        var n: UInt64 = 0, drop = 0, any = false, less = false
        if b[at] == 45 { less = true; at += 1 } else if b[at] == 43 { at += 1 }
        while at < b.count, b[at] >= 48, b[at] <= 57 { if n < 1_000_000_000_000_000_000 { n = n * 10 + UInt64(b[at] - 48) } else { drop += 1 }; at += 1; any = true }
        if at < b.count, b[at] == 46 { at += 1; while at < b.count, b[at] >= 48, b[at] <= 57 { if n < 1_000_000_000_000_000_000 { n = n * 10 + UInt64(b[at] - 48); drop -= 1 }; at += 1; any = true } }
        guard any else { at = from; let w = word(); return Double(w) }
        if at < b.count, b[at] == 101 || b[at] == 69 {
            at += 1
            var e = 0, down = false
            if at < b.count, b[at] == 45 || b[at] == 43 { down = b[at] == 45; at += 1 }
            while at < b.count, b[at] >= 48, b[at] <= 57 { e = min(9999, e * 10 + Int(b[at] - 48)); at += 1 }
            drop += down ? -e : e
        }
        let v = abs(drop) <= 22 ? (drop < 0 ? Double(n) / Self.tens[-drop] : Double(n) * Self.tens[drop]) : Double(n) * pow(10, Double(drop))
        return less ? -v : v
    }
    mutating func numbers(_ most: Int = 8) -> [Float] { var out: [Float] = []; while out.count < most, let n = number() { out.append(Float(n)) }; return out }
    /// A corner: up to three whole numbers with a slash between them, nought where there is none
    mutating func corner() -> SIMD3<Int32>? {
        guard next() else { return nil }
        var v = SIMD3<Int32>(), i = 0, less = false
        let from = at
        while at < b.count, b[at] > 32 {
            let c = b[at]
            if c == 47 { if less { v[i] = -v[i] }; less = false; i += 1; if i > 2 { break } } else if c == 45 { less = true } else if c >= 48, c <= 57 { v[i] = v[i] &* 10 &+ Int32(c - 48) } else { break }
            at += 1
        }
        if at == from { return nil }
        if i < 3, less { v[i] = -v[i] }
        while at < b.count, b[at] > 32 { at += 1 }
        return v
    }
}

// MARK: Wavefront

final class WavefrontFile {
    private var p: [vector_float3] = [], n: [vector_float3] = [], t: [vector_float2] = [], colors: [vector_float4] = []
    private struct Part { var name: String, material: String?, faces: [[SIMD3<Int32>]] = [] }
    private struct Group { var name: String, parts: [Part] = [] }
    private var groups: [Group] = [], materials: [String: MDLMaterial] = [:], order: [String] = []
    private(set) var meshes: [MDLMesh] = []

    init(_ d: Data, _ url: URL, _ a: any MDLMeshBufferAllocator, _ whole: Bool) {
        d.withUnsafeBytes { raw in
            var w = Words(b: raw.bindMemory(to: UInt8.self)), name = "", material: String?
            func begin(_ g: inout [Group]) { if g.isEmpty || g[g.count - 1].name != name { g.append(Group(name: name)) }; if g[g.count - 1].parts.last?.material != material || g[g.count - 1].parts.isEmpty { g[g.count - 1].parts.append(Part(name: material ?? "submesh", material: material)) } }
            while !w.isOver {
                switch w.word() {
                case "v": let v = w.numbers(); p.append(v.count > 2 ? [v[0], v[1], v[2]] : [0, 0, 0]); if v.count > 5 { while colors.count < p.count - 1 { colors.append([1, 1, 1, 1]) }; colors.append([v[3], v[4], v[5], v.count > 6 ? v[6] : 1]) }
                case "vn": let v = w.numbers(); n.append(v.count > 2 ? [v[0], v[1], v[2]] : [0, 0, 0])
                case "vt": let v = w.numbers(); t.append([v.first ?? 0, v.count > 1 ? v[1] : 0])
                case "f":
                    var f: [SIMD3<Int32>] = []
                    while var c = w.corner() {
                        // From one on, or backwards from the last
                        c.x = c.x < 0 ? Int32(p.count) + c.x : c.x - 1; c.y = c.y < 0 ? Int32(t.count) + c.y : c.y - 1; c.z = c.z < 0 ? Int32(n.count) + c.z : c.z - 1
                        if c.x >= 0, c.x < p.count { f.append(c) }
                    }
                    if f.count > 2 { begin(&groups); let g = groups.count - 1, i = groups[g].parts.count - 1; groups[g].parts[i].faces.append(f) }
                case "o", "g": name = w.rest()
                case "usemtl": material = w.rest()
                case "mtllib": for l in [w.rest()] { library(url.deletingLastPathComponent().appendingPathComponent(l)) }
                default: break
                }
                w.line()
            }
        }
        meshes = groups.map { mesh($0, a, whole) }
    }
    private func mesh(_ g: Group, _ a: any MDLMeshBufferAllocator, _ whole: Bool) -> MDLMesh {
        var seen: [SIMD3<Int32>: UInt32] = [:], keep: [SIMD3<Int32>] = []
        let parts = g.parts.map { s -> MDLSubmesh in
            let f = s.faces.map { $0.map { c -> UInt32 in if let i = seen[c] { return i }; let i = UInt32(keep.count); seen[c] = i; keep.append(c); return i } }
            let m = s.material.map { n in materials[n] ?? { let m = MDLMaterial(name: n, scatteringFunction: MDLScatteringFunction()); materials[n] = m; return m }() }
            return whole ? MDLSubmesh(name: s.name, faces: f, m, a) : MDLSubmesh(name: s.name, MDLSubmesh.cut(f), .uInt32, .triangles, m, a)
        }
        let hasN = keep.contains { $0.z >= 0 }, hasT = keep.contains { $0.y >= 0 }
        return MDLMesh(keep.map { p[Int($0.x)] }, hasN ? keep.map { $0.z >= 0 && Int($0.z) < n.count ? n[Int($0.z)] : [0, 0, 0] } : nil, hasT ? keep.map { $0.y >= 0 && Int($0.y) < t.count ? t[Int($0.y)] : [0, 0] } : nil,
                       colors: colors.isEmpty ? nil : keep.map { Int($0.x) < colors.count ? colors[Int($0.x)] : [1, 1, 1, 1] }, colorFormat: .float3, parts, a, g.name)
    }
    private func library(_ url: URL) {
        guard let d = try? Data(contentsOf: url) else { return }
        d.withUnsafeBytes { raw in
            var w = Words(b: raw.bindMemory(to: UInt8.self)), m: MDLMaterial?
            func three(_ name: String, _ s: MDLMaterialSemantic) { let v = w.numbers(); if let x = v.first { m?.setProperty(MDLMaterialProperty(name: name, semantic: s, float3: v.count > 2 ? [v[0], v[1], v[2]] : [x, x, x])) } }
            func one(_ name: String, _ s: MDLMaterialSemantic, _ f: (Float) -> Float = { $0 }) { if let v = w.number() { m?.setProperty(MDLMaterialProperty(name: name, semantic: s, float: f(Float(v)))) } }
            /// What follows the last of its choices is the file's name.
            func picture(_ name: String, _ s: MDLMaterialSemantic) {
                var words = w.rest().split(separator: " ").map(String.init)
                let many = ["-blendu": 1, "-blendv": 1, "-bm": 1, "-boost": 1, "-cc": 1, "-clamp": 1, "-imfchan": 1, "-mm": 2, "-texres": 1, "-type": 1]
                while let o = words.first, o.hasPrefix("-") {
                    words.removeFirst()
                    if let k = many[o] { words.removeFirst(min(k, words.count)) } else { var k = 0; while k < 3, words.count > 1, Double(words[0]) != nil { words.removeFirst(); k += 1 } }
                }
                m?.setProperty(MDLMaterialProperty(name: name, semantic: s, string: words.joined(separator: " ")))
            }
            while !w.isOver {
                switch w.word() {
                case "newmtl": let n = w.rest(); m = MDLMaterial(name: n, scatteringFunction: MDLScatteringFunction()); materials[n] = m; order.append(n)
                case "Kd": three("baseColor", .baseColor)
                case "Ks": three("specular", .specular)
                case "Ka": three("ambient", .emission)
                case "Ke": three("emission", .emission)
                case "Ns": one("specularExponent", .specularExponent)
                case "Ni": one("materialIndexOfRefraction", .materialIndexOfRefraction)
                case "d": one("opacity", .opacity)
                case "Tr": one("opacity", .opacity) { 1 - $0 }
                case "Pr": one("roughness", .roughness)
                case "Pm": one("metallic", .metallic)
                case "map_Kd": picture("baseColor", .baseColor)
                case "map_Ks": picture("specular", .specular)
                case "map_Ke": picture("emission", .emission)
                case "map_Ka": picture("ambientOcclusion", .ambientOcclusion)
                case "map_d": picture("opacity", .opacity)
                case "map_Pr": picture("roughness", .roughness)
                case "map_Pm": picture("metallic", .metallic)
                case "map_bump", "map_Bump", "bump": picture("bump", .bump)
                case "norm", "map_tangentSpaceNormal": picture("tangentSpaceNormal", .tangentSpaceNormal)
                case "disp": picture("displacement", .displacement)
                default: break
                }
                w.line()
            }
        }
    }

    static func write(_ all: [(MDLMesh, matrix_float4x4)], _ url: URL) throws {
        let base = url.deletingPathExtension().lastPathComponent, folder = url.deletingLastPathComponent()
        var out = "# Apple ModelI/O OBJ File: \(base)\nmtllib \(base).mtl\n", mtl = "# Apple ModelI/O MTL File: \(base).mtl\n", from = (1, 1, 1), named: [(MDLMaterial, String)] = []
        for (k, (m, turn)) in all.enumerated() {
            guard let p = m.all(MDLVertexAttributePosition) else { continue }
            let n = m.all(MDLVertexAttributeNormal), t = m.all(MDLVertexAttributeTextureCoordinate), c = m.all(MDLVertexAttributeColor), back = simd_float3x3(SIMD3(turn.columns.0), SIMD3(turn.columns.1), SIMD3(turn.columns.2)).inverse.transpose
            out += "\ng \(m.name.isEmpty ? "mesh\(k)" : m.name)\n"
            for (i, v) in p.enumerated() { let v = turn * SIMD4(v.x, v.y, v.z, 1); out += "v \(v.x) \(v.y) \(v.z)"; if let c { out += " \(c[i].x) \(c[i].y) \(c[i].z)" }; out += "\n" }
            for v in t ?? [] { out += "vt \(v.x) \(v.y)\n" }
            for v in n ?? [] { let v = simd_normalize(back * vector_float3(v.x, v.y, v.z)); out += "vn \(v.x) \(v.y) \(v.z)\n" }
            for (i, s) in m.parts.enumerated() {
                if let x = s.material {
                    let name: String
                    if let had = named.first(where: { $0.0 === x }) { name = had.1 } else {
                        name = named.contains { $0.1 == x.name } || x.name.isEmpty ? "\(x.name)_\(k)_\(i)" : x.name
                        named.append((x, name))
                        mtl += try said(x, name, folder)
                    }
                    out += "usemtl \(name)\n"
                }
                for f in s.faces { out += "f " + f.map { i in let i = Int(i); return "\(from.0 + i)" + (t == nil && n == nil ? "" : "/" + (t == nil ? "" : "\(from.1 + i)") + (n == nil ? "" : "/\(from.2 + i)")) }.joined(separator: " ") + "\n" }
            }
            from = (from.0 + p.count, from.1 + (t?.count ?? 0), from.2 + (n?.count ?? 0))
        }
        try out.write(to: url, atomically: true, encoding: .utf8)
        try mtl.write(to: folder.appendingPathComponent(base + ".mtl"), atomically: true, encoding: .utf8)
    }
    private static func said(_ m: MDLMaterial, _ name: String, _ folder: URL) throws -> String {
        var out = "\nnewmtl \(name)\n"
        for p in m { let p = p as! MDLMaterialProperty
            let word: String? = switch p.semantic { case .baseColor: "Kd"; case .specular: "Ks"; case .emission: "Ka"; case .specularExponent: "Ns"; case .opacity: "d"; case .materialIndexOfRefraction: "Ni"; case .roughness: "Pr"; case .metallic: "Pm"; default: nil }
            let map: String? = switch p.semantic { case .bump: "map_bump"; case .tangentSpaceNormal: "map_tangentSpaceNormal"; case .ambientOcclusion: "map_ao"; default: word.map { "map_" + $0 } }
            switch p.type {
            case .float: if let word { out += "\t\(word) \(p.floatValue)\n" }
            case .float3: if let word { let v = p.float3Value; out += "\t\(word) \(v.x) \(v.y) \(v.z)\n" }
            case .float4: if let word { let v = p.float4Value; out += "\t\(word) \(v.x) \(v.y) \(v.z)\n" }
            case .color: if let word, let c = p.color?.components { let v = c.count > 2 ? [c[0], c[1], c[2]] : [c[0], c[0], c[0]]; out += "\t\(word) " + v.map { "\(Float($0))" }.joined(separator: " ") + "\n" }
            case .string: if let map, let s = p.stringValue { out += "\t\(map) \(s)\n" }
            case .URL: if let map, let u = p.urlValue { out += "\t\(map) \(u.lastPathComponent)\n" }
            case .texture:
                guard let map, let t = p.textureSamplerValue?.texture else { continue }
                let file = (t.name.isEmpty ? "\(name)_\(p.name)" : t.name) + (t.name.lowercased().hasSuffix(".png") ? "" : ".png")
                if t.write(to: folder.appendingPathComponent(file)) { out += "\t\(map) \(file)\n" }
            default: break
            }
        }
        return out
    }
}
private extension SIMD3 where Scalar == Float { init(_ v: SIMD4<Float>) { self.init(v.x, v.y, v.z) } }
private func malformed(_ w: String) -> NSError { NSError(domain: "MDLErrorDomain", code: 0, userInfo: [NSLocalizedDescriptionKey: w]) }

// MARK: For printers

enum StereoFile {
    static func read(_ d: Data, _ name: String, _ a: any MDLMeshBufferAllocator) throws -> MDLMesh {
        var p: [vector_float3] = [], n: [vector_float3] = []
        d.withUnsafeBytes { b in
            let many = b.count >= 84 ? Int(b.loadUnaligned(fromByteOffset: 80, as: UInt32.self)) : 0
            // One in words begins with "solid", but so do some in bytes: those are as long as they say.
            if b.count >= 84, 84 + 50 * many == b.count || !b.starts(with: Array("solid".utf8)) {
                for i in 0..<min(many, (b.count - 84) / 50) {
                    let at = 84 + 50 * i
                    func three(_ k: Int) -> vector_float3 { [b.loadUnaligned(fromByteOffset: at + 12 * k, as: Float.self), b.loadUnaligned(fromByteOffset: at + 12 * k + 4, as: Float.self), b.loadUnaligned(fromByteOffset: at + 12 * k + 8, as: Float.self)] }
                    for k in 1...3 { p.append(three(k)); n.append(three(0)) }
                }
                return
            }
            var w = Words(b: b.bindMemory(to: UInt8.self)), now = vector_float3()
            while !w.isOver {
                switch w.word() {
                case "facet": _ = w.word(); let v = w.numbers(3); now = v.count == 3 ? [v[0], v[1], v[2]] : [0, 0, 0]
                case "vertex": let v = w.numbers(3); if v.count == 3 { p.append([v[0], v[1], v[2]]); n.append(now) }
                default: break
                }
                w.line()
            }
        }
        guard !p.isEmpty else { throw malformed("Malformed STL file") }
        for i in stride(from: 0, to: p.count - 2, by: 3) where n[i] == vector_float3() { let v = simd_cross(p[i + 1] - p[i], p[i + 2] - p[i]), l = simd_length(v); if l > 0 { for k in 0..<3 { n[i + k] = v / l } } }
        return MDLMesh(p, n, nil, [MDLSubmesh(name: name, (0..<UInt32(p.count)).map { $0 }, .uInt32, .triangles, nil, a)], a, name)
    }
    static func write(_ all: [(MDLMesh, matrix_float4x4)]) -> Data {
        var f: [(vector_float3, vector_float3, vector_float3)] = []
        for (m, t) in all { let p = (m.all(MDLVertexAttributePosition) ?? []).map { v in let v = t * SIMD4(v.x, v.y, v.z, 1); return vector_float3(v.x, v.y, v.z) }; for s in m.parts { let n = MDLSubmesh.cut(s.faces).map { Int($0) }; for i in stride(from: 0, to: n.count, by: 3) { f.append((p[n[i]], p[n[i + 1]], p[n[i + 2]])) } } }
        var d = Data("Apple ModelI/O".utf8)
        d.append(Data(count: 80 - d.count))
        withUnsafeBytes(of: UInt32(f.count)) { d.append(contentsOf: $0) }
        for (a, b, c) in f {
            let v = simd_cross(b - a, c - a), l = simd_length(v)
            for q in [l > 0 ? v / l : v, a, b, c] { for i in 0..<3 { withUnsafeBytes(of: q[i]) { d.append(contentsOf: $0) } } }
            d.append(contentsOf: [0, 0] as [UInt8])
        }
        return d
    }
}

// MARK: Stanford's

enum PolygonFile {
    private struct Field { let name: String, kind: String, long: String? }
    private static let sizes = ["char": 1, "int8": 1, "uchar": 1, "uint8": 1, "short": 2, "int16": 2, "ushort": 2, "uint16": 2, "int": 4, "int32": 4, "uint": 4, "uint32": 4, "float": 4, "float32": 4, "double": 8, "float64": 8]
    static func read(_ d: Data, _ name: String, _ a: any MDLMeshBufferAllocator, _ whole: Bool) throws -> MDLMesh {
        try d.withUnsafeBytes { raw in
            var w = Words(b: raw.bindMemory(to: UInt8.self)), form = "", kinds: [(String, Int, [Field])] = []
            guard w.word() == "ply" else { throw malformed("Malformed PLY file") }
            w.line()
            head: while true {
                if w.isOver { throw malformed("Malformed PLY file") }
                switch w.word() {
                case "format": form = w.word()
                case "element": let n = w.word(); kinds.append((n, Int(w.number() ?? 0), []))
                case "property": let k = w.word(); if k == "list" { let l = w.word(), k = w.word(); if !kinds.isEmpty { kinds[kinds.count - 1].2.append(Field(name: w.word(), kind: k, long: l)) } } else if !kinds.isEmpty { kinds[kinds.count - 1].2.append(Field(name: w.word(), kind: k, long: nil)) }
                case "end_header": w.line(); break head
                default: break
                }
                w.line()
            }
            let big = form == "binary_big_endian", text = form == "ascii"
            func one(_ k: String) throws -> Double {
                if text { while !w.next() { if w.isOver { throw malformed("Malformed PLY file") }; w.line() }; return w.number() ?? 0 }
                guard let s = sizes[k], w.at + s <= raw.count else { throw malformed("Malformed PLY file") }
                var bits: UInt64 = 0
                for i in 0..<s { bits |= UInt64(raw[w.at + (big ? s - 1 - i : i)]) << UInt64(8 * i) }
                w.at += s
                switch k {
                case "float", "float32": return Double(Float(bitPattern: UInt32(bits)))
                case "double", "float64": return Double(bitPattern: bits)
                case "char", "int8": return Double(Int8(bitPattern: UInt8(bits)))
                case "short", "int16": return Double(Int16(bitPattern: UInt16(bits)))
                case "int", "int32": return Double(Int32(bitPattern: UInt32(bits)))
                default: return Double(bits)
                }
            }
            var p: [vector_float3] = [], n: [vector_float3] = [], t: [vector_float2] = [], c: [vector_float4] = [], faces: [[UInt32]] = []
            for (kind, count, fields) in kinds {
                let names = fields.map(\.name)
                func place(_ any: [String]) -> Int? { any.lazy.compactMap { names.firstIndex(of: $0) }.first }
                let at = [["x"], ["y"], ["z"], ["nx"], ["ny"], ["nz"], ["s", "u", "texture_u"], ["t", "v", "texture_v"], ["red", "r", "diffuse_red"], ["green", "g", "diffuse_green"], ["blue", "b", "diffuse_blue"], ["alpha", "a", "diffuse_alpha"]].map(place)
                func part(_ i: Int) -> Float { at[i].map { fields[$0].kind.hasPrefix("uchar") || fields[$0].kind == "uint8" ? 1 / 255 : 1 } ?? 1 }
                for _ in 0..<count {
                    var v = [Double](repeating: 0, count: fields.count), list: [UInt32] = []
                    for (i, f) in fields.enumerated() {
                        if let l = f.long { let k = Int(try one(l)); let all = try (0..<max(0, k)).map { _ in try one(f.kind) }; if kind == "face", f.name.hasPrefix("vertex_ind") { list = all.map { UInt32(max(0, $0)) } } } else { v[i] = try one(f.kind) }
                    }
                    if kind == "face" { if list.count > 2 { faces.append(list) } } else if kind == "vertex" {
                        func get(_ i: Int) -> Float { at[i].map { Float(v[$0]) } ?? 0 }
                        p.append([get(0), get(1), get(2)])
                        if at[3] != nil { n.append([get(3), get(4), get(5)]) }
                        if at[6] != nil { t.append([get(6), get(7)]) }
                        if at[8] != nil { c.append([get(8) * part(8), get(9) * part(9), get(10) * part(10), at[11] == nil ? 1 : get(11) * part(11)]) }
                    }
                }
            }
            guard faces.allSatisfy({ $0.allSatisfy { Int($0) < p.count } }) else { throw malformed("Malformed PLY file") }
            let s = whole ? MDLSubmesh(name: name, faces: faces, nil, a) : MDLSubmesh(name: name, MDLSubmesh.cut(faces), .uInt32, .triangles, nil, a)
            return MDLMesh(p, n.isEmpty ? nil : n, t.isEmpty ? nil : t, colors: c.isEmpty ? nil : c, [s], a, name)
        }
    }
    static func write(_ all: [(MDLMesh, matrix_float4x4)]) -> Data {
        var lines = "", faces = "", count = 0, many = 0
        let hasN = all.contains { $0.0.vertexDescriptor.attributeNamed(MDLVertexAttributeNormal) != nil }, hasT = all.contains { $0.0.vertexDescriptor.attributeNamed(MDLVertexAttributeTextureCoordinate) != nil }, hasC = all.contains { $0.0.vertexDescriptor.attributeNamed(MDLVertexAttributeColor) != nil }
        for (m, turn) in all {
            guard let p = m.all(MDLVertexAttributePosition) else { continue }
            let n = m.all(MDLVertexAttributeNormal), t = m.all(MDLVertexAttributeTextureCoordinate), c = m.all(MDLVertexAttributeColor)
            for i in p.indices {
                let v = turn * SIMD4(p[i].x, p[i].y, p[i].z, 1)
                lines += "\(v.x) \(v.y) \(v.z)"
                if hasN { let v = n?[i] ?? SIMD4(); lines += " \(v.x) \(v.y) \(v.z)" }
                if hasT { let v = t?[i] ?? SIMD4(); lines += " \(v.x) \(v.y)" }
                if hasC { let v = (c?[i] ?? SIMD4(1, 1, 1, 1)) * 255; lines += " \(Int(v.x.rounded())) \(Int(v.y.rounded())) \(Int(v.z.rounded())) \(Int(v.w.rounded()))" }
                lines += "\n"
            }
            for s in m.parts { for f in s.faces { many += 1; faces += "\(f.count) " + f.map { "\(Int($0) + count)" }.joined(separator: " ") + "\n" } }
            count += p.count
        }
        let head = "ply\nformat ascii 1.0\ncomment Apple ModelI/O\nelement vertex \(count)\nproperty float x\nproperty float y\nproperty float z\n" + (hasN ? "property float nx\nproperty float ny\nproperty float nz\n" : "") + (hasT ? "property float s\nproperty float t\n" : "")
            + (hasC ? "property uchar red\nproperty uchar green\nproperty uchar blue\nproperty uchar alpha\n" : "") + "element face \(many)\nproperty list uchar int vertex_indices\nend_header\n"
        return Data((head + lines + faces).utf8)
    }
}
