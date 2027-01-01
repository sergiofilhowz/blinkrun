// simd against the plain ways to count the same: turning by a quaternion and by its matrix, a matrix times its inverse, what is nearly as good as a root.
import simd
import Foundation
func near(_ a: Double, _ b: Double, _ ulps: Double = 3e-7) -> Bool { abs(a - b) <= ulps * max(1, abs(b)) }
var bad = 0; func check(_ n: String, _ a: Double, _ b: Double, _ e: Double = 4e-7) { if !near(a, b, e) { bad += 1; if bad < 20 { print(n, a, b) } } }
for _ in 0..<2000 {
    let x = Float.random(in: 1e-5...1e5)
    check("rsqrt", Double(simd_rsqrt(x)) * Double(x).squareRoot(), 1); check("recip", Double(simd_recip(x)) * Double(x), 1)
    check("rsqrt d", simd_rsqrt(Double(x)) * Double(x).squareRoot(), 1, 1e-14); check("fast", Double(simd_fast_rsqrt(x)) * Double(x).squareRoot(), 1, 1e-4); check("fast r", Double(simd_fast_recip(x)) * Double(x), 1, 1e-4)
    func v() -> SIMD3<Float> { SIMD3.random(in: -2...2) }
    let a = v(), b = v(), c = v()
    check("triple", Double(dot(cross(a, b), c)), Double(simd_float3x3(a, b, c).determinant), 2e-5)
    let m = simd_float3x3(a, b, c)
    if abs(m.determinant) > 0.5 { let i = m * m.inverse; for r in 0..<3 { for k in 0..<3 { check("inverse", Double(i[r][k]), r == k ? 1 : 0, 2e-4) } } }
    let M = simd_double4x4((0..<4).map { _ in SIMD4<Double>.random(in: -2...2) })
    if abs(M.determinant) > 0.5 { let i = M * M.inverse; for r in 0..<4 { for k in 0..<4 { check("inverse4", i[r][k], r == k ? 1 : 0, 1e-12) } } }
    let axis = normalize(a), angle = Float.random(in: -3...3), q = simd_quatf(angle: angle, axis: axis)
    let turned = q.act(b), by = simd_float3x3(q) * b
    for k in 0..<3 { check("turn", Double(turned[k]), Double(by[k]), 5e-6) }
    check("length", Double(length(turned)), Double(length(b)), 3e-6)
    let back = simd_quatf(simd_float3x3(q)); for k in 0..<3 { check("back", Double(back.act(c)[k]), Double(q.act(c)[k]), 2e-5) }
    check("angle", Double(q.angle), Double(abs(angle)), 2e-3)
    let half = simd_slerp(simd_quatf(angle: 0, axis: axis), q, 0.5); for k in 0..<3 { check("half", Double((half * half).act(c)[k]), Double(q.act(c)[k]), 2e-5) }
    let to = simd_quatf(from: axis, to: normalize(b)); for k in 0..<3 { check("from to", Double(to.act(axis)[k]), Double(normalize(b)[k]), 2e-5) }
    check("reflect", Double(length(reflect(a, n: normalize(b)))), Double(length(a)), 3e-6)
}
print(bad, "wrong")
print(mix(SIMD2<Float>(0, 10), SIMD2(10, 20), t: 0.25), smoothstep(SIMD2<Float>(0.2, 2), edge0: SIMD2(0, 0), edge1: SIMD2(1, 1)), clamp(SIMD3<Float>(-1, 0.5, 9), min: 0, max: 1), step(Float(2), edge: 1), sign(SIMD2<Double>(-3, 0)), simd_fract(Float(-1.25)))
print(simd_make_float4(1, 2, 3, 4), simd_make_float3(SIMD4<Float>(1, 2, 3, 4)), simd_float(SIMD2<Int32>(1, 2)), simd_int(SIMD2<Float>(-1.5, 2.7)), simd_reduce_add(SIMD4<Int32>(1, 2, 3, 4)), simd_any(SIMD2<Int32>(0, -1)), simd_all(SIMD2<Int32>(0, -1)))
print(simd_float4x4(diagonal: [1, 2, 3, 4]) * 2, simd_float2x3(rows: [[1, 2], [3, 4], [5, 6]]), simd_almost_equal_elements(matrix_identity_float2x2, matrix_identity_float2x2 * 1.0001, 0.001))
