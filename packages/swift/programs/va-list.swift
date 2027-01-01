import Darwin
func show(_ f: String, _ a: [CVarArg]) {
    var text = [CChar](repeating: 0, count: 200)
    let n = withVaList(a) { vsnprintf(&text, 200, f, $0) }
    print(n, String(cString: text))
}
show("%d|%ld|%lld|%hhu|%u|%x", [Int32(-7), -8, Int64(1) << 40, UInt8(200), UInt32.max, UInt16(0xbeef)])
show("%.3f %g %e", [1.5, Float(0.25), 1e10])
show("%5d|%-5d|%05d|%+d", [1, 2, 3, 4])
"word".withCString { show("[%s] [%10s] [%.2s]", [$0, $0, $0]) }
show("none %%", [])
print(MemoryLayout<CVaListPointer>.size)
func log(_ f: String, _ a: CVarArg...) { withVaList(a) { print(vprintf(f, $0)) } }
log("%d-%d\n", 1, 2)
fflush(stdout)
var out: UnsafeMutablePointer<CChar>?
print(withVaList([9, 1.25]) { vasprintf(&out, "%d and %.2f", $0) }, String(cString: out!))
free(out)
