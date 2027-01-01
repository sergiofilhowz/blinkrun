// What an app sees of the machine, in Swift and in C
import Foundation
#if arch(arm64)
print("arm64")
#elseif arch(x86_64)
print("x86_64")
#endif
#if arch(arm) || arch(i386) || arch(arm64_32) || arch(wasm32) || arch(x86_64)
print("another")
#endif
#if _pointerBitWidth(_64) && _endian(little)
print("64 bits, the least first")
#endif
var name = utsname(); uname(&name)
print(withUnsafeBytes(of: &name.machine) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }, MemoryLayout.size(ofValue: name))
func number(_ name: String) -> Int32 { var n: Int32 = -1, size = 4; return sysctlbyname(name, &n, &size, nil, 0) == 0 ? n : -errno }
print(number("hw.cputype") == CPU_TYPE_ARM64, number("hw.cpu64bit_capable"), number("hw.optional.arm64"), number("hw.byteorder"), number("sysctl.proc_translated"))
var size = 0; sysctlbyname("hw.machine", nil, &size, nil, 0)
var text = [CChar](repeating: 0, count: size); sysctlbyname("hw.machine", &text, &size, nil, 0); print(String(cString: text), size)
print(MemoryLayout<CLongDouble>.size, CLongDouble.self, MemoryLayout<CLong>.size, MemoryLayout<CVaListPointer>.size, CChar.min, MemoryLayout<jmp_buf>.size)
print(NSHomeDirectory().isEmpty, Int(bitPattern: nil) == 0, sysconf(_SC_PAGESIZE), getpagesize())
