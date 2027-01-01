// What is asked of zlib most: sums of bytes, and undoing what it has packed. What packs isn't here yet.
import Darwin
import Native

public typealias Byte = UInt8
public typealias Bytef = UInt8
public typealias uInt = UInt32
public typealias uLong = UInt
public typealias uLongf = UInt
public typealias voidpf = UnsafeMutableRawPointer
public typealias z_size_t = Int
public typealias z_crc_t = UInt32
public let Z_OK: Int32 = 0, Z_STREAM_END: Int32 = 1, Z_NEED_DICT: Int32 = 2, Z_ERRNO: Int32 = -1, Z_STREAM_ERROR: Int32 = -2, Z_DATA_ERROR: Int32 = -3
public let Z_MEM_ERROR: Int32 = -4, Z_BUF_ERROR: Int32 = -5, Z_VERSION_ERROR: Int32 = -6
public let Z_NO_COMPRESSION: Int32 = 0, Z_BEST_SPEED: Int32 = 1, Z_BEST_COMPRESSION: Int32 = 9, Z_DEFAULT_COMPRESSION: Int32 = -1
public let ZLIB_VERSION = "1.2.12"

// Eight tables: eight bytes are taken at once.
private let tables: UnsafeMutablePointer<UInt32> = {
    let all = UnsafeMutablePointer<UInt32>.allocate(capacity: 2048)
    for i in 0..<256 {
        var x = UInt32(i)
        for _ in 0..<8 { x = x & 1 != 0 ? 0xEDB8_8320 ^ (x >> 1) : x >> 1 }
        all[i] = x
    }
    for i in 256..<2048 { all[i] = (all[i - 256] >> 8) ^ all[Int(all[i - 256] & 255)] }
    return all
}()

public func crc32_z(_ crc: uLong, _ buf: UnsafePointer<Bytef>!, _ len: z_size_t) -> uLong {
    guard let buf else { return 0 }
    let t = tables
    var x = ~UInt32(truncatingIfNeeded: crc), at = 0
    while len - at >= 8 {
        let low = UnsafeRawPointer(buf + at).loadUnaligned(as: UInt32.self) ^ x, high = UnsafeRawPointer(buf + at + 4).loadUnaligned(as: UInt32.self)
        let one = t[1792 + Int(low & 255)] ^ t[1536 + Int(low >> 8 & 255)] ^ t[1280 + Int(low >> 16 & 255)] ^ t[1024 + Int(low >> 24)]
        x = one ^ t[768 + Int(high & 255)] ^ t[512 + Int(high >> 8 & 255)] ^ t[256 + Int(high >> 16 & 255)] ^ t[Int(high >> 24)]
        at += 8
    }
    while at < len { x = (x >> 8) ^ t[Int((x ^ UInt32(buf[at])) & 255)]; at += 1 }
    return uLong(~x)
}
public func crc32(_ crc: uLong, _ buf: UnsafePointer<Bytef>!, _ len: uInt) -> uLong { return crc32_z(crc, buf, Int(len)) }

public func adler32_z(_ adler: uLong, _ buf: UnsafePointer<Bytef>!, _ len: z_size_t) -> uLong {
    guard let buf else { return 1 }
    var a = adler & 0xFFFF, b = adler >> 16 & 0xFFFF, at = 0
    while at < len {
        let end = min(at + 5552, len)
        while at < end { a &+= UInt(buf[at]); b &+= a; at += 1 }
        a %= 65521
        b %= 65521
    }
    return b << 16 | a
}
public func adler32(_ adler: uLong, _ buf: UnsafePointer<Bytef>!, _ len: uInt) -> uLong { return adler32_z(adler, buf, Int(len)) }

public func compressBound(_ sourceLen: uLong) -> uLong { return sourceLen + (sourceLen >> 12) + (sourceLen >> 14) + (sourceLen >> 25) + 13 }
@discardableResult public func uncompress(_ dest: UnsafeMutablePointer<Bytef>!, _ destLen: UnsafeMutablePointer<uLongf>!, _ source: UnsafePointer<Bytef>!, _ sourceLen: uLong) -> Int32 {
    let one = _Unpacker("deflate")
    guard let made = one.push(UnsafeRawBufferPointer(start: source, count: Int(sourceLen))) else { return Z_DATA_ERROR }
    if made.count > Int(destLen.pointee) { return Z_BUF_ERROR }
    if !one.isOver { return Z_BUF_ERROR }
    // Its sum comes after it, and may have something after it in turn.
    let sum = made.withUnsafeBufferPointer { adler32(1, $0.baseAddress, uInt($0.count)) }
    var last: uLong = 0, fits = false
    for i in 0..<Int(sourceLen) where !fits {
        last = (last << 8 | uLong(source[i])) & 0xFFFF_FFFF
        fits = i >= 5 && last == sum
    }
    if !fits { return Z_DATA_ERROR }
    made.withUnsafeBufferPointer { if let from = $0.baseAddress { memcpy(dest, from, $0.count) } }
    destLen.pointee = uLong(made.count)
    return Z_OK
}
