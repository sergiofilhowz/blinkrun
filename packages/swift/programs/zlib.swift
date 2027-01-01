// `import zlib`: what packs and unpacks at once, by pieces and in files. zlib 1.2.12 itself, built by another compiler, says the same.
import Foundation
import zlib

func check(_ bytes: some Collection<UInt8>) -> String { return String(crc32(0, [UInt8](bytes), uInt(bytes.count)), radix: 16) }
let text = [UInt8]((0..<2000).flatMap { "line \($0 * 7919 % 1000) of a text\n".utf8 })
print(String(cString: zlibVersion()), ZLIB_VERNUM, crc32(0, [1, 2, 3], 3), adler32(1, [1, 2, 3], 3), compressBound(1000), MemoryLayout<z_stream>.size)

for level in Int32(0)...9 {
    var n = compressBound(uLong(text.count)), out = [UInt8](repeating: 0, count: Int(n)), m = uLong(text.count), back = [UInt8](repeating: 0, count: text.count)
    let packed = compress2(&out, &n, text, uLong(text.count), level), unpacked = uncompress(&back, &m, out, n)
    print(level, packed, n, check(out.prefix(Int(n))), unpacked, m, back == text)
}

/// As the packages for gzip that apps use do it
func gzip(_ data: Data, strategy: Int32) -> Data {
    var stream = z_stream(), out = Data()
    guard deflateInit2_(&stream, 6, Z_DEFLATED, MAX_WBITS + 16, MAX_MEM_LEVEL, strategy, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK else { return out }
    defer { deflateEnd(&stream) }
    repeat {
        if Int(stream.total_out) >= out.count { out.count += 700 }
        let count = out.count
        data.withUnsafeBytes { from in
            stream.next_in = UnsafeMutablePointer(mutating: from.bindMemory(to: Bytef.self).baseAddress!).advanced(by: Int(stream.total_in))
            stream.avail_in = uInt(data.count) - uInt(stream.total_in)
            out.withUnsafeMutableBytes { to in
                stream.next_out = to.bindMemory(to: Bytef.self).baseAddress!.advanced(by: Int(stream.total_out))
                stream.avail_out = uInt(count) - uInt(stream.total_out)
                _ = deflate(&stream, Z_FINISH)
            }
        }
    } while stream.avail_out == 0
    out.count = Int(stream.total_out)
    return out
}
func gunzip(_ data: Data, piece: Int) -> (Int32, Data, String?) {
    var stream = z_stream(), out = Data(), status = inflateInit2_(&stream, MAX_WBITS + 32, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)), at = 0
    defer { inflateEnd(&stream) }
    while status == Z_OK, at < data.count {
        var some = [UInt8](data[at..<min(at + piece, data.count)]), room = [UInt8](repeating: 0, count: 999)
        at += some.count
        some.withUnsafeMutableBufferPointer { from in
            stream.next_in = from.baseAddress
            stream.avail_in = uInt(from.count)
            repeat {
                room.withUnsafeMutableBufferPointer { to in
                    stream.next_out = to.baseAddress
                    stream.avail_out = uInt(to.count)
                    status = inflate(&stream, Z_SYNC_FLUSH)
                }
                out.append(contentsOf: room.prefix(room.count - Int(stream.avail_out)))
            } while status == Z_OK && stream.avail_out == 0
        }
    }
    return (status, out, stream.msg.map { String(cString: $0) })
}
for strategy in [Z_DEFAULT_STRATEGY, Z_FILTERED, Z_HUFFMAN_ONLY, Z_RLE, Z_FIXED] {
    let packed = gzip(Data(text), strategy: strategy), back = gunzip(packed, piece: 37)
    print(strategy, packed.count, check(packed), packed[9], back.0, back.1 == Data(text), back.2 ?? "-")
}
var wrong = gzip(Data(text), strategy: 0)
wrong[wrong.count / 2] ^= 0x55
let heard = gunzip(wrong, piece: 100)
print(heard.0, heard.1.count, heard.2 ?? "-", gunzip(Data("no gzip".utf8), piece: 9).2 ?? "-")

let path = NSTemporaryDirectory() + "lines.gz", file = gzopen(path, "wb9")
for i in 0..<5000 { gzputs(file, "line \(i * 31 % 977) of a file\n") }
print(gzclose(file), try! check(Data(contentsOf: URL(fileURLWithPath: path))))
let again = gzopen(path, "rb")
var line = [CChar](repeating: 0, count: 100), lines = 0
while gzgets(again, &line, 100) != nil { lines += 1 }
print(lines, String(cString: line), gzeof(again), gzseek(again, 10, SEEK_SET), gztell(again), gzclose(again), terminator: " ")
print(crc32_combine(crc32(0, text, 100), crc32(0, Array(text[100..<1000]), 900), 900) == crc32(0, text, 1000), String(cString: zError(Z_BUF_ERROR)))
