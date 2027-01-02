// The bytes of a FILE where functions of the program put them
import Foundation
final class Box { var data = Data(), at = 0; var closed = false }
func filesOfFunctions() {
    let box = Box(), cookie = Unmanaged.passUnretained(box).toOpaque()
    func of(_ p: UnsafeMutableRawPointer?) -> Box { Unmanaged<Box>.fromOpaque(p!).takeUnretainedValue() }
    let f = funopen(cookie, { p, to, n in
        let b = Unmanaged<Box>.fromOpaque(p!).takeUnretainedValue(), some = min(Int(n), b.data.count - b.at)
        for i in 0..<some { to![i] = CChar(bitPattern: b.data[b.at + i]) }
        b.at += some; return Int32(some)
    }, { p, from, n in
        let b = Unmanaged<Box>.fromOpaque(p!).takeUnretainedValue()
        for i in 0..<Int(n) { b.data.append(UInt8(bitPattern: from![i])) }
        b.at = b.data.count; return n
    }, { p, to, from in
        let b = Unmanaged<Box>.fromOpaque(p!).takeUnretainedValue()
        b.at = Int(to) + (from == SEEK_CUR ? b.at : from == SEEK_END ? b.data.count : 0); return fpos_t(b.at)
    }, { p in Unmanaged<Box>.fromOpaque(p!).takeUnretainedValue().closed = true; return 0 })
    guard let f else { return print("none") }
    print(fputs("hello, world", f) >= 0, box.data.count, fflush(f), box.data.count, ftell(f))
    print(fseek(f, 7, SEEK_SET), fgetc(f), ftell(f))
    var text = [CChar](repeating: 0, count: 20)
    print(fread(&text, 1, 19, f), String(cString: text), feof(f) != 0, fileno(f))
    print(fclose(f), box.closed)
    let g = funopen(cookie, nil, nil, nil, nil); print(g == nil, errno == EINVAL)
    let only = funopen(cookie, { _, _, _ in 0 }, nil, nil, nil)!
    print(fputc(65, only), ferror(only) != 0, ftell(only), fseek(only, 0, SEEK_SET), fclose(only))
}
filesOfFunctions()
