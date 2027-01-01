import Compression
import XCTest

/// What an iPhone wrote is read here, what is written is read again, and what is wrong is said to be.
final class PackedTests: XCTestCase {
    /// 400 bytes of rows, and 5000 zeros, each by what NSData calls it
    private let rows: [(NSData.CompressionAlgorithm, compression_algorithm, String, String)] = [
        (.lzfse, COMPRESSION_LZFSE, "YnZ4bpABAADGAAAA73siaWQiOiA4ODIsICJhdAAL6TY2Ny43NX0sCiAbzjEzMfTlODI2LjL68c4zODT05DExMy44GvHONDIz9OU1ODQuNjg28543N/LlMjQ2Ljg4bfKeNDfz5TYyOS4wOBrONzI49MiiNzEw+ZhtNTDzzjQwOPrOMjE59J4xMfluOPLIvzk2OPiYNjE29OUyNDMuMThT8sgdNDU49gClaFQz9MgdNjE19ckvMDMy+c42MDj2mDk3MPjnNTIxLCAiYQYAAAAAAAAAYnZ4JA==", "YnZ4MogTAAAEAAAAAAQAcAAAAAAADgBAhQAAACPQAAyPwCGHAAAAAIcAAAAAHD4Cj8qjAAAAAAAAAAAAAAAAAAAAAI8+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA4A3/h/8DYnZ4JA=="),
        (.lz4, COMPRESSION_LZ4, "YnY0MZABAAAKAQAA8wx7ImlkIjogODgyLCAiYXQiOiA2NjcuNzV9LAobADQxMzEbAFc4MjYuMhsANDM4NBsARzExMy4aADQ0MjMaAFk1ODQuNjYAJDc3HABYMjQ2LjhtACU0N20AVjYyOS4wbAA0NzI4GgA5NzEwogAlNTBtADo0MDhtADQyMTkcACsxMW0AFjhtADg5Nji/APBrMTY5LCAiYXQiOiAxMjQzLjEyNX0sCnsiaWQiOiA0NTgsICJhdCI6IDEyMjkuMzc1fSwKeyJpZCI6IDYxNSwgImF0IjogMTAzMi4yNX0sCnsiaWQiOiA2MDgsICJhdCI6IDExNzAuMzc1fSwKeyJpZCI6IDUyMSwgImFidjQk", "YnY0MYgTAACVAAAAHwABAP////////////////////////8M8GwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABidjQk"),
        (.lzma, COMPRESSION_LZMA, "/Td6WFoAAAD/EtlBAgAhARYAAAB0L+Wj4AGPAI1dAD2IiSaBk1N/grBP2aivt1QZVDpVCVuoK/aEB6Y9OtPkBQIBywOrcZS7w+TqEd0kBs/LJl2M3TkO2d7oFy2sD39Oe2sopswRs8eOqYIJle+qUyfhKAkn4/95tfAsIA0lv4YWOeLuQYGrhy//VV9PX7lHfFl9X3iNUPHlJNC405VSooa3KTlgqGB5ldL+SAAAAAAAAaEBkAMAANtgc5OoAAr8AgAAAAAAWVo=", "/Td6WFoAAAD/EtlBAgAhARYAAAB0L+Wj4BOHAB5dAABv/f//o7f/Rz5IFXI5YVG4kijmo4YH+e7NzgXvAAAAAAABMognAAAArx6UNqgACvwCAAAAAABZWg=="),
        (.zlib, COMPRESSION_ZLIB, "XZA7CgMxDAX7nGJxvQj9LMl7m0Ca9OmW3D1Lgi07nWF4msFneT7KsUXwvpX763qaOXh977fzh0ioo2ADnpCEdkQkMBFl6aSGgi0r985YDWKWqQ+ZcQNM4hydOOFSWHHIFGOVMbVM/JNFyprFnE+WK1YBmk9qjYRXpMw3jeqAKLx8l2EOyXEdVv7GfAA=", "7cExAQAAAMKg9U9tCj+gAAAAAIC3AQ=="),
    ]
    private func packed(_ b: Data, _ a: NSData.CompressionAlgorithm) throws -> Data { try (b as NSData).compressed(using: a) as Data }
    private func unpacked(_ b: Data, _ a: NSData.CompressionAlgorithm) throws -> Data { try (b as NSData).decompressed(using: a) as Data }

    func testWhatAnIPhoneWrote() throws {
        let text = try unpacked(XCTUnwrap(Data(base64Encoded: rows[0].2)), rows[0].0)
        XCTAssertEqual(text.count, 400); XCTAssertTrue(text.starts(with: Array("{\"id\": ".utf8)))
        for (a, raw, one, zeros) in rows {
            let one = try XCTUnwrap(Data(base64Encoded: one)), zeros = try XCTUnwrap(Data(base64Encoded: zeros))
            XCTAssertEqual(try unpacked(one, a), text); XCTAssertEqual(try unpacked(zeros, a), Data(count: 5000))
            var room = [UInt8](repeating: 1, count: 6000)
            XCTAssertEqual(compression_decode_buffer(&room, 6000, [UInt8](one), one.count, nil, raw), 400); XCTAssertEqual(Data(room.prefix(400)), text)
            // Cut off, it is nothing; where the room is too small there is what fits, but of LZMA.
            XCTAssertEqual(compression_decode_buffer(&room, 6000, [UInt8](one.dropLast(2)), one.count - 2, nil, raw), 0)
            XCTAssertEqual(compression_decode_buffer(&room, 100, [UInt8](one), one.count, nil, raw), a == .lzma ? 0 : 100)
        }
    }
    func testThereAndBack() throws {
        var seed: UInt32 = 7
        let noise = (0..<9000).map { _ in seed = seed &* 1_664_525 &+ 1_013_904_223; return UInt8(seed >> 24) }
        let all = [Data(), Data([1]), Data(count: 5000), Data(noise), Data((0..<70000).map { UInt8(truncatingIfNeeded: $0 * $0 >> 7) })]
        for (a, _, _, _) in rows { for b in all { XCTAssertEqual(try unpacked(packed(b, a), a), b, "\(a.rawValue) \(b.count)") } }
        XCTAssertEqual(try [.lzfse, .lz4, .lzma, .zlib].map { try packed(Data(), $0).count }, [12, 12, 32, 2])
    }
    func testWhatIsWrong() throws {
        for (a, _, one, _) in rows {
            let one = try XCTUnwrap(Data(base64Encoded: one))
            for bad in [Data(), Data(count: 100), Data("nothing that was packed by anybody".utf8), one.prefix(one.count / 2), one.dropLast()] {
                XCTAssertThrowsError(try unpacked(bad, a)) { XCTAssertEqual(($0 as NSError).code, 5377); XCTAssertEqual(($0 as NSError).domain, NSCocoaErrorDomain) }
            }
            // Two of them may have something after them.
            if a == .lzfse || a == .zlib { XCTAssertEqual(try unpacked(one + [1, 2, 3], a).count, 400) } else { XCTAssertThrowsError(try unpacked(one + [1, 2, 3], a)) }
        }
    }
    func testFilters() throws {
        let b = Data((0..<30000).map { UInt8($0 % 251) })
        for a in [Algorithm.lzfse, .zlib, .lz4, .lzma] {
            var packed = Data(), ends = 0
            let out = try OutputFilter(.compress, using: a) { if let d = $0 { packed += d } else { ends += 1 } }
            for i in 0..<3 { try out.write(b[i * 10000..<(i + 1) * 10000]) }
            try out.finalize(); try out.finalize()
            XCTAssertEqual(ends, 1); XCTAssertLessThan(packed.count, 3000)
            XCTAssertThrowsError(try out.write(Data([1]))) { XCTAssertEqual($0 as? FilterError, .invalidData); XCTAssertEqual(($0 as NSError).code, 1) }
            var at = 0, whole = Data()
            let from = try InputFilter(.decompress, using: a) { (n: Int) -> Data? in let m = min(n, 100, packed.count - at); at += m; return m == 0 ? nil : packed[at - m..<at] }
            while let d = try from.readData(ofLength: 7000) { whole += d }
            XCTAssertEqual(whole, b)
        }
    }
}
