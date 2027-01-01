import XCTest
import simd

/// Vectors and matrices to their last bit: each number is what an iPhone's processor makes of these.
final class VectorTests: XCTestCase {
    private func bits(_ x: Float) -> String { String(x.bitPattern, radix: 16) }
    private func bits<V: SIMD>(_ v: V) -> String where V.Scalar == Float { (0..<v.scalarCount).map { String(v[$0].bitPattern, radix: 16) }.joined(separator: ",") }
    private func bits(_ x: Double) -> String { String(x.bitPattern, radix: 16) }
    private func bits<V: SIMD>(_ v: V) -> String where V.Scalar == Double { (0..<v.scalarCount).map { String(v[$0].bitPattern, radix: 16) }.joined(separator: ",") }

    func testVectors() {
        do {
            typealias V = SIMD4<Float>
            let x: V = SIMD4<Float>(-1.009765625, -0.9375, 0.04296875, 0.1708984375), y: V = SIMD4<Float>(2.0849609375, 3.9609375, 2.33203125, -0.3642578125), p: V = SIMD4<Float>(3.12890625, 6.2470703125, 2.8173828125, 8.1611328125)
            XCTAssertEqual(bits(length(x)), "3fb1cddf")
            XCTAssertEqual(bits(length_squared(x)), "3ff6fca8")
            XCTAssertEqual(bits(normalize(x)), "bf3a17a5,bf2cc63b,3cfd6702,3dfbf66c")
            XCTAssertEqual(bits(project(x, y)), "bef0fc44,bf64e86e,bf06c570,3da86859")
            XCTAssertEqual(bits(simd_fast_project(x, y)), "bef0fc44,bf64e86d,bf06c56f,3da86858")
            XCTAssertEqual(bits(reflect(x, n: normalize(y))), "bd8c1df9,3f59d0d6,3f8c456e,3bd2f51f")
            XCTAssertEqual(bits(refract(normalize(x), n: normalize(y), eta: 0.7)), "bf264be4,bf3d64dd,be0b08a1,3de2bbe3")
            XCTAssertEqual(bits(simd_fast_recip(x)), "bf7d8630,bf888888,41ba2e80,40bb3ed2")
            XCTAssertEqual(bits(rsqrt(p)), "3f10b99d,3eccd918,3f18843e,3eb33931")
            XCTAssertEqual(bits(smoothstep(x, edge0: V(repeating: -1), edge1: V(repeating: 1))), "0,3b3c0000,3f083eb3,3f207e39")
        }
        do {
            typealias V = SIMD4<Float>
            let x: V = SIMD4<Float>(-1.54296875, 0.6298828125, 2.595703125, 3.2138671875), y: V = SIMD4<Float>(3.798828125, -2.1416015625, -3.419921875, 2.4853515625), p: V = SIMD4<Float>(3.3662109375, 7.8955078125, 3.759765625, 1.1435546875)
            XCTAssertEqual(bits(length(x)), "408e8cb1")
            XCTAssertEqual(bits(length_squared(x)), "419ec0c3")
            XCTAssertEqual(bits(normalize(x)), "beb15781,3e10caaf,3f152b4e,3f38b193")
            XCTAssertEqual(bits(project(x, y)), "bf55879d,3ef0c193,3f403b4e,bf0bb336")
            XCTAssertEqual(bits(simd_fast_project(x, y)), "bf55879c,3ef0c192,3f403b4c,bf0bb335")
            XCTAssertEqual(bits(reflect(x, n: normalize(y))), "3e003ce4,be9f0323,3f8c04b3,4089c4cd")
            XCTAssertEqual(bits(refract(normalize(x), n: normalize(y), eta: 0.7)), "bf13aebb,3e9334ca,3f357df6,3e928c4c")
            XCTAssertEqual(bits(simd_fast_recip(x)), "bf25e9b3,3fcb3652,3ec53fae,3e9f4f35")
            XCTAssertEqual(bits(rsqrt(p)), "3f0b87d2,3eb63697,3f0406aa,3f6f649e")
            XCTAssertEqual(bits(smoothstep(x, edge0: V(repeating: -1), edge1: V(repeating: 1))), "0,3f68f184,3f800000,3f800000")
        }
        do {
            typealias V = SIMD3<Double>
            let x: V = SIMD3<Double>(-0.14453125, -2.7998046875, -1.125), y: V = SIMD3<Double>(3.564453125, -0.181640625, -3.8798828125), p: V = SIMD3<Double>(2.7802734375, 1.0576171875, 5.0068359375)
            XCTAssertEqual(bits(length(x)), "40082aa97fb4a49f")
            XCTAssertEqual(bits(length_squared(x)), "4022403720000000")
            XCTAssertEqual(bits(normalize(x)), "bfa87f1f3292bf36,bfeda89ccc793ce9,bfd7d5a1d0576df0")
            XCTAssertEqual(bits(project(x, y)), "3fe1e314b467584f,bf9d2b09c6a7ae72,bfe3784c54fd9b1c")
            XCTAssertEqual(bits(simd_fast_project(x, y)), "3fe1e314b4675850,bf9d2b09c6a7ae73,bfe3784c54fd9b1d")
            XCTAssertEqual(bits(reflect(x, n: normalize(y))), "bff43314b467584f,c005f153d8e56146,3fb784c54fd9b1be")
            XCTAssertEqual(bits(refract(normalize(x), n: normalize(y), eta: 0.7)), "bfe536ddb8dbc78a,bfe3bc0f15d905c9,3fdb2a7f4b63018d")
            XCTAssertEqual(bits(simd_fast_recip(x)), "c01bacf914c1bad0,bfd6dbd6361c6514,bfec71c71c71c71c")
            XCTAssertEqual(bits(rsqrt(p)), "3fe330fe5524f329,3fef1dbb67af7e81,3fdc9a24d5bf52b2")
            XCTAssertEqual(bits(smoothstep(x, edge0: V(repeating: -1), edge1: V(repeating: 1))), "3fd91c5dd0000000,0,0")
        }
        XCTAssertEqual(bits(simd_fast_recip(Float(3e38))), "244bf6")
    }
    func testMatrices() {
        let m = simd_float3x3(SIMD3(-3.6728515625, -2.21875, -1.1005859375), SIMD3(3.4580078125, 2.0166015625, -1.4970703125), SIMD3(0.0419921875, 3.1298828125, 1.0380859375))
        XCTAssertEqual((0..<3).map { bits(m.inverse[$0]) }.joined(separator: ";"), "be729be4,3d2366ad,be464dbf;3e02b7e3,3e06cbd2,3ea67df6;bec0277e,becc08f2,bc182f90")
        let k = simd_float4x4(SIMD4(0.80859375, 3.6640625, -0.2587890625, 1.705078125), SIMD4(2.794921875, -1.9287109375, -3.9150390625, -3.6611328125), SIMD4(2.2021484375, 1.5546875, -1.44921875, 1.3759765625), SIMD4(3.6201171875, -2.111328125, -0.1494140625, -2.595703125))
        XCTAssertEqual(bits(k.determinant), "42d431b5")
    }
}
