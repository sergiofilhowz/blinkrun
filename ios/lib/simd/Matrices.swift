// Written by simd.py

public typealias float2x2 = simd_float2x2
public typealias matrix_float2x2 = simd_float2x2
@frozen public struct simd_float2x2: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD2<Float>, SIMD2<Float>)
    public init() { columns = (SIMD2<Float>(), SIMD2<Float>()) }
    public init(columns: (SIMD2<Float>, SIMD2<Float>)) { self.columns = columns }
    public init(_ c0: SIMD2<Float>, _ c1: SIMD2<Float>) { columns = (c0, c1) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Float>) { columns = (SIMD2<Float>(diagonal.x, 0), SIMD2<Float>(0, diagonal.y)) }
    public init(_ columns: [SIMD2<Float>]) { precondition(columns.count == 2, "Requires array of 2 vectors"); self.columns = (columns[0], columns[1]) }
    public init(rows: [SIMD2<Float>]) { precondition(rows.count == 2, "Requires array of 2 vectors"); columns = (SIMD2<Float>(rows[0].x, rows[1].x), SIMD2<Float>(rows[0].y, rows[1].y)) }
    public init(_ cmatrix: simd_float2x2) { self = cmatrix }
    public subscript(column: Int) -> SIMD2<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float2x2 { simd_transpose(self) }
    public var debugDescription: String { "simd_float2x2([" + [columns.0, columns.1].map { v in "[" + (0..<2).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float2x2, y: simd_float2x2) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 }
    public static prefix func - (x: simd_float2x2) -> simd_float2x2 { simd_float2x2(-x.columns.0, -x.columns.1) }
    @inline(__always) public static func + (x: simd_float2x2, y: simd_float2x2) -> simd_float2x2 { simd_float2x2(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1) }
    @inline(__always) public static func - (x: simd_float2x2, y: simd_float2x2) -> simd_float2x2 { simd_float2x2(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1) }
    public static func += (x: inout simd_float2x2, y: simd_float2x2) { x = x + y }
    public static func -= (x: inout simd_float2x2, y: simd_float2x2) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float2x2) -> simd_float2x2 { simd_float2x2(a * x.columns.0, a * x.columns.1) }
    @inline(__always) public static func * (x: simd_float2x2, a: Float) -> simd_float2x2 { a * x }
    public static func *= (x: inout simd_float2x2, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float2x2, y: SIMD2<Float>) -> SIMD2<Float> { (x.columns.0 * y.x).addingProduct(x.columns.1, y.y) }
    @inline(__always) public static func * (x: SIMD2<Float>, y: simd_float2x2) -> SIMD2<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float2x2, y: simd_float2x2) -> simd_float2x2 { simd_float2x2(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float2x2, y: simd_float3x2) -> simd_float3x2 { simd_float3x2(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float2x2, y: simd_float4x2) -> simd_float4x2 { simd_float4x2(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float2x2, y: simd_float2x2) { x = x * y }
    public var inverse: simd_float2x2 { simd_inverse(self) }
    public var determinant: Float { simd_determinant(self) }
}
public typealias float2x3 = simd_float2x3
public typealias matrix_float2x3 = simd_float2x3
@frozen public struct simd_float2x3: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD3<Float>, SIMD3<Float>)
    public init() { columns = (SIMD3<Float>(), SIMD3<Float>()) }
    public init(columns: (SIMD3<Float>, SIMD3<Float>)) { self.columns = columns }
    public init(_ c0: SIMD3<Float>, _ c1: SIMD3<Float>) { columns = (c0, c1) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Float>) { columns = (SIMD3<Float>(diagonal.x, 0, 0), SIMD3<Float>(0, diagonal.y, 0)) }
    public init(_ columns: [SIMD3<Float>]) { precondition(columns.count == 2, "Requires array of 2 vectors"); self.columns = (columns[0], columns[1]) }
    public init(rows: [SIMD2<Float>]) { precondition(rows.count == 3, "Requires array of 3 vectors"); columns = (SIMD3<Float>(rows[0].x, rows[1].x, rows[2].x), SIMD3<Float>(rows[0].y, rows[1].y, rows[2].y)) }
    public init(_ cmatrix: simd_float2x3) { self = cmatrix }
    public subscript(column: Int) -> SIMD3<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float3x2 { simd_transpose(self) }
    public var debugDescription: String { "simd_float2x3([" + [columns.0, columns.1].map { v in "[" + (0..<3).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float2x3, y: simd_float2x3) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 }
    public static prefix func - (x: simd_float2x3) -> simd_float2x3 { simd_float2x3(-x.columns.0, -x.columns.1) }
    @inline(__always) public static func + (x: simd_float2x3, y: simd_float2x3) -> simd_float2x3 { simd_float2x3(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1) }
    @inline(__always) public static func - (x: simd_float2x3, y: simd_float2x3) -> simd_float2x3 { simd_float2x3(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1) }
    public static func += (x: inout simd_float2x3, y: simd_float2x3) { x = x + y }
    public static func -= (x: inout simd_float2x3, y: simd_float2x3) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float2x3) -> simd_float2x3 { simd_float2x3(a * x.columns.0, a * x.columns.1) }
    @inline(__always) public static func * (x: simd_float2x3, a: Float) -> simd_float2x3 { a * x }
    public static func *= (x: inout simd_float2x3, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float2x3, y: SIMD2<Float>) -> SIMD3<Float> { (x.columns.0 * y.x).addingProduct(x.columns.1, y.y) }
    @inline(__always) public static func * (x: SIMD3<Float>, y: simd_float2x3) -> SIMD2<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float2x3, y: simd_float2x2) -> simd_float2x3 { simd_float2x3(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float2x3, y: simd_float3x2) -> simd_float3x3 { simd_float3x3(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float2x3, y: simd_float4x2) -> simd_float4x3 { simd_float4x3(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float2x3, y: simd_float2x2) { x = x * y }
}
public typealias float2x4 = simd_float2x4
public typealias matrix_float2x4 = simd_float2x4
@frozen public struct simd_float2x4: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD4<Float>, SIMD4<Float>)
    public init() { columns = (SIMD4<Float>(), SIMD4<Float>()) }
    public init(columns: (SIMD4<Float>, SIMD4<Float>)) { self.columns = columns }
    public init(_ c0: SIMD4<Float>, _ c1: SIMD4<Float>) { columns = (c0, c1) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Float>) { columns = (SIMD4<Float>(diagonal.x, 0, 0, 0), SIMD4<Float>(0, diagonal.y, 0, 0)) }
    public init(_ columns: [SIMD4<Float>]) { precondition(columns.count == 2, "Requires array of 2 vectors"); self.columns = (columns[0], columns[1]) }
    public init(rows: [SIMD2<Float>]) { precondition(rows.count == 4, "Requires array of 4 vectors"); columns = (SIMD4<Float>(rows[0].x, rows[1].x, rows[2].x, rows[3].x), SIMD4<Float>(rows[0].y, rows[1].y, rows[2].y, rows[3].y)) }
    public init(_ cmatrix: simd_float2x4) { self = cmatrix }
    public subscript(column: Int) -> SIMD4<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float4x2 { simd_transpose(self) }
    public var debugDescription: String { "simd_float2x4([" + [columns.0, columns.1].map { v in "[" + (0..<4).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float2x4, y: simd_float2x4) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 }
    public static prefix func - (x: simd_float2x4) -> simd_float2x4 { simd_float2x4(-x.columns.0, -x.columns.1) }
    @inline(__always) public static func + (x: simd_float2x4, y: simd_float2x4) -> simd_float2x4 { simd_float2x4(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1) }
    @inline(__always) public static func - (x: simd_float2x4, y: simd_float2x4) -> simd_float2x4 { simd_float2x4(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1) }
    public static func += (x: inout simd_float2x4, y: simd_float2x4) { x = x + y }
    public static func -= (x: inout simd_float2x4, y: simd_float2x4) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float2x4) -> simd_float2x4 { simd_float2x4(a * x.columns.0, a * x.columns.1) }
    @inline(__always) public static func * (x: simd_float2x4, a: Float) -> simd_float2x4 { a * x }
    public static func *= (x: inout simd_float2x4, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float2x4, y: SIMD2<Float>) -> SIMD4<Float> { (x.columns.0 * y.x).addingProduct(x.columns.1, y.y) }
    @inline(__always) public static func * (x: SIMD4<Float>, y: simd_float2x4) -> SIMD2<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float2x4, y: simd_float2x2) -> simd_float2x4 { simd_float2x4(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float2x4, y: simd_float3x2) -> simd_float3x4 { simd_float3x4(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float2x4, y: simd_float4x2) -> simd_float4x4 { simd_float4x4(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float2x4, y: simd_float2x2) { x = x * y }
}
public typealias float3x2 = simd_float3x2
public typealias matrix_float3x2 = simd_float3x2
@frozen public struct simd_float3x2: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>)
    public init() { columns = (SIMD2<Float>(), SIMD2<Float>(), SIMD2<Float>()) }
    public init(columns: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>)) { self.columns = columns }
    public init(_ c0: SIMD2<Float>, _ c1: SIMD2<Float>, _ c2: SIMD2<Float>) { columns = (c0, c1, c2) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Float>) { columns = (SIMD2<Float>(diagonal.x, 0), SIMD2<Float>(0, diagonal.y), SIMD2<Float>(0, 0)) }
    public init(_ columns: [SIMD2<Float>]) { precondition(columns.count == 3, "Requires array of 3 vectors"); self.columns = (columns[0], columns[1], columns[2]) }
    public init(rows: [SIMD3<Float>]) { precondition(rows.count == 2, "Requires array of 2 vectors"); columns = (SIMD2<Float>(rows[0].x, rows[1].x), SIMD2<Float>(rows[0].y, rows[1].y), SIMD2<Float>(rows[0].z, rows[1].z)) }
    public init(_ cmatrix: simd_float3x2) { self = cmatrix }
    public subscript(column: Int) -> SIMD2<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float2x3 { simd_transpose(self) }
    public var debugDescription: String { "simd_float3x2([" + [columns.0, columns.1, columns.2].map { v in "[" + (0..<2).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float3x2, y: simd_float3x2) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 }
    public static prefix func - (x: simd_float3x2) -> simd_float3x2 { simd_float3x2(-x.columns.0, -x.columns.1, -x.columns.2) }
    @inline(__always) public static func + (x: simd_float3x2, y: simd_float3x2) -> simd_float3x2 { simd_float3x2(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2) }
    @inline(__always) public static func - (x: simd_float3x2, y: simd_float3x2) -> simd_float3x2 { simd_float3x2(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2) }
    public static func += (x: inout simd_float3x2, y: simd_float3x2) { x = x + y }
    public static func -= (x: inout simd_float3x2, y: simd_float3x2) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float3x2) -> simd_float3x2 { simd_float3x2(a * x.columns.0, a * x.columns.1, a * x.columns.2) }
    @inline(__always) public static func * (x: simd_float3x2, a: Float) -> simd_float3x2 { a * x }
    public static func *= (x: inout simd_float3x2, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float3x2, y: SIMD3<Float>) -> SIMD2<Float> { ((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z) }
    @inline(__always) public static func * (x: SIMD2<Float>, y: simd_float3x2) -> SIMD3<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float3x2, y: simd_float2x3) -> simd_float2x2 { simd_float2x2(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float3x2, y: simd_float3x3) -> simd_float3x2 { simd_float3x2(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float3x2, y: simd_float4x3) -> simd_float4x2 { simd_float4x2(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float3x2, y: simd_float3x3) { x = x * y }
}
public typealias float3x3 = simd_float3x3
public typealias matrix_float3x3 = simd_float3x3
@frozen public struct simd_float3x3: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)
    public init() { columns = (SIMD3<Float>(), SIMD3<Float>(), SIMD3<Float>()) }
    public init(columns: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)) { self.columns = columns }
    public init(_ c0: SIMD3<Float>, _ c1: SIMD3<Float>, _ c2: SIMD3<Float>) { columns = (c0, c1, c2) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD3(repeating: scalar)) }
    public init(diagonal: SIMD3<Float>) { columns = (SIMD3<Float>(diagonal.x, 0, 0), SIMD3<Float>(0, diagonal.y, 0), SIMD3<Float>(0, 0, diagonal.z)) }
    public init(_ columns: [SIMD3<Float>]) { precondition(columns.count == 3, "Requires array of 3 vectors"); self.columns = (columns[0], columns[1], columns[2]) }
    public init(rows: [SIMD3<Float>]) { precondition(rows.count == 3, "Requires array of 3 vectors"); columns = (SIMD3<Float>(rows[0].x, rows[1].x, rows[2].x), SIMD3<Float>(rows[0].y, rows[1].y, rows[2].y), SIMD3<Float>(rows[0].z, rows[1].z, rows[2].z)) }
    public init(_ cmatrix: simd_float3x3) { self = cmatrix }
    public subscript(column: Int) -> SIMD3<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float3x3 { simd_transpose(self) }
    public var debugDescription: String { "simd_float3x3([" + [columns.0, columns.1, columns.2].map { v in "[" + (0..<3).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float3x3, y: simd_float3x3) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 }
    public static prefix func - (x: simd_float3x3) -> simd_float3x3 { simd_float3x3(-x.columns.0, -x.columns.1, -x.columns.2) }
    @inline(__always) public static func + (x: simd_float3x3, y: simd_float3x3) -> simd_float3x3 { simd_float3x3(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2) }
    @inline(__always) public static func - (x: simd_float3x3, y: simd_float3x3) -> simd_float3x3 { simd_float3x3(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2) }
    public static func += (x: inout simd_float3x3, y: simd_float3x3) { x = x + y }
    public static func -= (x: inout simd_float3x3, y: simd_float3x3) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float3x3) -> simd_float3x3 { simd_float3x3(a * x.columns.0, a * x.columns.1, a * x.columns.2) }
    @inline(__always) public static func * (x: simd_float3x3, a: Float) -> simd_float3x3 { a * x }
    public static func *= (x: inout simd_float3x3, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float3x3, y: SIMD3<Float>) -> SIMD3<Float> { ((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z) }
    @inline(__always) public static func * (x: SIMD3<Float>, y: simd_float3x3) -> SIMD3<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float3x3, y: simd_float2x3) -> simd_float2x3 { simd_float2x3(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float3x3, y: simd_float3x3) -> simd_float3x3 { simd_float3x3(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float3x3, y: simd_float4x3) -> simd_float4x3 { simd_float4x3(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float3x3, y: simd_float3x3) { x = x * y }
    public var inverse: simd_float3x3 { simd_inverse(self) }
    public var determinant: Float { simd_determinant(self) }
}
public typealias float3x4 = simd_float3x4
public typealias matrix_float3x4 = simd_float3x4
@frozen public struct simd_float3x4: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)
    public init() { columns = (SIMD4<Float>(), SIMD4<Float>(), SIMD4<Float>()) }
    public init(columns: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)) { self.columns = columns }
    public init(_ c0: SIMD4<Float>, _ c1: SIMD4<Float>, _ c2: SIMD4<Float>) { columns = (c0, c1, c2) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD3(repeating: scalar)) }
    public init(diagonal: SIMD3<Float>) { columns = (SIMD4<Float>(diagonal.x, 0, 0, 0), SIMD4<Float>(0, diagonal.y, 0, 0), SIMD4<Float>(0, 0, diagonal.z, 0)) }
    public init(_ columns: [SIMD4<Float>]) { precondition(columns.count == 3, "Requires array of 3 vectors"); self.columns = (columns[0], columns[1], columns[2]) }
    public init(rows: [SIMD3<Float>]) { precondition(rows.count == 4, "Requires array of 4 vectors"); columns = (SIMD4<Float>(rows[0].x, rows[1].x, rows[2].x, rows[3].x), SIMD4<Float>(rows[0].y, rows[1].y, rows[2].y, rows[3].y), SIMD4<Float>(rows[0].z, rows[1].z, rows[2].z, rows[3].z)) }
    public init(_ cmatrix: simd_float3x4) { self = cmatrix }
    public subscript(column: Int) -> SIMD4<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float4x3 { simd_transpose(self) }
    public var debugDescription: String { "simd_float3x4([" + [columns.0, columns.1, columns.2].map { v in "[" + (0..<4).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float3x4, y: simd_float3x4) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 }
    public static prefix func - (x: simd_float3x4) -> simd_float3x4 { simd_float3x4(-x.columns.0, -x.columns.1, -x.columns.2) }
    @inline(__always) public static func + (x: simd_float3x4, y: simd_float3x4) -> simd_float3x4 { simd_float3x4(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2) }
    @inline(__always) public static func - (x: simd_float3x4, y: simd_float3x4) -> simd_float3x4 { simd_float3x4(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2) }
    public static func += (x: inout simd_float3x4, y: simd_float3x4) { x = x + y }
    public static func -= (x: inout simd_float3x4, y: simd_float3x4) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float3x4) -> simd_float3x4 { simd_float3x4(a * x.columns.0, a * x.columns.1, a * x.columns.2) }
    @inline(__always) public static func * (x: simd_float3x4, a: Float) -> simd_float3x4 { a * x }
    public static func *= (x: inout simd_float3x4, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float3x4, y: SIMD3<Float>) -> SIMD4<Float> { ((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z) }
    @inline(__always) public static func * (x: SIMD4<Float>, y: simd_float3x4) -> SIMD3<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float3x4, y: simd_float2x3) -> simd_float2x4 { simd_float2x4(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float3x4, y: simd_float3x3) -> simd_float3x4 { simd_float3x4(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float3x4, y: simd_float4x3) -> simd_float4x4 { simd_float4x4(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float3x4, y: simd_float3x3) { x = x * y }
}
public typealias float4x2 = simd_float4x2
public typealias matrix_float4x2 = simd_float4x2
@frozen public struct simd_float4x2: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>, SIMD2<Float>)
    public init() { columns = (SIMD2<Float>(), SIMD2<Float>(), SIMD2<Float>(), SIMD2<Float>()) }
    public init(columns: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>, SIMD2<Float>)) { self.columns = columns }
    public init(_ c0: SIMD2<Float>, _ c1: SIMD2<Float>, _ c2: SIMD2<Float>, _ c3: SIMD2<Float>) { columns = (c0, c1, c2, c3) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Float>) { columns = (SIMD2<Float>(diagonal.x, 0), SIMD2<Float>(0, diagonal.y), SIMD2<Float>(0, 0), SIMD2<Float>(0, 0)) }
    public init(_ columns: [SIMD2<Float>]) { precondition(columns.count == 4, "Requires array of 4 vectors"); self.columns = (columns[0], columns[1], columns[2], columns[3]) }
    public init(rows: [SIMD4<Float>]) { precondition(rows.count == 2, "Requires array of 2 vectors"); columns = (SIMD2<Float>(rows[0].x, rows[1].x), SIMD2<Float>(rows[0].y, rows[1].y), SIMD2<Float>(rows[0].z, rows[1].z), SIMD2<Float>(rows[0].w, rows[1].w)) }
    public init(_ cmatrix: simd_float4x2) { self = cmatrix }
    public subscript(column: Int) -> SIMD2<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; case 3: return columns.3; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float2x4 { simd_transpose(self) }
    public var debugDescription: String { "simd_float4x2([" + [columns.0, columns.1, columns.2, columns.3].map { v in "[" + (0..<2).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float4x2, y: simd_float4x2) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 && x.columns.3 == y.columns.3 }
    public static prefix func - (x: simd_float4x2) -> simd_float4x2 { simd_float4x2(-x.columns.0, -x.columns.1, -x.columns.2, -x.columns.3) }
    @inline(__always) public static func + (x: simd_float4x2, y: simd_float4x2) -> simd_float4x2 { simd_float4x2(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2, x.columns.3 + y.columns.3) }
    @inline(__always) public static func - (x: simd_float4x2, y: simd_float4x2) -> simd_float4x2 { simd_float4x2(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2, x.columns.3 - y.columns.3) }
    public static func += (x: inout simd_float4x2, y: simd_float4x2) { x = x + y }
    public static func -= (x: inout simd_float4x2, y: simd_float4x2) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float4x2) -> simd_float4x2 { simd_float4x2(a * x.columns.0, a * x.columns.1, a * x.columns.2, a * x.columns.3) }
    @inline(__always) public static func * (x: simd_float4x2, a: Float) -> simd_float4x2 { a * x }
    public static func *= (x: inout simd_float4x2, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float4x2, y: SIMD4<Float>) -> SIMD2<Float> { (((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z)).addingProduct(x.columns.3, y.w) }
    @inline(__always) public static func * (x: SIMD2<Float>, y: simd_float4x2) -> SIMD4<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float4x2, y: simd_float2x4) -> simd_float2x2 { simd_float2x2(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float4x2, y: simd_float3x4) -> simd_float3x2 { simd_float3x2(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float4x2, y: simd_float4x4) -> simd_float4x2 { simd_float4x2(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float4x2, y: simd_float4x4) { x = x * y }
}
public typealias float4x3 = simd_float4x3
public typealias matrix_float4x3 = simd_float4x3
@frozen public struct simd_float4x3: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)
    public init() { columns = (SIMD3<Float>(), SIMD3<Float>(), SIMD3<Float>(), SIMD3<Float>()) }
    public init(columns: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)) { self.columns = columns }
    public init(_ c0: SIMD3<Float>, _ c1: SIMD3<Float>, _ c2: SIMD3<Float>, _ c3: SIMD3<Float>) { columns = (c0, c1, c2, c3) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD3(repeating: scalar)) }
    public init(diagonal: SIMD3<Float>) { columns = (SIMD3<Float>(diagonal.x, 0, 0), SIMD3<Float>(0, diagonal.y, 0), SIMD3<Float>(0, 0, diagonal.z), SIMD3<Float>(0, 0, 0)) }
    public init(_ columns: [SIMD3<Float>]) { precondition(columns.count == 4, "Requires array of 4 vectors"); self.columns = (columns[0], columns[1], columns[2], columns[3]) }
    public init(rows: [SIMD4<Float>]) { precondition(rows.count == 3, "Requires array of 3 vectors"); columns = (SIMD3<Float>(rows[0].x, rows[1].x, rows[2].x), SIMD3<Float>(rows[0].y, rows[1].y, rows[2].y), SIMD3<Float>(rows[0].z, rows[1].z, rows[2].z), SIMD3<Float>(rows[0].w, rows[1].w, rows[2].w)) }
    public init(_ cmatrix: simd_float4x3) { self = cmatrix }
    public subscript(column: Int) -> SIMD3<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; case 3: return columns.3; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float3x4 { simd_transpose(self) }
    public var debugDescription: String { "simd_float4x3([" + [columns.0, columns.1, columns.2, columns.3].map { v in "[" + (0..<3).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float4x3, y: simd_float4x3) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 && x.columns.3 == y.columns.3 }
    public static prefix func - (x: simd_float4x3) -> simd_float4x3 { simd_float4x3(-x.columns.0, -x.columns.1, -x.columns.2, -x.columns.3) }
    @inline(__always) public static func + (x: simd_float4x3, y: simd_float4x3) -> simd_float4x3 { simd_float4x3(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2, x.columns.3 + y.columns.3) }
    @inline(__always) public static func - (x: simd_float4x3, y: simd_float4x3) -> simd_float4x3 { simd_float4x3(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2, x.columns.3 - y.columns.3) }
    public static func += (x: inout simd_float4x3, y: simd_float4x3) { x = x + y }
    public static func -= (x: inout simd_float4x3, y: simd_float4x3) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float4x3) -> simd_float4x3 { simd_float4x3(a * x.columns.0, a * x.columns.1, a * x.columns.2, a * x.columns.3) }
    @inline(__always) public static func * (x: simd_float4x3, a: Float) -> simd_float4x3 { a * x }
    public static func *= (x: inout simd_float4x3, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float4x3, y: SIMD4<Float>) -> SIMD3<Float> { (((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z)).addingProduct(x.columns.3, y.w) }
    @inline(__always) public static func * (x: SIMD3<Float>, y: simd_float4x3) -> SIMD4<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float4x3, y: simd_float2x4) -> simd_float2x3 { simd_float2x3(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float4x3, y: simd_float3x4) -> simd_float3x3 { simd_float3x3(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float4x3, y: simd_float4x4) -> simd_float4x3 { simd_float4x3(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float4x3, y: simd_float4x4) { x = x * y }
}
public typealias float4x4 = simd_float4x4
public typealias matrix_float4x4 = simd_float4x4
@frozen public struct simd_float4x4: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)
    public init() { columns = (SIMD4<Float>(), SIMD4<Float>(), SIMD4<Float>(), SIMD4<Float>()) }
    public init(columns: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)) { self.columns = columns }
    public init(_ c0: SIMD4<Float>, _ c1: SIMD4<Float>, _ c2: SIMD4<Float>, _ c3: SIMD4<Float>) { columns = (c0, c1, c2, c3) }
    public init(_ scalar: Float) { self.init(diagonal: SIMD4(repeating: scalar)) }
    public init(diagonal: SIMD4<Float>) { columns = (SIMD4<Float>(diagonal.x, 0, 0, 0), SIMD4<Float>(0, diagonal.y, 0, 0), SIMD4<Float>(0, 0, diagonal.z, 0), SIMD4<Float>(0, 0, 0, diagonal.w)) }
    public init(_ columns: [SIMD4<Float>]) { precondition(columns.count == 4, "Requires array of 4 vectors"); self.columns = (columns[0], columns[1], columns[2], columns[3]) }
    public init(rows: [SIMD4<Float>]) { precondition(rows.count == 4, "Requires array of 4 vectors"); columns = (SIMD4<Float>(rows[0].x, rows[1].x, rows[2].x, rows[3].x), SIMD4<Float>(rows[0].y, rows[1].y, rows[2].y, rows[3].y), SIMD4<Float>(rows[0].z, rows[1].z, rows[2].z, rows[3].z), SIMD4<Float>(rows[0].w, rows[1].w, rows[2].w, rows[3].w)) }
    public init(_ cmatrix: simd_float4x4) { self = cmatrix }
    public subscript(column: Int) -> SIMD4<Float> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; case 3: return columns.3; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Float { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_float4x4 { simd_transpose(self) }
    public var debugDescription: String { "simd_float4x4([" + [columns.0, columns.1, columns.2, columns.3].map { v in "[" + (0..<4).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_float4x4, y: simd_float4x4) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 && x.columns.3 == y.columns.3 }
    public static prefix func - (x: simd_float4x4) -> simd_float4x4 { simd_float4x4(-x.columns.0, -x.columns.1, -x.columns.2, -x.columns.3) }
    @inline(__always) public static func + (x: simd_float4x4, y: simd_float4x4) -> simd_float4x4 { simd_float4x4(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2, x.columns.3 + y.columns.3) }
    @inline(__always) public static func - (x: simd_float4x4, y: simd_float4x4) -> simd_float4x4 { simd_float4x4(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2, x.columns.3 - y.columns.3) }
    public static func += (x: inout simd_float4x4, y: simd_float4x4) { x = x + y }
    public static func -= (x: inout simd_float4x4, y: simd_float4x4) { x = x - y }
    @inline(__always) public static func * (a: Float, x: simd_float4x4) -> simd_float4x4 { simd_float4x4(a * x.columns.0, a * x.columns.1, a * x.columns.2, a * x.columns.3) }
    @inline(__always) public static func * (x: simd_float4x4, a: Float) -> simd_float4x4 { a * x }
    public static func *= (x: inout simd_float4x4, a: Float) { x = a * x }
    @inline(__always) public static func * (x: simd_float4x4, y: SIMD4<Float>) -> SIMD4<Float> { (((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z)).addingProduct(x.columns.3, y.w) }
    @inline(__always) public static func * (x: SIMD4<Float>, y: simd_float4x4) -> SIMD4<Float> { y.transpose * x }
    @inline(__always) public static func * (x: simd_float4x4, y: simd_float2x4) -> simd_float2x4 { simd_float2x4(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_float4x4, y: simd_float3x4) -> simd_float3x4 { simd_float3x4(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_float4x4, y: simd_float4x4) -> simd_float4x4 { simd_float4x4(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_float4x4, y: simd_float4x4) { x = x * y }
    public var inverse: simd_float4x4 { simd_inverse(self) }
    public var determinant: Float { simd_determinant(self) }
}
@inline(__always) public func simd_mul(_ x: simd_float2x2, _ y: simd_float2x2) -> simd_float2x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x2, _ y: simd_float2x2) -> simd_float2x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float2x2, _ y: simd_float3x2) -> simd_float3x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x2, _ y: simd_float3x2) -> simd_float3x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float2x2, _ y: simd_float4x2) -> simd_float4x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x2, _ y: simd_float4x2) -> simd_float4x2 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float2x2) -> simd_float2x2 { simd_float2x2(SIMD2<Float>(x.columns.0.x, x.columns.1.x), SIMD2<Float>(x.columns.0.y, x.columns.1.y)) }
@inline(__always) public func matrix_transpose(_ x: simd_float2x2) -> simd_float2x2 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float2x2, _ y: SIMD2<Float>) -> SIMD2<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD2<Float>, _ y: simd_float2x2) -> SIMD2<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float2x2) -> simd_float2x2 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float2x2, _ y: SIMD2<Float>) -> SIMD2<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float2x2) -> simd_float2x2 { a * x }
@inline(__always) public func simd_add(_ x: simd_float2x2, _ y: simd_float2x2) -> simd_float2x2 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float2x2, _ y: simd_float2x2) -> simd_float2x2 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float2x2, _ b: Float, _ y: simd_float2x2) -> simd_float2x2 { simd_float2x2((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1)) }
public func simd_equal(_ x: simd_float2x2, _ y: simd_float2x2) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float2x2, _ y: simd_float2x2, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float2x2, _ y: simd_float2x2, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) }
public func simd_matrix(_ c0: SIMD2<Float>, _ c1: SIMD2<Float>) -> simd_float2x2 { simd_float2x2(c0, c1) }
public func simd_matrix_from_rows(_ r0: SIMD2<Float>, _ r1: SIMD2<Float>) -> simd_float2x2 { simd_float2x2(SIMD2<Float>(r0.x, r1.x), SIMD2<Float>(r0.y, r1.y)) }
public func simd_diagonal_matrix(_ x: SIMD2<Float>) -> simd_float2x2 { simd_float2x2(diagonal: x) }
public let matrix_identity_float2x2 = simd_float2x2(1)
public func matrix_invert(_ x: simd_float2x2) -> simd_float2x2 { simd_inverse(x) }
public func matrix_determinant(_ x: simd_float2x2) -> Float { simd_determinant(x) }
@inline(__always) public func simd_mul(_ x: simd_float2x3, _ y: simd_float2x2) -> simd_float2x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x3, _ y: simd_float2x2) -> simd_float2x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float2x3, _ y: simd_float3x2) -> simd_float3x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x3, _ y: simd_float3x2) -> simd_float3x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float2x3, _ y: simd_float4x2) -> simd_float4x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x3, _ y: simd_float4x2) -> simd_float4x3 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float2x3) -> simd_float3x2 { simd_float3x2(SIMD2<Float>(x.columns.0.x, x.columns.1.x), SIMD2<Float>(x.columns.0.y, x.columns.1.y), SIMD2<Float>(x.columns.0.z, x.columns.1.z)) }
@inline(__always) public func matrix_transpose(_ x: simd_float2x3) -> simd_float3x2 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float2x3, _ y: SIMD2<Float>) -> SIMD3<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD3<Float>, _ y: simd_float2x3) -> SIMD2<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float2x3) -> simd_float2x3 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float2x3, _ y: SIMD2<Float>) -> SIMD3<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float2x3) -> simd_float2x3 { a * x }
@inline(__always) public func simd_add(_ x: simd_float2x3, _ y: simd_float2x3) -> simd_float2x3 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float2x3, _ y: simd_float2x3) -> simd_float2x3 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float2x3, _ b: Float, _ y: simd_float2x3) -> simd_float2x3 { simd_float2x3((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1)) }
public func simd_equal(_ x: simd_float2x3, _ y: simd_float2x3) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float2x3, _ y: simd_float2x3, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float2x3, _ y: simd_float2x3, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) }
public func simd_matrix(_ c0: SIMD3<Float>, _ c1: SIMD3<Float>) -> simd_float2x3 { simd_float2x3(c0, c1) }
public func simd_matrix_from_rows(_ r0: SIMD2<Float>, _ r1: SIMD2<Float>, _ r2: SIMD2<Float>) -> simd_float2x3 { simd_float2x3(SIMD3<Float>(r0.x, r1.x, r2.x), SIMD3<Float>(r0.y, r1.y, r2.y)) }
@inline(__always) public func simd_mul(_ x: simd_float2x4, _ y: simd_float2x2) -> simd_float2x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x4, _ y: simd_float2x2) -> simd_float2x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float2x4, _ y: simd_float3x2) -> simd_float3x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x4, _ y: simd_float3x2) -> simd_float3x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float2x4, _ y: simd_float4x2) -> simd_float4x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float2x4, _ y: simd_float4x2) -> simd_float4x4 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float2x4) -> simd_float4x2 { simd_float4x2(SIMD2<Float>(x.columns.0.x, x.columns.1.x), SIMD2<Float>(x.columns.0.y, x.columns.1.y), SIMD2<Float>(x.columns.0.z, x.columns.1.z), SIMD2<Float>(x.columns.0.w, x.columns.1.w)) }
@inline(__always) public func matrix_transpose(_ x: simd_float2x4) -> simd_float4x2 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float2x4, _ y: SIMD2<Float>) -> SIMD4<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD4<Float>, _ y: simd_float2x4) -> SIMD2<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float2x4) -> simd_float2x4 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float2x4, _ y: SIMD2<Float>) -> SIMD4<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float2x4) -> simd_float2x4 { a * x }
@inline(__always) public func simd_add(_ x: simd_float2x4, _ y: simd_float2x4) -> simd_float2x4 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float2x4, _ y: simd_float2x4) -> simd_float2x4 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float2x4, _ b: Float, _ y: simd_float2x4) -> simd_float2x4 { simd_float2x4((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1)) }
public func simd_equal(_ x: simd_float2x4, _ y: simd_float2x4) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float2x4, _ y: simd_float2x4, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float2x4, _ y: simd_float2x4, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) }
public func simd_matrix(_ c0: SIMD4<Float>, _ c1: SIMD4<Float>) -> simd_float2x4 { simd_float2x4(c0, c1) }
public func simd_matrix_from_rows(_ r0: SIMD2<Float>, _ r1: SIMD2<Float>, _ r2: SIMD2<Float>, _ r3: SIMD2<Float>) -> simd_float2x4 { simd_float2x4(SIMD4<Float>(r0.x, r1.x, r2.x, r3.x), SIMD4<Float>(r0.y, r1.y, r2.y, r3.y)) }
@inline(__always) public func simd_mul(_ x: simd_float3x2, _ y: simd_float2x3) -> simd_float2x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x2, _ y: simd_float2x3) -> simd_float2x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float3x2, _ y: simd_float3x3) -> simd_float3x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x2, _ y: simd_float3x3) -> simd_float3x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float3x2, _ y: simd_float4x3) -> simd_float4x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x2, _ y: simd_float4x3) -> simd_float4x2 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float3x2) -> simd_float2x3 { simd_float2x3(SIMD3<Float>(x.columns.0.x, x.columns.1.x, x.columns.2.x), SIMD3<Float>(x.columns.0.y, x.columns.1.y, x.columns.2.y)) }
@inline(__always) public func matrix_transpose(_ x: simd_float3x2) -> simd_float2x3 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float3x2, _ y: SIMD3<Float>) -> SIMD2<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD2<Float>, _ y: simd_float3x2) -> SIMD3<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float3x2) -> simd_float3x2 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float3x2, _ y: SIMD3<Float>) -> SIMD2<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float3x2) -> simd_float3x2 { a * x }
@inline(__always) public func simd_add(_ x: simd_float3x2, _ y: simd_float3x2) -> simd_float3x2 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float3x2, _ y: simd_float3x2) -> simd_float3x2 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float3x2, _ b: Float, _ y: simd_float3x2) -> simd_float3x2 { simd_float3x2((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2)) }
public func simd_equal(_ x: simd_float3x2, _ y: simd_float3x2) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float3x2, _ y: simd_float3x2, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float3x2, _ y: simd_float3x2, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) }
public func simd_matrix(_ c0: SIMD2<Float>, _ c1: SIMD2<Float>, _ c2: SIMD2<Float>) -> simd_float3x2 { simd_float3x2(c0, c1, c2) }
public func simd_matrix_from_rows(_ r0: SIMD3<Float>, _ r1: SIMD3<Float>) -> simd_float3x2 { simd_float3x2(SIMD2<Float>(r0.x, r1.x), SIMD2<Float>(r0.y, r1.y), SIMD2<Float>(r0.z, r1.z)) }
@inline(__always) public func simd_mul(_ x: simd_float3x3, _ y: simd_float2x3) -> simd_float2x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x3, _ y: simd_float2x3) -> simd_float2x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float3x3, _ y: simd_float3x3) -> simd_float3x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x3, _ y: simd_float3x3) -> simd_float3x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float3x3, _ y: simd_float4x3) -> simd_float4x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x3, _ y: simd_float4x3) -> simd_float4x3 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float3x3) -> simd_float3x3 { simd_float3x3(SIMD3<Float>(x.columns.0.x, x.columns.1.x, x.columns.2.x), SIMD3<Float>(x.columns.0.y, x.columns.1.y, x.columns.2.y), SIMD3<Float>(x.columns.0.z, x.columns.1.z, x.columns.2.z)) }
@inline(__always) public func matrix_transpose(_ x: simd_float3x3) -> simd_float3x3 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float3x3, _ y: SIMD3<Float>) -> SIMD3<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD3<Float>, _ y: simd_float3x3) -> SIMD3<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float3x3) -> simd_float3x3 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float3x3, _ y: SIMD3<Float>) -> SIMD3<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float3x3) -> simd_float3x3 { a * x }
@inline(__always) public func simd_add(_ x: simd_float3x3, _ y: simd_float3x3) -> simd_float3x3 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float3x3, _ y: simd_float3x3) -> simd_float3x3 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float3x3, _ b: Float, _ y: simd_float3x3) -> simd_float3x3 { simd_float3x3((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2)) }
public func simd_equal(_ x: simd_float3x3, _ y: simd_float3x3) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float3x3, _ y: simd_float3x3, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float3x3, _ y: simd_float3x3, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) }
public func simd_matrix(_ c0: SIMD3<Float>, _ c1: SIMD3<Float>, _ c2: SIMD3<Float>) -> simd_float3x3 { simd_float3x3(c0, c1, c2) }
public func simd_matrix_from_rows(_ r0: SIMD3<Float>, _ r1: SIMD3<Float>, _ r2: SIMD3<Float>) -> simd_float3x3 { simd_float3x3(SIMD3<Float>(r0.x, r1.x, r2.x), SIMD3<Float>(r0.y, r1.y, r2.y), SIMD3<Float>(r0.z, r1.z, r2.z)) }
public func simd_diagonal_matrix(_ x: SIMD3<Float>) -> simd_float3x3 { simd_float3x3(diagonal: x) }
public let matrix_identity_float3x3 = simd_float3x3(1)
public func matrix_invert(_ x: simd_float3x3) -> simd_float3x3 { simd_inverse(x) }
public func matrix_determinant(_ x: simd_float3x3) -> Float { simd_determinant(x) }
@inline(__always) public func simd_mul(_ x: simd_float3x4, _ y: simd_float2x3) -> simd_float2x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x4, _ y: simd_float2x3) -> simd_float2x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float3x4, _ y: simd_float3x3) -> simd_float3x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x4, _ y: simd_float3x3) -> simd_float3x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float3x4, _ y: simd_float4x3) -> simd_float4x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float3x4, _ y: simd_float4x3) -> simd_float4x4 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float3x4) -> simd_float4x3 { simd_float4x3(SIMD3<Float>(x.columns.0.x, x.columns.1.x, x.columns.2.x), SIMD3<Float>(x.columns.0.y, x.columns.1.y, x.columns.2.y), SIMD3<Float>(x.columns.0.z, x.columns.1.z, x.columns.2.z), SIMD3<Float>(x.columns.0.w, x.columns.1.w, x.columns.2.w)) }
@inline(__always) public func matrix_transpose(_ x: simd_float3x4) -> simd_float4x3 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float3x4, _ y: SIMD3<Float>) -> SIMD4<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD4<Float>, _ y: simd_float3x4) -> SIMD3<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float3x4) -> simd_float3x4 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float3x4, _ y: SIMD3<Float>) -> SIMD4<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float3x4) -> simd_float3x4 { a * x }
@inline(__always) public func simd_add(_ x: simd_float3x4, _ y: simd_float3x4) -> simd_float3x4 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float3x4, _ y: simd_float3x4) -> simd_float3x4 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float3x4, _ b: Float, _ y: simd_float3x4) -> simd_float3x4 { simd_float3x4((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2)) }
public func simd_equal(_ x: simd_float3x4, _ y: simd_float3x4) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float3x4, _ y: simd_float3x4, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float3x4, _ y: simd_float3x4, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) }
public func simd_matrix(_ c0: SIMD4<Float>, _ c1: SIMD4<Float>, _ c2: SIMD4<Float>) -> simd_float3x4 { simd_float3x4(c0, c1, c2) }
public func simd_matrix_from_rows(_ r0: SIMD3<Float>, _ r1: SIMD3<Float>, _ r2: SIMD3<Float>, _ r3: SIMD3<Float>) -> simd_float3x4 { simd_float3x4(SIMD4<Float>(r0.x, r1.x, r2.x, r3.x), SIMD4<Float>(r0.y, r1.y, r2.y, r3.y), SIMD4<Float>(r0.z, r1.z, r2.z, r3.z)) }
@inline(__always) public func simd_mul(_ x: simd_float4x2, _ y: simd_float2x4) -> simd_float2x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x2, _ y: simd_float2x4) -> simd_float2x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float4x2, _ y: simd_float3x4) -> simd_float3x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x2, _ y: simd_float3x4) -> simd_float3x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float4x2, _ y: simd_float4x4) -> simd_float4x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x2, _ y: simd_float4x4) -> simd_float4x2 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float4x2) -> simd_float2x4 { simd_float2x4(SIMD4<Float>(x.columns.0.x, x.columns.1.x, x.columns.2.x, x.columns.3.x), SIMD4<Float>(x.columns.0.y, x.columns.1.y, x.columns.2.y, x.columns.3.y)) }
@inline(__always) public func matrix_transpose(_ x: simd_float4x2) -> simd_float2x4 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float4x2, _ y: SIMD4<Float>) -> SIMD2<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD2<Float>, _ y: simd_float4x2) -> SIMD4<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float4x2) -> simd_float4x2 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float4x2, _ y: SIMD4<Float>) -> SIMD2<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float4x2) -> simd_float4x2 { a * x }
@inline(__always) public func simd_add(_ x: simd_float4x2, _ y: simd_float4x2) -> simd_float4x2 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float4x2, _ y: simd_float4x2) -> simd_float4x2 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float4x2, _ b: Float, _ y: simd_float4x2) -> simd_float4x2 { simd_float4x2((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2), (b * y.columns.3).addingProduct(a, x.columns.3)) }
public func simd_equal(_ x: simd_float4x2, _ y: simd_float4x2) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float4x2, _ y: simd_float4x2, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements(x.columns.3, y.columns.3, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float4x2, _ y: simd_float4x2, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements_relative(x.columns.3, y.columns.3, tolerance) }
public func simd_matrix(_ c0: SIMD2<Float>, _ c1: SIMD2<Float>, _ c2: SIMD2<Float>, _ c3: SIMD2<Float>) -> simd_float4x2 { simd_float4x2(c0, c1, c2, c3) }
public func simd_matrix_from_rows(_ r0: SIMD4<Float>, _ r1: SIMD4<Float>) -> simd_float4x2 { simd_float4x2(SIMD2<Float>(r0.x, r1.x), SIMD2<Float>(r0.y, r1.y), SIMD2<Float>(r0.z, r1.z), SIMD2<Float>(r0.w, r1.w)) }
@inline(__always) public func simd_mul(_ x: simd_float4x3, _ y: simd_float2x4) -> simd_float2x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x3, _ y: simd_float2x4) -> simd_float2x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float4x3, _ y: simd_float3x4) -> simd_float3x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x3, _ y: simd_float3x4) -> simd_float3x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float4x3, _ y: simd_float4x4) -> simd_float4x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x3, _ y: simd_float4x4) -> simd_float4x3 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float4x3) -> simd_float3x4 { simd_float3x4(SIMD4<Float>(x.columns.0.x, x.columns.1.x, x.columns.2.x, x.columns.3.x), SIMD4<Float>(x.columns.0.y, x.columns.1.y, x.columns.2.y, x.columns.3.y), SIMD4<Float>(x.columns.0.z, x.columns.1.z, x.columns.2.z, x.columns.3.z)) }
@inline(__always) public func matrix_transpose(_ x: simd_float4x3) -> simd_float3x4 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float4x3, _ y: SIMD4<Float>) -> SIMD3<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD3<Float>, _ y: simd_float4x3) -> SIMD4<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float4x3) -> simd_float4x3 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float4x3, _ y: SIMD4<Float>) -> SIMD3<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float4x3) -> simd_float4x3 { a * x }
@inline(__always) public func simd_add(_ x: simd_float4x3, _ y: simd_float4x3) -> simd_float4x3 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float4x3, _ y: simd_float4x3) -> simd_float4x3 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float4x3, _ b: Float, _ y: simd_float4x3) -> simd_float4x3 { simd_float4x3((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2), (b * y.columns.3).addingProduct(a, x.columns.3)) }
public func simd_equal(_ x: simd_float4x3, _ y: simd_float4x3) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float4x3, _ y: simd_float4x3, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements(x.columns.3, y.columns.3, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float4x3, _ y: simd_float4x3, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements_relative(x.columns.3, y.columns.3, tolerance) }
public func simd_matrix(_ c0: SIMD3<Float>, _ c1: SIMD3<Float>, _ c2: SIMD3<Float>, _ c3: SIMD3<Float>) -> simd_float4x3 { simd_float4x3(c0, c1, c2, c3) }
public func simd_matrix_from_rows(_ r0: SIMD4<Float>, _ r1: SIMD4<Float>, _ r2: SIMD4<Float>) -> simd_float4x3 { simd_float4x3(SIMD3<Float>(r0.x, r1.x, r2.x), SIMD3<Float>(r0.y, r1.y, r2.y), SIMD3<Float>(r0.z, r1.z, r2.z), SIMD3<Float>(r0.w, r1.w, r2.w)) }
@inline(__always) public func simd_mul(_ x: simd_float4x4, _ y: simd_float2x4) -> simd_float2x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x4, _ y: simd_float2x4) -> simd_float2x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float4x4, _ y: simd_float3x4) -> simd_float3x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x4, _ y: simd_float3x4) -> simd_float3x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_float4x4, _ y: simd_float4x4) -> simd_float4x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_float4x4, _ y: simd_float4x4) -> simd_float4x4 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_float4x4) -> simd_float4x4 { simd_float4x4(SIMD4<Float>(x.columns.0.x, x.columns.1.x, x.columns.2.x, x.columns.3.x), SIMD4<Float>(x.columns.0.y, x.columns.1.y, x.columns.2.y, x.columns.3.y), SIMD4<Float>(x.columns.0.z, x.columns.1.z, x.columns.2.z, x.columns.3.z), SIMD4<Float>(x.columns.0.w, x.columns.1.w, x.columns.2.w, x.columns.3.w)) }
@inline(__always) public func matrix_transpose(_ x: simd_float4x4) -> simd_float4x4 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_float4x4, _ y: SIMD4<Float>) -> SIMD4<Float> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD4<Float>, _ y: simd_float4x4) -> SIMD4<Float> { x * y }
@inline(__always) public func simd_mul(_ a: Float, _ x: simd_float4x4) -> simd_float4x4 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_float4x4, _ y: SIMD4<Float>) -> SIMD4<Float> { x * y }
@inline(__always) public func matrix_scale(_ a: Float, _ x: simd_float4x4) -> simd_float4x4 { a * x }
@inline(__always) public func simd_add(_ x: simd_float4x4, _ y: simd_float4x4) -> simd_float4x4 { x + y }
@inline(__always) public func simd_sub(_ x: simd_float4x4, _ y: simd_float4x4) -> simd_float4x4 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Float, _ x: simd_float4x4, _ b: Float, _ y: simd_float4x4) -> simd_float4x4 { simd_float4x4((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2), (b * y.columns.3).addingProduct(a, x.columns.3)) }
public func simd_equal(_ x: simd_float4x4, _ y: simd_float4x4) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_float4x4, _ y: simd_float4x4, _ tolerance: Float) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements(x.columns.3, y.columns.3, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_float4x4, _ y: simd_float4x4, _ tolerance: Float) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements_relative(x.columns.3, y.columns.3, tolerance) }
public func simd_matrix(_ c0: SIMD4<Float>, _ c1: SIMD4<Float>, _ c2: SIMD4<Float>, _ c3: SIMD4<Float>) -> simd_float4x4 { simd_float4x4(c0, c1, c2, c3) }
public func simd_matrix_from_rows(_ r0: SIMD4<Float>, _ r1: SIMD4<Float>, _ r2: SIMD4<Float>, _ r3: SIMD4<Float>) -> simd_float4x4 { simd_float4x4(SIMD4<Float>(r0.x, r1.x, r2.x, r3.x), SIMD4<Float>(r0.y, r1.y, r2.y, r3.y), SIMD4<Float>(r0.z, r1.z, r2.z, r3.z), SIMD4<Float>(r0.w, r1.w, r2.w, r3.w)) }
public func simd_diagonal_matrix(_ x: SIMD4<Float>) -> simd_float4x4 { simd_float4x4(diagonal: x) }
public let matrix_identity_float4x4 = simd_float4x4(1)
public func matrix_invert(_ x: simd_float4x4) -> simd_float4x4 { simd_inverse(x) }
public func matrix_determinant(_ x: simd_float4x4) -> Float { simd_determinant(x) }
@inline(__always) private func less(_ a: Float, _ b: Float, _ c: Float, _ d: Float) -> Float { (-(c * d)).addingProduct(a, b) }
public func simd_determinant(_ m: simd_float2x2) -> Float { less(m.columns.0.x, m.columns.1.y, m.columns.0.y, m.columns.1.x) }
public func simd_determinant(_ m: simd_float3x3) -> Float { simd_dot(m.columns.0, simd_cross(m.columns.1, m.columns.2)) }
public func simd_determinant(_ m: simd_float4x4) -> Float {
    let (a, b, c, d) = m.columns
    let s0 = less(a.x, b.y, b.x, a.y), s1 = less(a.x, b.z, b.x, a.z), s2 = less(a.x, b.w, b.x, a.w), s3 = less(a.y, b.z, b.y, a.z), s4 = less(a.y, b.w, b.y, a.w), s5 = less(a.z, b.w, b.z, a.w)
    let c5 = less(c.z, d.w, d.z, c.w), c4 = less(c.y, d.w, d.y, c.w), c3 = less(c.y, d.z, d.y, c.z), c2 = less(c.x, d.w, d.x, c.w), c1 = less(c.x, d.z, d.x, c.z), c0 = less(c.x, d.y, d.x, c.y)
    return s0 * c5 - s1 * c4 + s2 * c3 + s3 * c2 - s4 * c1 + s5 * c0
}
// One that has no inverse gives what dividing by nothing does.
public func simd_inverse(_ m: simd_float2x2) -> simd_float2x2 {
    let r = 1 / simd_determinant(m), (a, b) = m.columns
    return simd_float2x2(SIMD2(b.y * r, -a.y * r), SIMD2(-b.x * r, a.x * r))
}
public func simd_inverse(_ m: simd_float3x3) -> simd_float3x3 {
    let (a, b, c) = m.columns, x = simd_cross(b, c), y = simd_cross(c, a), z = simd_cross(a, b), r = 1 / simd_dot(a, x)
    return simd_transpose(simd_float3x3(x * r, y * r, z * r))
}
public func simd_inverse(_ m: simd_float4x4) -> simd_float4x4 {
    let (a, b, c, d) = m.columns
    let s0 = less(a.x, b.y, b.x, a.y), s1 = less(a.x, b.z, b.x, a.z), s2 = less(a.x, b.w, b.x, a.w), s3 = less(a.y, b.z, b.y, a.z), s4 = less(a.y, b.w, b.y, a.w), s5 = less(a.z, b.w, b.z, a.w)
    let c5 = less(c.z, d.w, d.z, c.w), c4 = less(c.y, d.w, d.y, c.w), c3 = less(c.y, d.z, d.y, c.z), c2 = less(c.x, d.w, d.x, c.w), c1 = less(c.x, d.z, d.x, c.z), c0 = less(c.x, d.y, d.x, c.y)
    let r = 1 / (s0 * c5 - s1 * c4 + s2 * c3 + s3 * c2 - s4 * c1 + s5 * c0)
    return simd_float4x4(
        SIMD4(b.y * c5 - b.z * c4 + b.w * c3, -a.y * c5 + a.z * c4 - a.w * c3, d.y * s5 - d.z * s4 + d.w * s3, -c.y * s5 + c.z * s4 - c.w * s3) * r,
        SIMD4(-b.x * c5 + b.z * c2 - b.w * c1, a.x * c5 - a.z * c2 + a.w * c1, -d.x * s5 + d.z * s2 - d.w * s1, c.x * s5 - c.z * s2 + c.w * s1) * r,
        SIMD4(b.x * c4 - b.y * c2 + b.w * c0, -a.x * c4 + a.y * c2 - a.w * c0, d.x * s4 - d.y * s2 + d.w * s0, -c.x * s4 + c.y * s2 - c.w * s0) * r,
        SIMD4(-b.x * c3 + b.y * c1 - b.z * c0, a.x * c3 - a.y * c1 + a.z * c0, -d.x * s3 + d.y * s1 - d.z * s0, c.x * s3 - c.y * s1 + c.z * s0) * r)
}
public typealias double2x2 = simd_double2x2
public typealias matrix_double2x2 = simd_double2x2
@frozen public struct simd_double2x2: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD2<Double>, SIMD2<Double>)
    public init() { columns = (SIMD2<Double>(), SIMD2<Double>()) }
    public init(columns: (SIMD2<Double>, SIMD2<Double>)) { self.columns = columns }
    public init(_ c0: SIMD2<Double>, _ c1: SIMD2<Double>) { columns = (c0, c1) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Double>) { columns = (SIMD2<Double>(diagonal.x, 0), SIMD2<Double>(0, diagonal.y)) }
    public init(_ columns: [SIMD2<Double>]) { precondition(columns.count == 2, "Requires array of 2 vectors"); self.columns = (columns[0], columns[1]) }
    public init(rows: [SIMD2<Double>]) { precondition(rows.count == 2, "Requires array of 2 vectors"); columns = (SIMD2<Double>(rows[0].x, rows[1].x), SIMD2<Double>(rows[0].y, rows[1].y)) }
    public init(_ cmatrix: simd_double2x2) { self = cmatrix }
    public subscript(column: Int) -> SIMD2<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double2x2 { simd_transpose(self) }
    public var debugDescription: String { "simd_double2x2([" + [columns.0, columns.1].map { v in "[" + (0..<2).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double2x2, y: simd_double2x2) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 }
    public static prefix func - (x: simd_double2x2) -> simd_double2x2 { simd_double2x2(-x.columns.0, -x.columns.1) }
    @inline(__always) public static func + (x: simd_double2x2, y: simd_double2x2) -> simd_double2x2 { simd_double2x2(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1) }
    @inline(__always) public static func - (x: simd_double2x2, y: simd_double2x2) -> simd_double2x2 { simd_double2x2(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1) }
    public static func += (x: inout simd_double2x2, y: simd_double2x2) { x = x + y }
    public static func -= (x: inout simd_double2x2, y: simd_double2x2) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double2x2) -> simd_double2x2 { simd_double2x2(a * x.columns.0, a * x.columns.1) }
    @inline(__always) public static func * (x: simd_double2x2, a: Double) -> simd_double2x2 { a * x }
    public static func *= (x: inout simd_double2x2, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double2x2, y: SIMD2<Double>) -> SIMD2<Double> { (x.columns.0 * y.x).addingProduct(x.columns.1, y.y) }
    @inline(__always) public static func * (x: SIMD2<Double>, y: simd_double2x2) -> SIMD2<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double2x2, y: simd_double2x2) -> simd_double2x2 { simd_double2x2(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double2x2, y: simd_double3x2) -> simd_double3x2 { simd_double3x2(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double2x2, y: simd_double4x2) -> simd_double4x2 { simd_double4x2(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double2x2, y: simd_double2x2) { x = x * y }
    public var inverse: simd_double2x2 { simd_inverse(self) }
    public var determinant: Double { simd_determinant(self) }
}
public typealias double2x3 = simd_double2x3
public typealias matrix_double2x3 = simd_double2x3
@frozen public struct simd_double2x3: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD3<Double>, SIMD3<Double>)
    public init() { columns = (SIMD3<Double>(), SIMD3<Double>()) }
    public init(columns: (SIMD3<Double>, SIMD3<Double>)) { self.columns = columns }
    public init(_ c0: SIMD3<Double>, _ c1: SIMD3<Double>) { columns = (c0, c1) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Double>) { columns = (SIMD3<Double>(diagonal.x, 0, 0), SIMD3<Double>(0, diagonal.y, 0)) }
    public init(_ columns: [SIMD3<Double>]) { precondition(columns.count == 2, "Requires array of 2 vectors"); self.columns = (columns[0], columns[1]) }
    public init(rows: [SIMD2<Double>]) { precondition(rows.count == 3, "Requires array of 3 vectors"); columns = (SIMD3<Double>(rows[0].x, rows[1].x, rows[2].x), SIMD3<Double>(rows[0].y, rows[1].y, rows[2].y)) }
    public init(_ cmatrix: simd_double2x3) { self = cmatrix }
    public subscript(column: Int) -> SIMD3<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double3x2 { simd_transpose(self) }
    public var debugDescription: String { "simd_double2x3([" + [columns.0, columns.1].map { v in "[" + (0..<3).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double2x3, y: simd_double2x3) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 }
    public static prefix func - (x: simd_double2x3) -> simd_double2x3 { simd_double2x3(-x.columns.0, -x.columns.1) }
    @inline(__always) public static func + (x: simd_double2x3, y: simd_double2x3) -> simd_double2x3 { simd_double2x3(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1) }
    @inline(__always) public static func - (x: simd_double2x3, y: simd_double2x3) -> simd_double2x3 { simd_double2x3(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1) }
    public static func += (x: inout simd_double2x3, y: simd_double2x3) { x = x + y }
    public static func -= (x: inout simd_double2x3, y: simd_double2x3) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double2x3) -> simd_double2x3 { simd_double2x3(a * x.columns.0, a * x.columns.1) }
    @inline(__always) public static func * (x: simd_double2x3, a: Double) -> simd_double2x3 { a * x }
    public static func *= (x: inout simd_double2x3, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double2x3, y: SIMD2<Double>) -> SIMD3<Double> { (x.columns.0 * y.x).addingProduct(x.columns.1, y.y) }
    @inline(__always) public static func * (x: SIMD3<Double>, y: simd_double2x3) -> SIMD2<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double2x3, y: simd_double2x2) -> simd_double2x3 { simd_double2x3(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double2x3, y: simd_double3x2) -> simd_double3x3 { simd_double3x3(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double2x3, y: simd_double4x2) -> simd_double4x3 { simd_double4x3(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double2x3, y: simd_double2x2) { x = x * y }
}
public typealias double2x4 = simd_double2x4
public typealias matrix_double2x4 = simd_double2x4
@frozen public struct simd_double2x4: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD4<Double>, SIMD4<Double>)
    public init() { columns = (SIMD4<Double>(), SIMD4<Double>()) }
    public init(columns: (SIMD4<Double>, SIMD4<Double>)) { self.columns = columns }
    public init(_ c0: SIMD4<Double>, _ c1: SIMD4<Double>) { columns = (c0, c1) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Double>) { columns = (SIMD4<Double>(diagonal.x, 0, 0, 0), SIMD4<Double>(0, diagonal.y, 0, 0)) }
    public init(_ columns: [SIMD4<Double>]) { precondition(columns.count == 2, "Requires array of 2 vectors"); self.columns = (columns[0], columns[1]) }
    public init(rows: [SIMD2<Double>]) { precondition(rows.count == 4, "Requires array of 4 vectors"); columns = (SIMD4<Double>(rows[0].x, rows[1].x, rows[2].x, rows[3].x), SIMD4<Double>(rows[0].y, rows[1].y, rows[2].y, rows[3].y)) }
    public init(_ cmatrix: simd_double2x4) { self = cmatrix }
    public subscript(column: Int) -> SIMD4<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double4x2 { simd_transpose(self) }
    public var debugDescription: String { "simd_double2x4([" + [columns.0, columns.1].map { v in "[" + (0..<4).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double2x4, y: simd_double2x4) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 }
    public static prefix func - (x: simd_double2x4) -> simd_double2x4 { simd_double2x4(-x.columns.0, -x.columns.1) }
    @inline(__always) public static func + (x: simd_double2x4, y: simd_double2x4) -> simd_double2x4 { simd_double2x4(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1) }
    @inline(__always) public static func - (x: simd_double2x4, y: simd_double2x4) -> simd_double2x4 { simd_double2x4(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1) }
    public static func += (x: inout simd_double2x4, y: simd_double2x4) { x = x + y }
    public static func -= (x: inout simd_double2x4, y: simd_double2x4) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double2x4) -> simd_double2x4 { simd_double2x4(a * x.columns.0, a * x.columns.1) }
    @inline(__always) public static func * (x: simd_double2x4, a: Double) -> simd_double2x4 { a * x }
    public static func *= (x: inout simd_double2x4, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double2x4, y: SIMD2<Double>) -> SIMD4<Double> { (x.columns.0 * y.x).addingProduct(x.columns.1, y.y) }
    @inline(__always) public static func * (x: SIMD4<Double>, y: simd_double2x4) -> SIMD2<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double2x4, y: simd_double2x2) -> simd_double2x4 { simd_double2x4(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double2x4, y: simd_double3x2) -> simd_double3x4 { simd_double3x4(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double2x4, y: simd_double4x2) -> simd_double4x4 { simd_double4x4(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double2x4, y: simd_double2x2) { x = x * y }
}
public typealias double3x2 = simd_double3x2
public typealias matrix_double3x2 = simd_double3x2
@frozen public struct simd_double3x2: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD2<Double>, SIMD2<Double>, SIMD2<Double>)
    public init() { columns = (SIMD2<Double>(), SIMD2<Double>(), SIMD2<Double>()) }
    public init(columns: (SIMD2<Double>, SIMD2<Double>, SIMD2<Double>)) { self.columns = columns }
    public init(_ c0: SIMD2<Double>, _ c1: SIMD2<Double>, _ c2: SIMD2<Double>) { columns = (c0, c1, c2) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Double>) { columns = (SIMD2<Double>(diagonal.x, 0), SIMD2<Double>(0, diagonal.y), SIMD2<Double>(0, 0)) }
    public init(_ columns: [SIMD2<Double>]) { precondition(columns.count == 3, "Requires array of 3 vectors"); self.columns = (columns[0], columns[1], columns[2]) }
    public init(rows: [SIMD3<Double>]) { precondition(rows.count == 2, "Requires array of 2 vectors"); columns = (SIMD2<Double>(rows[0].x, rows[1].x), SIMD2<Double>(rows[0].y, rows[1].y), SIMD2<Double>(rows[0].z, rows[1].z)) }
    public init(_ cmatrix: simd_double3x2) { self = cmatrix }
    public subscript(column: Int) -> SIMD2<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double2x3 { simd_transpose(self) }
    public var debugDescription: String { "simd_double3x2([" + [columns.0, columns.1, columns.2].map { v in "[" + (0..<2).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double3x2, y: simd_double3x2) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 }
    public static prefix func - (x: simd_double3x2) -> simd_double3x2 { simd_double3x2(-x.columns.0, -x.columns.1, -x.columns.2) }
    @inline(__always) public static func + (x: simd_double3x2, y: simd_double3x2) -> simd_double3x2 { simd_double3x2(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2) }
    @inline(__always) public static func - (x: simd_double3x2, y: simd_double3x2) -> simd_double3x2 { simd_double3x2(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2) }
    public static func += (x: inout simd_double3x2, y: simd_double3x2) { x = x + y }
    public static func -= (x: inout simd_double3x2, y: simd_double3x2) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double3x2) -> simd_double3x2 { simd_double3x2(a * x.columns.0, a * x.columns.1, a * x.columns.2) }
    @inline(__always) public static func * (x: simd_double3x2, a: Double) -> simd_double3x2 { a * x }
    public static func *= (x: inout simd_double3x2, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double3x2, y: SIMD3<Double>) -> SIMD2<Double> { ((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z) }
    @inline(__always) public static func * (x: SIMD2<Double>, y: simd_double3x2) -> SIMD3<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double3x2, y: simd_double2x3) -> simd_double2x2 { simd_double2x2(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double3x2, y: simd_double3x3) -> simd_double3x2 { simd_double3x2(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double3x2, y: simd_double4x3) -> simd_double4x2 { simd_double4x2(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double3x2, y: simd_double3x3) { x = x * y }
}
public typealias double3x3 = simd_double3x3
public typealias matrix_double3x3 = simd_double3x3
@frozen public struct simd_double3x3: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD3<Double>, SIMD3<Double>, SIMD3<Double>)
    public init() { columns = (SIMD3<Double>(), SIMD3<Double>(), SIMD3<Double>()) }
    public init(columns: (SIMD3<Double>, SIMD3<Double>, SIMD3<Double>)) { self.columns = columns }
    public init(_ c0: SIMD3<Double>, _ c1: SIMD3<Double>, _ c2: SIMD3<Double>) { columns = (c0, c1, c2) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD3(repeating: scalar)) }
    public init(diagonal: SIMD3<Double>) { columns = (SIMD3<Double>(diagonal.x, 0, 0), SIMD3<Double>(0, diagonal.y, 0), SIMD3<Double>(0, 0, diagonal.z)) }
    public init(_ columns: [SIMD3<Double>]) { precondition(columns.count == 3, "Requires array of 3 vectors"); self.columns = (columns[0], columns[1], columns[2]) }
    public init(rows: [SIMD3<Double>]) { precondition(rows.count == 3, "Requires array of 3 vectors"); columns = (SIMD3<Double>(rows[0].x, rows[1].x, rows[2].x), SIMD3<Double>(rows[0].y, rows[1].y, rows[2].y), SIMD3<Double>(rows[0].z, rows[1].z, rows[2].z)) }
    public init(_ cmatrix: simd_double3x3) { self = cmatrix }
    public subscript(column: Int) -> SIMD3<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double3x3 { simd_transpose(self) }
    public var debugDescription: String { "simd_double3x3([" + [columns.0, columns.1, columns.2].map { v in "[" + (0..<3).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double3x3, y: simd_double3x3) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 }
    public static prefix func - (x: simd_double3x3) -> simd_double3x3 { simd_double3x3(-x.columns.0, -x.columns.1, -x.columns.2) }
    @inline(__always) public static func + (x: simd_double3x3, y: simd_double3x3) -> simd_double3x3 { simd_double3x3(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2) }
    @inline(__always) public static func - (x: simd_double3x3, y: simd_double3x3) -> simd_double3x3 { simd_double3x3(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2) }
    public static func += (x: inout simd_double3x3, y: simd_double3x3) { x = x + y }
    public static func -= (x: inout simd_double3x3, y: simd_double3x3) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double3x3) -> simd_double3x3 { simd_double3x3(a * x.columns.0, a * x.columns.1, a * x.columns.2) }
    @inline(__always) public static func * (x: simd_double3x3, a: Double) -> simd_double3x3 { a * x }
    public static func *= (x: inout simd_double3x3, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double3x3, y: SIMD3<Double>) -> SIMD3<Double> { ((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z) }
    @inline(__always) public static func * (x: SIMD3<Double>, y: simd_double3x3) -> SIMD3<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double3x3, y: simd_double2x3) -> simd_double2x3 { simd_double2x3(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double3x3, y: simd_double3x3) -> simd_double3x3 { simd_double3x3(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double3x3, y: simd_double4x3) -> simd_double4x3 { simd_double4x3(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double3x3, y: simd_double3x3) { x = x * y }
    public var inverse: simd_double3x3 { simd_inverse(self) }
    public var determinant: Double { simd_determinant(self) }
}
public typealias double3x4 = simd_double3x4
public typealias matrix_double3x4 = simd_double3x4
@frozen public struct simd_double3x4: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD4<Double>, SIMD4<Double>, SIMD4<Double>)
    public init() { columns = (SIMD4<Double>(), SIMD4<Double>(), SIMD4<Double>()) }
    public init(columns: (SIMD4<Double>, SIMD4<Double>, SIMD4<Double>)) { self.columns = columns }
    public init(_ c0: SIMD4<Double>, _ c1: SIMD4<Double>, _ c2: SIMD4<Double>) { columns = (c0, c1, c2) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD3(repeating: scalar)) }
    public init(diagonal: SIMD3<Double>) { columns = (SIMD4<Double>(diagonal.x, 0, 0, 0), SIMD4<Double>(0, diagonal.y, 0, 0), SIMD4<Double>(0, 0, diagonal.z, 0)) }
    public init(_ columns: [SIMD4<Double>]) { precondition(columns.count == 3, "Requires array of 3 vectors"); self.columns = (columns[0], columns[1], columns[2]) }
    public init(rows: [SIMD3<Double>]) { precondition(rows.count == 4, "Requires array of 4 vectors"); columns = (SIMD4<Double>(rows[0].x, rows[1].x, rows[2].x, rows[3].x), SIMD4<Double>(rows[0].y, rows[1].y, rows[2].y, rows[3].y), SIMD4<Double>(rows[0].z, rows[1].z, rows[2].z, rows[3].z)) }
    public init(_ cmatrix: simd_double3x4) { self = cmatrix }
    public subscript(column: Int) -> SIMD4<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double4x3 { simd_transpose(self) }
    public var debugDescription: String { "simd_double3x4([" + [columns.0, columns.1, columns.2].map { v in "[" + (0..<4).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double3x4, y: simd_double3x4) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 }
    public static prefix func - (x: simd_double3x4) -> simd_double3x4 { simd_double3x4(-x.columns.0, -x.columns.1, -x.columns.2) }
    @inline(__always) public static func + (x: simd_double3x4, y: simd_double3x4) -> simd_double3x4 { simd_double3x4(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2) }
    @inline(__always) public static func - (x: simd_double3x4, y: simd_double3x4) -> simd_double3x4 { simd_double3x4(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2) }
    public static func += (x: inout simd_double3x4, y: simd_double3x4) { x = x + y }
    public static func -= (x: inout simd_double3x4, y: simd_double3x4) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double3x4) -> simd_double3x4 { simd_double3x4(a * x.columns.0, a * x.columns.1, a * x.columns.2) }
    @inline(__always) public static func * (x: simd_double3x4, a: Double) -> simd_double3x4 { a * x }
    public static func *= (x: inout simd_double3x4, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double3x4, y: SIMD3<Double>) -> SIMD4<Double> { ((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z) }
    @inline(__always) public static func * (x: SIMD4<Double>, y: simd_double3x4) -> SIMD3<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double3x4, y: simd_double2x3) -> simd_double2x4 { simd_double2x4(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double3x4, y: simd_double3x3) -> simd_double3x4 { simd_double3x4(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double3x4, y: simd_double4x3) -> simd_double4x4 { simd_double4x4(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double3x4, y: simd_double3x3) { x = x * y }
}
public typealias double4x2 = simd_double4x2
public typealias matrix_double4x2 = simd_double4x2
@frozen public struct simd_double4x2: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD2<Double>, SIMD2<Double>, SIMD2<Double>, SIMD2<Double>)
    public init() { columns = (SIMD2<Double>(), SIMD2<Double>(), SIMD2<Double>(), SIMD2<Double>()) }
    public init(columns: (SIMD2<Double>, SIMD2<Double>, SIMD2<Double>, SIMD2<Double>)) { self.columns = columns }
    public init(_ c0: SIMD2<Double>, _ c1: SIMD2<Double>, _ c2: SIMD2<Double>, _ c3: SIMD2<Double>) { columns = (c0, c1, c2, c3) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD2(repeating: scalar)) }
    public init(diagonal: SIMD2<Double>) { columns = (SIMD2<Double>(diagonal.x, 0), SIMD2<Double>(0, diagonal.y), SIMD2<Double>(0, 0), SIMD2<Double>(0, 0)) }
    public init(_ columns: [SIMD2<Double>]) { precondition(columns.count == 4, "Requires array of 4 vectors"); self.columns = (columns[0], columns[1], columns[2], columns[3]) }
    public init(rows: [SIMD4<Double>]) { precondition(rows.count == 2, "Requires array of 2 vectors"); columns = (SIMD2<Double>(rows[0].x, rows[1].x), SIMD2<Double>(rows[0].y, rows[1].y), SIMD2<Double>(rows[0].z, rows[1].z), SIMD2<Double>(rows[0].w, rows[1].w)) }
    public init(_ cmatrix: simd_double4x2) { self = cmatrix }
    public subscript(column: Int) -> SIMD2<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; case 3: return columns.3; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double2x4 { simd_transpose(self) }
    public var debugDescription: String { "simd_double4x2([" + [columns.0, columns.1, columns.2, columns.3].map { v in "[" + (0..<2).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double4x2, y: simd_double4x2) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 && x.columns.3 == y.columns.3 }
    public static prefix func - (x: simd_double4x2) -> simd_double4x2 { simd_double4x2(-x.columns.0, -x.columns.1, -x.columns.2, -x.columns.3) }
    @inline(__always) public static func + (x: simd_double4x2, y: simd_double4x2) -> simd_double4x2 { simd_double4x2(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2, x.columns.3 + y.columns.3) }
    @inline(__always) public static func - (x: simd_double4x2, y: simd_double4x2) -> simd_double4x2 { simd_double4x2(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2, x.columns.3 - y.columns.3) }
    public static func += (x: inout simd_double4x2, y: simd_double4x2) { x = x + y }
    public static func -= (x: inout simd_double4x2, y: simd_double4x2) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double4x2) -> simd_double4x2 { simd_double4x2(a * x.columns.0, a * x.columns.1, a * x.columns.2, a * x.columns.3) }
    @inline(__always) public static func * (x: simd_double4x2, a: Double) -> simd_double4x2 { a * x }
    public static func *= (x: inout simd_double4x2, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double4x2, y: SIMD4<Double>) -> SIMD2<Double> { (((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z)).addingProduct(x.columns.3, y.w) }
    @inline(__always) public static func * (x: SIMD2<Double>, y: simd_double4x2) -> SIMD4<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double4x2, y: simd_double2x4) -> simd_double2x2 { simd_double2x2(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double4x2, y: simd_double3x4) -> simd_double3x2 { simd_double3x2(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double4x2, y: simd_double4x4) -> simd_double4x2 { simd_double4x2(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double4x2, y: simd_double4x4) { x = x * y }
}
public typealias double4x3 = simd_double4x3
public typealias matrix_double4x3 = simd_double4x3
@frozen public struct simd_double4x3: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD3<Double>, SIMD3<Double>, SIMD3<Double>, SIMD3<Double>)
    public init() { columns = (SIMD3<Double>(), SIMD3<Double>(), SIMD3<Double>(), SIMD3<Double>()) }
    public init(columns: (SIMD3<Double>, SIMD3<Double>, SIMD3<Double>, SIMD3<Double>)) { self.columns = columns }
    public init(_ c0: SIMD3<Double>, _ c1: SIMD3<Double>, _ c2: SIMD3<Double>, _ c3: SIMD3<Double>) { columns = (c0, c1, c2, c3) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD3(repeating: scalar)) }
    public init(diagonal: SIMD3<Double>) { columns = (SIMD3<Double>(diagonal.x, 0, 0), SIMD3<Double>(0, diagonal.y, 0), SIMD3<Double>(0, 0, diagonal.z), SIMD3<Double>(0, 0, 0)) }
    public init(_ columns: [SIMD3<Double>]) { precondition(columns.count == 4, "Requires array of 4 vectors"); self.columns = (columns[0], columns[1], columns[2], columns[3]) }
    public init(rows: [SIMD4<Double>]) { precondition(rows.count == 3, "Requires array of 3 vectors"); columns = (SIMD3<Double>(rows[0].x, rows[1].x, rows[2].x), SIMD3<Double>(rows[0].y, rows[1].y, rows[2].y), SIMD3<Double>(rows[0].z, rows[1].z, rows[2].z), SIMD3<Double>(rows[0].w, rows[1].w, rows[2].w)) }
    public init(_ cmatrix: simd_double4x3) { self = cmatrix }
    public subscript(column: Int) -> SIMD3<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; case 3: return columns.3; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double3x4 { simd_transpose(self) }
    public var debugDescription: String { "simd_double4x3([" + [columns.0, columns.1, columns.2, columns.3].map { v in "[" + (0..<3).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double4x3, y: simd_double4x3) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 && x.columns.3 == y.columns.3 }
    public static prefix func - (x: simd_double4x3) -> simd_double4x3 { simd_double4x3(-x.columns.0, -x.columns.1, -x.columns.2, -x.columns.3) }
    @inline(__always) public static func + (x: simd_double4x3, y: simd_double4x3) -> simd_double4x3 { simd_double4x3(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2, x.columns.3 + y.columns.3) }
    @inline(__always) public static func - (x: simd_double4x3, y: simd_double4x3) -> simd_double4x3 { simd_double4x3(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2, x.columns.3 - y.columns.3) }
    public static func += (x: inout simd_double4x3, y: simd_double4x3) { x = x + y }
    public static func -= (x: inout simd_double4x3, y: simd_double4x3) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double4x3) -> simd_double4x3 { simd_double4x3(a * x.columns.0, a * x.columns.1, a * x.columns.2, a * x.columns.3) }
    @inline(__always) public static func * (x: simd_double4x3, a: Double) -> simd_double4x3 { a * x }
    public static func *= (x: inout simd_double4x3, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double4x3, y: SIMD4<Double>) -> SIMD3<Double> { (((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z)).addingProduct(x.columns.3, y.w) }
    @inline(__always) public static func * (x: SIMD3<Double>, y: simd_double4x3) -> SIMD4<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double4x3, y: simd_double2x4) -> simd_double2x3 { simd_double2x3(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double4x3, y: simd_double3x4) -> simd_double3x3 { simd_double3x3(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double4x3, y: simd_double4x4) -> simd_double4x3 { simd_double4x3(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double4x3, y: simd_double4x4) { x = x * y }
}
public typealias double4x4 = simd_double4x4
public typealias matrix_double4x4 = simd_double4x4
@frozen public struct simd_double4x4: Equatable, CustomDebugStringConvertible, Sendable {
    public var columns: (SIMD4<Double>, SIMD4<Double>, SIMD4<Double>, SIMD4<Double>)
    public init() { columns = (SIMD4<Double>(), SIMD4<Double>(), SIMD4<Double>(), SIMD4<Double>()) }
    public init(columns: (SIMD4<Double>, SIMD4<Double>, SIMD4<Double>, SIMD4<Double>)) { self.columns = columns }
    public init(_ c0: SIMD4<Double>, _ c1: SIMD4<Double>, _ c2: SIMD4<Double>, _ c3: SIMD4<Double>) { columns = (c0, c1, c2, c3) }
    public init(_ scalar: Double) { self.init(diagonal: SIMD4(repeating: scalar)) }
    public init(diagonal: SIMD4<Double>) { columns = (SIMD4<Double>(diagonal.x, 0, 0, 0), SIMD4<Double>(0, diagonal.y, 0, 0), SIMD4<Double>(0, 0, diagonal.z, 0), SIMD4<Double>(0, 0, 0, diagonal.w)) }
    public init(_ columns: [SIMD4<Double>]) { precondition(columns.count == 4, "Requires array of 4 vectors"); self.columns = (columns[0], columns[1], columns[2], columns[3]) }
    public init(rows: [SIMD4<Double>]) { precondition(rows.count == 4, "Requires array of 4 vectors"); columns = (SIMD4<Double>(rows[0].x, rows[1].x, rows[2].x, rows[3].x), SIMD4<Double>(rows[0].y, rows[1].y, rows[2].y, rows[3].y), SIMD4<Double>(rows[0].z, rows[1].z, rows[2].z, rows[3].z), SIMD4<Double>(rows[0].w, rows[1].w, rows[2].w, rows[3].w)) }
    public init(_ cmatrix: simd_double4x4) { self = cmatrix }
    public subscript(column: Int) -> SIMD4<Double> {
        get { switch column { case 0: return columns.0; case 1: return columns.1; case 2: return columns.2; case 3: return columns.3; default: preconditionFailure("Column index out of range") } }
        set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("Column index out of range") } }
    }
    public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
    public var transpose: simd_double4x4 { simd_transpose(self) }
    public var debugDescription: String { "simd_double4x4([" + [columns.0, columns.1, columns.2, columns.3].map { v in "[" + (0..<4).map { "\(v[$0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
    public static func == (x: simd_double4x4, y: simd_double4x4) -> Bool { x.columns.0 == y.columns.0 && x.columns.1 == y.columns.1 && x.columns.2 == y.columns.2 && x.columns.3 == y.columns.3 }
    public static prefix func - (x: simd_double4x4) -> simd_double4x4 { simd_double4x4(-x.columns.0, -x.columns.1, -x.columns.2, -x.columns.3) }
    @inline(__always) public static func + (x: simd_double4x4, y: simd_double4x4) -> simd_double4x4 { simd_double4x4(x.columns.0 + y.columns.0, x.columns.1 + y.columns.1, x.columns.2 + y.columns.2, x.columns.3 + y.columns.3) }
    @inline(__always) public static func - (x: simd_double4x4, y: simd_double4x4) -> simd_double4x4 { simd_double4x4(x.columns.0 - y.columns.0, x.columns.1 - y.columns.1, x.columns.2 - y.columns.2, x.columns.3 - y.columns.3) }
    public static func += (x: inout simd_double4x4, y: simd_double4x4) { x = x + y }
    public static func -= (x: inout simd_double4x4, y: simd_double4x4) { x = x - y }
    @inline(__always) public static func * (a: Double, x: simd_double4x4) -> simd_double4x4 { simd_double4x4(a * x.columns.0, a * x.columns.1, a * x.columns.2, a * x.columns.3) }
    @inline(__always) public static func * (x: simd_double4x4, a: Double) -> simd_double4x4 { a * x }
    public static func *= (x: inout simd_double4x4, a: Double) { x = a * x }
    @inline(__always) public static func * (x: simd_double4x4, y: SIMD4<Double>) -> SIMD4<Double> { (((x.columns.0 * y.x).addingProduct(x.columns.1, y.y)).addingProduct(x.columns.2, y.z)).addingProduct(x.columns.3, y.w) }
    @inline(__always) public static func * (x: SIMD4<Double>, y: simd_double4x4) -> SIMD4<Double> { y.transpose * x }
    @inline(__always) public static func * (x: simd_double4x4, y: simd_double2x4) -> simd_double2x4 { simd_double2x4(x * y.columns.0, x * y.columns.1) }
    @inline(__always) public static func * (x: simd_double4x4, y: simd_double3x4) -> simd_double3x4 { simd_double3x4(x * y.columns.0, x * y.columns.1, x * y.columns.2) }
    @inline(__always) public static func * (x: simd_double4x4, y: simd_double4x4) -> simd_double4x4 { simd_double4x4(x * y.columns.0, x * y.columns.1, x * y.columns.2, x * y.columns.3) }
    public static func *= (x: inout simd_double4x4, y: simd_double4x4) { x = x * y }
    public var inverse: simd_double4x4 { simd_inverse(self) }
    public var determinant: Double { simd_determinant(self) }
}
@inline(__always) public func simd_mul(_ x: simd_double2x2, _ y: simd_double2x2) -> simd_double2x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x2, _ y: simd_double2x2) -> simd_double2x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double2x2, _ y: simd_double3x2) -> simd_double3x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x2, _ y: simd_double3x2) -> simd_double3x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double2x2, _ y: simd_double4x2) -> simd_double4x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x2, _ y: simd_double4x2) -> simd_double4x2 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double2x2) -> simd_double2x2 { simd_double2x2(SIMD2<Double>(x.columns.0.x, x.columns.1.x), SIMD2<Double>(x.columns.0.y, x.columns.1.y)) }
@inline(__always) public func matrix_transpose(_ x: simd_double2x2) -> simd_double2x2 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double2x2, _ y: SIMD2<Double>) -> SIMD2<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD2<Double>, _ y: simd_double2x2) -> SIMD2<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double2x2) -> simd_double2x2 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double2x2, _ y: SIMD2<Double>) -> SIMD2<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double2x2) -> simd_double2x2 { a * x }
@inline(__always) public func simd_add(_ x: simd_double2x2, _ y: simd_double2x2) -> simd_double2x2 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double2x2, _ y: simd_double2x2) -> simd_double2x2 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double2x2, _ b: Double, _ y: simd_double2x2) -> simd_double2x2 { simd_double2x2((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1)) }
public func simd_equal(_ x: simd_double2x2, _ y: simd_double2x2) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double2x2, _ y: simd_double2x2, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double2x2, _ y: simd_double2x2, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) }
public func simd_matrix(_ c0: SIMD2<Double>, _ c1: SIMD2<Double>) -> simd_double2x2 { simd_double2x2(c0, c1) }
public func simd_matrix_from_rows(_ r0: SIMD2<Double>, _ r1: SIMD2<Double>) -> simd_double2x2 { simd_double2x2(SIMD2<Double>(r0.x, r1.x), SIMD2<Double>(r0.y, r1.y)) }
public func simd_diagonal_matrix(_ x: SIMD2<Double>) -> simd_double2x2 { simd_double2x2(diagonal: x) }
public let matrix_identity_double2x2 = simd_double2x2(1)
public func matrix_invert(_ x: simd_double2x2) -> simd_double2x2 { simd_inverse(x) }
public func matrix_determinant(_ x: simd_double2x2) -> Double { simd_determinant(x) }
@inline(__always) public func simd_mul(_ x: simd_double2x3, _ y: simd_double2x2) -> simd_double2x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x3, _ y: simd_double2x2) -> simd_double2x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double2x3, _ y: simd_double3x2) -> simd_double3x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x3, _ y: simd_double3x2) -> simd_double3x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double2x3, _ y: simd_double4x2) -> simd_double4x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x3, _ y: simd_double4x2) -> simd_double4x3 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double2x3) -> simd_double3x2 { simd_double3x2(SIMD2<Double>(x.columns.0.x, x.columns.1.x), SIMD2<Double>(x.columns.0.y, x.columns.1.y), SIMD2<Double>(x.columns.0.z, x.columns.1.z)) }
@inline(__always) public func matrix_transpose(_ x: simd_double2x3) -> simd_double3x2 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double2x3, _ y: SIMD2<Double>) -> SIMD3<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD3<Double>, _ y: simd_double2x3) -> SIMD2<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double2x3) -> simd_double2x3 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double2x3, _ y: SIMD2<Double>) -> SIMD3<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double2x3) -> simd_double2x3 { a * x }
@inline(__always) public func simd_add(_ x: simd_double2x3, _ y: simd_double2x3) -> simd_double2x3 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double2x3, _ y: simd_double2x3) -> simd_double2x3 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double2x3, _ b: Double, _ y: simd_double2x3) -> simd_double2x3 { simd_double2x3((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1)) }
public func simd_equal(_ x: simd_double2x3, _ y: simd_double2x3) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double2x3, _ y: simd_double2x3, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double2x3, _ y: simd_double2x3, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) }
public func simd_matrix(_ c0: SIMD3<Double>, _ c1: SIMD3<Double>) -> simd_double2x3 { simd_double2x3(c0, c1) }
public func simd_matrix_from_rows(_ r0: SIMD2<Double>, _ r1: SIMD2<Double>, _ r2: SIMD2<Double>) -> simd_double2x3 { simd_double2x3(SIMD3<Double>(r0.x, r1.x, r2.x), SIMD3<Double>(r0.y, r1.y, r2.y)) }
@inline(__always) public func simd_mul(_ x: simd_double2x4, _ y: simd_double2x2) -> simd_double2x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x4, _ y: simd_double2x2) -> simd_double2x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double2x4, _ y: simd_double3x2) -> simd_double3x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x4, _ y: simd_double3x2) -> simd_double3x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double2x4, _ y: simd_double4x2) -> simd_double4x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double2x4, _ y: simd_double4x2) -> simd_double4x4 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double2x4) -> simd_double4x2 { simd_double4x2(SIMD2<Double>(x.columns.0.x, x.columns.1.x), SIMD2<Double>(x.columns.0.y, x.columns.1.y), SIMD2<Double>(x.columns.0.z, x.columns.1.z), SIMD2<Double>(x.columns.0.w, x.columns.1.w)) }
@inline(__always) public func matrix_transpose(_ x: simd_double2x4) -> simd_double4x2 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double2x4, _ y: SIMD2<Double>) -> SIMD4<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD4<Double>, _ y: simd_double2x4) -> SIMD2<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double2x4) -> simd_double2x4 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double2x4, _ y: SIMD2<Double>) -> SIMD4<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double2x4) -> simd_double2x4 { a * x }
@inline(__always) public func simd_add(_ x: simd_double2x4, _ y: simd_double2x4) -> simd_double2x4 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double2x4, _ y: simd_double2x4) -> simd_double2x4 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double2x4, _ b: Double, _ y: simd_double2x4) -> simd_double2x4 { simd_double2x4((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1)) }
public func simd_equal(_ x: simd_double2x4, _ y: simd_double2x4) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double2x4, _ y: simd_double2x4, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double2x4, _ y: simd_double2x4, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) }
public func simd_matrix(_ c0: SIMD4<Double>, _ c1: SIMD4<Double>) -> simd_double2x4 { simd_double2x4(c0, c1) }
public func simd_matrix_from_rows(_ r0: SIMD2<Double>, _ r1: SIMD2<Double>, _ r2: SIMD2<Double>, _ r3: SIMD2<Double>) -> simd_double2x4 { simd_double2x4(SIMD4<Double>(r0.x, r1.x, r2.x, r3.x), SIMD4<Double>(r0.y, r1.y, r2.y, r3.y)) }
@inline(__always) public func simd_mul(_ x: simd_double3x2, _ y: simd_double2x3) -> simd_double2x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x2, _ y: simd_double2x3) -> simd_double2x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double3x2, _ y: simd_double3x3) -> simd_double3x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x2, _ y: simd_double3x3) -> simd_double3x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double3x2, _ y: simd_double4x3) -> simd_double4x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x2, _ y: simd_double4x3) -> simd_double4x2 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double3x2) -> simd_double2x3 { simd_double2x3(SIMD3<Double>(x.columns.0.x, x.columns.1.x, x.columns.2.x), SIMD3<Double>(x.columns.0.y, x.columns.1.y, x.columns.2.y)) }
@inline(__always) public func matrix_transpose(_ x: simd_double3x2) -> simd_double2x3 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double3x2, _ y: SIMD3<Double>) -> SIMD2<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD2<Double>, _ y: simd_double3x2) -> SIMD3<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double3x2) -> simd_double3x2 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double3x2, _ y: SIMD3<Double>) -> SIMD2<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double3x2) -> simd_double3x2 { a * x }
@inline(__always) public func simd_add(_ x: simd_double3x2, _ y: simd_double3x2) -> simd_double3x2 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double3x2, _ y: simd_double3x2) -> simd_double3x2 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double3x2, _ b: Double, _ y: simd_double3x2) -> simd_double3x2 { simd_double3x2((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2)) }
public func simd_equal(_ x: simd_double3x2, _ y: simd_double3x2) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double3x2, _ y: simd_double3x2, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double3x2, _ y: simd_double3x2, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) }
public func simd_matrix(_ c0: SIMD2<Double>, _ c1: SIMD2<Double>, _ c2: SIMD2<Double>) -> simd_double3x2 { simd_double3x2(c0, c1, c2) }
public func simd_matrix_from_rows(_ r0: SIMD3<Double>, _ r1: SIMD3<Double>) -> simd_double3x2 { simd_double3x2(SIMD2<Double>(r0.x, r1.x), SIMD2<Double>(r0.y, r1.y), SIMD2<Double>(r0.z, r1.z)) }
@inline(__always) public func simd_mul(_ x: simd_double3x3, _ y: simd_double2x3) -> simd_double2x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x3, _ y: simd_double2x3) -> simd_double2x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double3x3, _ y: simd_double3x3) -> simd_double3x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x3, _ y: simd_double3x3) -> simd_double3x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double3x3, _ y: simd_double4x3) -> simd_double4x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x3, _ y: simd_double4x3) -> simd_double4x3 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double3x3) -> simd_double3x3 { simd_double3x3(SIMD3<Double>(x.columns.0.x, x.columns.1.x, x.columns.2.x), SIMD3<Double>(x.columns.0.y, x.columns.1.y, x.columns.2.y), SIMD3<Double>(x.columns.0.z, x.columns.1.z, x.columns.2.z)) }
@inline(__always) public func matrix_transpose(_ x: simd_double3x3) -> simd_double3x3 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double3x3, _ y: SIMD3<Double>) -> SIMD3<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD3<Double>, _ y: simd_double3x3) -> SIMD3<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double3x3) -> simd_double3x3 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double3x3, _ y: SIMD3<Double>) -> SIMD3<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double3x3) -> simd_double3x3 { a * x }
@inline(__always) public func simd_add(_ x: simd_double3x3, _ y: simd_double3x3) -> simd_double3x3 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double3x3, _ y: simd_double3x3) -> simd_double3x3 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double3x3, _ b: Double, _ y: simd_double3x3) -> simd_double3x3 { simd_double3x3((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2)) }
public func simd_equal(_ x: simd_double3x3, _ y: simd_double3x3) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double3x3, _ y: simd_double3x3, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double3x3, _ y: simd_double3x3, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) }
public func simd_matrix(_ c0: SIMD3<Double>, _ c1: SIMD3<Double>, _ c2: SIMD3<Double>) -> simd_double3x3 { simd_double3x3(c0, c1, c2) }
public func simd_matrix_from_rows(_ r0: SIMD3<Double>, _ r1: SIMD3<Double>, _ r2: SIMD3<Double>) -> simd_double3x3 { simd_double3x3(SIMD3<Double>(r0.x, r1.x, r2.x), SIMD3<Double>(r0.y, r1.y, r2.y), SIMD3<Double>(r0.z, r1.z, r2.z)) }
public func simd_diagonal_matrix(_ x: SIMD3<Double>) -> simd_double3x3 { simd_double3x3(diagonal: x) }
public let matrix_identity_double3x3 = simd_double3x3(1)
public func matrix_invert(_ x: simd_double3x3) -> simd_double3x3 { simd_inverse(x) }
public func matrix_determinant(_ x: simd_double3x3) -> Double { simd_determinant(x) }
@inline(__always) public func simd_mul(_ x: simd_double3x4, _ y: simd_double2x3) -> simd_double2x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x4, _ y: simd_double2x3) -> simd_double2x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double3x4, _ y: simd_double3x3) -> simd_double3x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x4, _ y: simd_double3x3) -> simd_double3x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double3x4, _ y: simd_double4x3) -> simd_double4x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double3x4, _ y: simd_double4x3) -> simd_double4x4 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double3x4) -> simd_double4x3 { simd_double4x3(SIMD3<Double>(x.columns.0.x, x.columns.1.x, x.columns.2.x), SIMD3<Double>(x.columns.0.y, x.columns.1.y, x.columns.2.y), SIMD3<Double>(x.columns.0.z, x.columns.1.z, x.columns.2.z), SIMD3<Double>(x.columns.0.w, x.columns.1.w, x.columns.2.w)) }
@inline(__always) public func matrix_transpose(_ x: simd_double3x4) -> simd_double4x3 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double3x4, _ y: SIMD3<Double>) -> SIMD4<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD4<Double>, _ y: simd_double3x4) -> SIMD3<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double3x4) -> simd_double3x4 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double3x4, _ y: SIMD3<Double>) -> SIMD4<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double3x4) -> simd_double3x4 { a * x }
@inline(__always) public func simd_add(_ x: simd_double3x4, _ y: simd_double3x4) -> simd_double3x4 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double3x4, _ y: simd_double3x4) -> simd_double3x4 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double3x4, _ b: Double, _ y: simd_double3x4) -> simd_double3x4 { simd_double3x4((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2)) }
public func simd_equal(_ x: simd_double3x4, _ y: simd_double3x4) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double3x4, _ y: simd_double3x4, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double3x4, _ y: simd_double3x4, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) }
public func simd_matrix(_ c0: SIMD4<Double>, _ c1: SIMD4<Double>, _ c2: SIMD4<Double>) -> simd_double3x4 { simd_double3x4(c0, c1, c2) }
public func simd_matrix_from_rows(_ r0: SIMD3<Double>, _ r1: SIMD3<Double>, _ r2: SIMD3<Double>, _ r3: SIMD3<Double>) -> simd_double3x4 { simd_double3x4(SIMD4<Double>(r0.x, r1.x, r2.x, r3.x), SIMD4<Double>(r0.y, r1.y, r2.y, r3.y), SIMD4<Double>(r0.z, r1.z, r2.z, r3.z)) }
@inline(__always) public func simd_mul(_ x: simd_double4x2, _ y: simd_double2x4) -> simd_double2x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x2, _ y: simd_double2x4) -> simd_double2x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double4x2, _ y: simd_double3x4) -> simd_double3x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x2, _ y: simd_double3x4) -> simd_double3x2 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double4x2, _ y: simd_double4x4) -> simd_double4x2 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x2, _ y: simd_double4x4) -> simd_double4x2 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double4x2) -> simd_double2x4 { simd_double2x4(SIMD4<Double>(x.columns.0.x, x.columns.1.x, x.columns.2.x, x.columns.3.x), SIMD4<Double>(x.columns.0.y, x.columns.1.y, x.columns.2.y, x.columns.3.y)) }
@inline(__always) public func matrix_transpose(_ x: simd_double4x2) -> simd_double2x4 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double4x2, _ y: SIMD4<Double>) -> SIMD2<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD2<Double>, _ y: simd_double4x2) -> SIMD4<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double4x2) -> simd_double4x2 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double4x2, _ y: SIMD4<Double>) -> SIMD2<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double4x2) -> simd_double4x2 { a * x }
@inline(__always) public func simd_add(_ x: simd_double4x2, _ y: simd_double4x2) -> simd_double4x2 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double4x2, _ y: simd_double4x2) -> simd_double4x2 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double4x2, _ b: Double, _ y: simd_double4x2) -> simd_double4x2 { simd_double4x2((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2), (b * y.columns.3).addingProduct(a, x.columns.3)) }
public func simd_equal(_ x: simd_double4x2, _ y: simd_double4x2) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double4x2, _ y: simd_double4x2, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements(x.columns.3, y.columns.3, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double4x2, _ y: simd_double4x2, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements_relative(x.columns.3, y.columns.3, tolerance) }
public func simd_matrix(_ c0: SIMD2<Double>, _ c1: SIMD2<Double>, _ c2: SIMD2<Double>, _ c3: SIMD2<Double>) -> simd_double4x2 { simd_double4x2(c0, c1, c2, c3) }
public func simd_matrix_from_rows(_ r0: SIMD4<Double>, _ r1: SIMD4<Double>) -> simd_double4x2 { simd_double4x2(SIMD2<Double>(r0.x, r1.x), SIMD2<Double>(r0.y, r1.y), SIMD2<Double>(r0.z, r1.z), SIMD2<Double>(r0.w, r1.w)) }
@inline(__always) public func simd_mul(_ x: simd_double4x3, _ y: simd_double2x4) -> simd_double2x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x3, _ y: simd_double2x4) -> simd_double2x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double4x3, _ y: simd_double3x4) -> simd_double3x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x3, _ y: simd_double3x4) -> simd_double3x3 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double4x3, _ y: simd_double4x4) -> simd_double4x3 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x3, _ y: simd_double4x4) -> simd_double4x3 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double4x3) -> simd_double3x4 { simd_double3x4(SIMD4<Double>(x.columns.0.x, x.columns.1.x, x.columns.2.x, x.columns.3.x), SIMD4<Double>(x.columns.0.y, x.columns.1.y, x.columns.2.y, x.columns.3.y), SIMD4<Double>(x.columns.0.z, x.columns.1.z, x.columns.2.z, x.columns.3.z)) }
@inline(__always) public func matrix_transpose(_ x: simd_double4x3) -> simd_double3x4 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double4x3, _ y: SIMD4<Double>) -> SIMD3<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD3<Double>, _ y: simd_double4x3) -> SIMD4<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double4x3) -> simd_double4x3 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double4x3, _ y: SIMD4<Double>) -> SIMD3<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double4x3) -> simd_double4x3 { a * x }
@inline(__always) public func simd_add(_ x: simd_double4x3, _ y: simd_double4x3) -> simd_double4x3 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double4x3, _ y: simd_double4x3) -> simd_double4x3 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double4x3, _ b: Double, _ y: simd_double4x3) -> simd_double4x3 { simd_double4x3((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2), (b * y.columns.3).addingProduct(a, x.columns.3)) }
public func simd_equal(_ x: simd_double4x3, _ y: simd_double4x3) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double4x3, _ y: simd_double4x3, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements(x.columns.3, y.columns.3, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double4x3, _ y: simd_double4x3, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements_relative(x.columns.3, y.columns.3, tolerance) }
public func simd_matrix(_ c0: SIMD3<Double>, _ c1: SIMD3<Double>, _ c2: SIMD3<Double>, _ c3: SIMD3<Double>) -> simd_double4x3 { simd_double4x3(c0, c1, c2, c3) }
public func simd_matrix_from_rows(_ r0: SIMD4<Double>, _ r1: SIMD4<Double>, _ r2: SIMD4<Double>) -> simd_double4x3 { simd_double4x3(SIMD3<Double>(r0.x, r1.x, r2.x), SIMD3<Double>(r0.y, r1.y, r2.y), SIMD3<Double>(r0.z, r1.z, r2.z), SIMD3<Double>(r0.w, r1.w, r2.w)) }
@inline(__always) public func simd_mul(_ x: simd_double4x4, _ y: simd_double2x4) -> simd_double2x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x4, _ y: simd_double2x4) -> simd_double2x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double4x4, _ y: simd_double3x4) -> simd_double3x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x4, _ y: simd_double3x4) -> simd_double3x4 { x * y }
@inline(__always) public func simd_mul(_ x: simd_double4x4, _ y: simd_double4x4) -> simd_double4x4 { x * y }
@inline(__always) public func matrix_multiply(_ x: simd_double4x4, _ y: simd_double4x4) -> simd_double4x4 { x * y }
@inline(__always) public func simd_transpose(_ x: simd_double4x4) -> simd_double4x4 { simd_double4x4(SIMD4<Double>(x.columns.0.x, x.columns.1.x, x.columns.2.x, x.columns.3.x), SIMD4<Double>(x.columns.0.y, x.columns.1.y, x.columns.2.y, x.columns.3.y), SIMD4<Double>(x.columns.0.z, x.columns.1.z, x.columns.2.z, x.columns.3.z), SIMD4<Double>(x.columns.0.w, x.columns.1.w, x.columns.2.w, x.columns.3.w)) }
@inline(__always) public func matrix_transpose(_ x: simd_double4x4) -> simd_double4x4 { simd_transpose(x) }
@inline(__always) public func simd_mul(_ x: simd_double4x4, _ y: SIMD4<Double>) -> SIMD4<Double> { x * y }
@inline(__always) public func simd_mul(_ x: SIMD4<Double>, _ y: simd_double4x4) -> SIMD4<Double> { x * y }
@inline(__always) public func simd_mul(_ a: Double, _ x: simd_double4x4) -> simd_double4x4 { a * x }
@inline(__always) public func matrix_multiply(_ x: simd_double4x4, _ y: SIMD4<Double>) -> SIMD4<Double> { x * y }
@inline(__always) public func matrix_scale(_ a: Double, _ x: simd_double4x4) -> simd_double4x4 { a * x }
@inline(__always) public func simd_add(_ x: simd_double4x4, _ y: simd_double4x4) -> simd_double4x4 { x + y }
@inline(__always) public func simd_sub(_ x: simd_double4x4, _ y: simd_double4x4) -> simd_double4x4 { x - y }
@inline(__always) public func simd_linear_combination(_ a: Double, _ x: simd_double4x4, _ b: Double, _ y: simd_double4x4) -> simd_double4x4 { simd_double4x4((b * y.columns.0).addingProduct(a, x.columns.0), (b * y.columns.1).addingProduct(a, x.columns.1), (b * y.columns.2).addingProduct(a, x.columns.2), (b * y.columns.3).addingProduct(a, x.columns.3)) }
public func simd_equal(_ x: simd_double4x4, _ y: simd_double4x4) -> Bool { x == y }
public func simd_almost_equal_elements(_ x: simd_double4x4, _ y: simd_double4x4, _ tolerance: Double) -> Bool { simd_almost_equal_elements(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements(x.columns.3, y.columns.3, tolerance) }
public func simd_almost_equal_elements_relative(_ x: simd_double4x4, _ y: simd_double4x4, _ tolerance: Double) -> Bool { simd_almost_equal_elements_relative(x.columns.0, y.columns.0, tolerance) && simd_almost_equal_elements_relative(x.columns.1, y.columns.1, tolerance) && simd_almost_equal_elements_relative(x.columns.2, y.columns.2, tolerance) && simd_almost_equal_elements_relative(x.columns.3, y.columns.3, tolerance) }
public func simd_matrix(_ c0: SIMD4<Double>, _ c1: SIMD4<Double>, _ c2: SIMD4<Double>, _ c3: SIMD4<Double>) -> simd_double4x4 { simd_double4x4(c0, c1, c2, c3) }
public func simd_matrix_from_rows(_ r0: SIMD4<Double>, _ r1: SIMD4<Double>, _ r2: SIMD4<Double>, _ r3: SIMD4<Double>) -> simd_double4x4 { simd_double4x4(SIMD4<Double>(r0.x, r1.x, r2.x, r3.x), SIMD4<Double>(r0.y, r1.y, r2.y, r3.y), SIMD4<Double>(r0.z, r1.z, r2.z, r3.z), SIMD4<Double>(r0.w, r1.w, r2.w, r3.w)) }
public func simd_diagonal_matrix(_ x: SIMD4<Double>) -> simd_double4x4 { simd_double4x4(diagonal: x) }
public let matrix_identity_double4x4 = simd_double4x4(1)
public func matrix_invert(_ x: simd_double4x4) -> simd_double4x4 { simd_inverse(x) }
public func matrix_determinant(_ x: simd_double4x4) -> Double { simd_determinant(x) }
@inline(__always) private func less(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double { (-(c * d)).addingProduct(a, b) }
public func simd_determinant(_ m: simd_double2x2) -> Double { less(m.columns.0.x, m.columns.1.y, m.columns.0.y, m.columns.1.x) }
public func simd_determinant(_ m: simd_double3x3) -> Double { simd_dot(m.columns.0, simd_cross(m.columns.1, m.columns.2)) }
public func simd_determinant(_ m: simd_double4x4) -> Double {
    let (a, b, c, d) = m.columns
    let s0 = less(a.x, b.y, b.x, a.y), s1 = less(a.x, b.z, b.x, a.z), s2 = less(a.x, b.w, b.x, a.w), s3 = less(a.y, b.z, b.y, a.z), s4 = less(a.y, b.w, b.y, a.w), s5 = less(a.z, b.w, b.z, a.w)
    let c5 = less(c.z, d.w, d.z, c.w), c4 = less(c.y, d.w, d.y, c.w), c3 = less(c.y, d.z, d.y, c.z), c2 = less(c.x, d.w, d.x, c.w), c1 = less(c.x, d.z, d.x, c.z), c0 = less(c.x, d.y, d.x, c.y)
    return s0 * c5 - s1 * c4 + s2 * c3 + s3 * c2 - s4 * c1 + s5 * c0
}
// One that has no inverse gives what dividing by nothing does.
public func simd_inverse(_ m: simd_double2x2) -> simd_double2x2 {
    let r = 1 / simd_determinant(m), (a, b) = m.columns
    return simd_double2x2(SIMD2(b.y * r, -a.y * r), SIMD2(-b.x * r, a.x * r))
}
public func simd_inverse(_ m: simd_double3x3) -> simd_double3x3 {
    let (a, b, c) = m.columns, x = simd_cross(b, c), y = simd_cross(c, a), z = simd_cross(a, b), r = 1 / simd_dot(a, x)
    return simd_transpose(simd_double3x3(x * r, y * r, z * r))
}
public func simd_inverse(_ m: simd_double4x4) -> simd_double4x4 {
    let (a, b, c, d) = m.columns
    let s0 = less(a.x, b.y, b.x, a.y), s1 = less(a.x, b.z, b.x, a.z), s2 = less(a.x, b.w, b.x, a.w), s3 = less(a.y, b.z, b.y, a.z), s4 = less(a.y, b.w, b.y, a.w), s5 = less(a.z, b.w, b.z, a.w)
    let c5 = less(c.z, d.w, d.z, c.w), c4 = less(c.y, d.w, d.y, c.w), c3 = less(c.y, d.z, d.y, c.z), c2 = less(c.x, d.w, d.x, c.w), c1 = less(c.x, d.z, d.x, c.z), c0 = less(c.x, d.y, d.x, c.y)
    let r = 1 / (s0 * c5 - s1 * c4 + s2 * c3 + s3 * c2 - s4 * c1 + s5 * c0)
    return simd_double4x4(
        SIMD4(b.y * c5 - b.z * c4 + b.w * c3, -a.y * c5 + a.z * c4 - a.w * c3, d.y * s5 - d.z * s4 + d.w * s3, -c.y * s5 + c.z * s4 - c.w * s3) * r,
        SIMD4(-b.x * c5 + b.z * c2 - b.w * c1, a.x * c5 - a.z * c2 + a.w * c1, -d.x * s5 + d.z * s2 - d.w * s1, c.x * s5 - c.z * s2 + c.w * s1) * r,
        SIMD4(b.x * c4 - b.y * c2 + b.w * c0, -a.x * c4 + a.y * c2 - a.w * c0, d.x * s4 - d.y * s2 + d.w * s0, -c.x * s4 + c.y * s2 - c.w * s0) * r,
        SIMD4(-b.x * c3 + b.y * c1 - b.z * c0, a.x * c3 - a.y * c1 + a.z * c0, -d.x * s3 + d.y * s1 - d.z * s0, c.x * s3 - c.y * s1 + c.z * s0) * r)
}
