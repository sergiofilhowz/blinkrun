import Foundation

// Sums over many numbers at once. Here they are made one after the other: results are the same but for the last digit, which depends on the order that a processor adds in.

public typealias vDSP_Length = UInt
public typealias vDSP_Stride = Int
public let vDSP_HALF_WINDOW = 1, vDSP_HANN_DENORM = 0, vDSP_HANN_NORM = 2

// MARK: Lines of numbers

public func vDSP_vadd(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] + b[k * ib] } }
public func vDSP_vaddD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] + b[k * ib] } }
public func vDSP_vmul(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] * b[k * ib] } }
public func vDSP_vmulD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] * b[k * ib] } }
/// What is taken off, and what is divided by, comes first.
public func vDSP_vsub(_ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] - b[k * ib] } }
public func vDSP_vsubD(_ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] - b[k * ib] } }
public func vDSP_vdiv(_ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] / b[k * ib] } }
public func vDSP_vdivD(_ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] / b[k * ib] } }
public func vDSP_vsadd(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ s: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] + v } }
public func vDSP_vsaddD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ s: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] + v } }
public func vDSP_vsmul(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ s: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] * v } }
public func vDSP_vsmulD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ s: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] * v } }
public func vDSP_vsdiv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ s: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] / v } }
public func vDSP_vsdivD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ s: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] / v } }
public func vDSP_vsma(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ s: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] * v + b[k * ib] } }
public func vDSP_vsmaD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ s: UnsafePointer<Double>, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] * v + b[k * ib] } }
public func vDSP_vma(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ d: UnsafePointer<Float>, _ id: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] * b[k * ib] + d[k * id] } }
public func vDSP_vmaD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ d: UnsafePointer<Double>, _ id: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] * b[k * ib] + d[k * id] } }
public func vDSP_vsmsa(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ s: UnsafePointer<Float>, _ t: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee, w = t.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] * v + w } }
public func vDSP_vsmsaD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ s: UnsafePointer<Double>, _ t: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let v = s.pointee, w = t.pointee; for k in 0..<Int(n) { c[k * ic] = a[k * ia] * v + w } }
public func vDSP_vabs(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = abs(a[k * ia]) } }
public func vDSP_vabsD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = abs(a[k * ia]) } }
public func vDSP_vneg(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = -a[k * ia] } }
public func vDSP_vnegD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = -a[k * ia] } }
public func vDSP_vsq(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] * a[k * ia] } }
public func vDSP_vsqD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] * a[k * ia] } }
public func vDSP_vssq(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] * abs(a[k * ia]) } }
public func vDSP_vssqD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia] * abs(a[k * ia]) } }
public func vDSP_vfrac(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia].truncatingRemainder(dividingBy: 1) } }
public func vDSP_vfracD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = a[k * ia].truncatingRemainder(dividingBy: 1) } }
public func vDSP_vclip(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ low: UnsafePointer<Float>, _ high: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let l = low.pointee, h = high.pointee; for k in 0..<Int(n) { c[k * ic] = min(h, max(l, a[k * ia])) } }
public func vDSP_vclipD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ low: UnsafePointer<Double>, _ high: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let l = low.pointee, h = high.pointee; for k in 0..<Int(n) { c[k * ic] = min(h, max(l, a[k * ia])) } }
public func vDSP_vthr(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ low: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let l = low.pointee; for k in 0..<Int(n) { c[k * ic] = max(l, a[k * ia]) } }
public func vDSP_vthrD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ low: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let l = low.pointee; for k in 0..<Int(n) { c[k * ic] = max(l, a[k * ia]) } }
public func vDSP_vmax(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = max(a[k * ia], b[k * ib]) } }
public func vDSP_vmaxD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = max(a[k * ia], b[k * ib]) } }
public func vDSP_vmin(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = min(a[k * ia], b[k * ib]) } }
public func vDSP_vminD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = min(a[k * ia], b[k * ib]) } }
public func vDSP_vfill(_ s: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = s.pointee } }
public func vDSP_vfillD(_ s: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = s.pointee } }
public func vDSP_vclr(_ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = 0 } }
public func vDSP_vclrD(_ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = 0 } }
public func vDSP_vramp(_ s: UnsafePointer<Float>, _ t: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = s.pointee + Float(k) * t.pointee } }
public func vDSP_vrampD(_ s: UnsafePointer<Double>, _ t: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = s.pointee + Double(k) * t.pointee } }
public func vDSP_vgen(_ s: UnsafePointer<Float>, _ t: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = s.pointee + (t.pointee - s.pointee) * Float(k) / Float(max(1, Int(n) - 1)) } }
public func vDSP_vgenD(_ s: UnsafePointer<Double>, _ t: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = s.pointee + (t.pointee - s.pointee) * Double(k) / Double(max(1, Int(n) - 1)) } }
public func vDSP_vrvrs(_ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) / 2 { let j = (Int(n) - 1 - k) * ic, t = c[k * ic]; c[k * ic] = c[j]; c[j] = t } }
public func vDSP_vrvrsD(_ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) / 2 { let j = (Int(n) - 1 - k) * ic, t = c[k * ic]; c[k * ic] = c[j]; c[j] = t } }
public func vDSP_vdbcon(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ zero: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ power: UInt32) { let z = zero.pointee; for k in 0..<Int(n) { c[k * ic] = (power == 0 ? 10 : 20) * log10(a[k * ia] / z) } }
public func vDSP_vdbconD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ zero: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ power: UInt32) { let z = zero.pointee; for k in 0..<Int(n) { c[k * ic] = (power == 0 ? 10 : 20) * log10(a[k * ia] / z) } }
public func vDSP_vlint(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ m: vDSP_Length) { for k in 0..<Int(n) { let t = b[k * ib], j = Int(t), f = t - Float(j); c[k * ic] = f == 0 ? a[j] : a[j] + f * (a[j + 1] - a[j]) } }
public func vDSP_vlintD(_ a: UnsafePointer<Double>, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ m: vDSP_Length) { for k in 0..<Int(n) { let t = b[k * ib], j = Int(t), f = t - Double(j); c[k * ic] = f == 0 ? a[j] : a[j] + f * (a[j + 1] - a[j]) } }
public func vDSP_desamp(_ a: UnsafePointer<Float>, _ step: vDSP_Stride, _ f: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length, _ p: vDSP_Length) { for k in 0..<Int(n) { c[k] = (0..<Int(p)).reduce(0) { $0 + a[k * step + $1] * f[$1] } } }
public func vDSP_desampD(_ a: UnsafePointer<Double>, _ step: vDSP_Stride, _ f: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length, _ p: vDSP_Length) { for k in 0..<Int(n) { c[k] = (0..<Int(p)).reduce(0) { $0 + a[k * step + $1] * f[$1] } } }
public func vDSP_conv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ f: UnsafePointer<Float>, _ step: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ p: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = (0..<Int(p)).reduce(0) { $0 + a[(k + $1) * ia] * f[$1 * step] } } }
public func vDSP_convD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ f: UnsafePointer<Double>, _ step: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ p: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = (0..<Int(p)).reduce(0) { $0 + a[(k + $1) * ia] * f[$1 * step] } } }
public func vDSP_mmul(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ m: vDSP_Length, _ n: vDSP_Length, _ p: vDSP_Length) { for i in 0..<Int(m) { for j in 0..<Int(n) { c[(i * Int(n) + j) * ic] = (0..<Int(p)).reduce(0) { $0 + a[(i * Int(p) + $1) * ia] * b[($1 * Int(n) + j) * ib] } } } }
public func vDSP_mmulD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ m: vDSP_Length, _ n: vDSP_Length, _ p: vDSP_Length) { for i in 0..<Int(m) { for j in 0..<Int(n) { c[(i * Int(n) + j) * ic] = (0..<Int(p)).reduce(0) { $0 + a[(i * Int(p) + $1) * ia] * b[($1 * Int(n) + j) * ib] } } } }
public func vDSP_mtrans(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ m: vDSP_Length, _ n: vDSP_Length) { for i in 0..<Int(m) { for j in 0..<Int(n) { c[(i * Int(n) + j) * ic] = a[(j * Int(m) + i) * ia] } } }
public func vDSP_mtransD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ m: vDSP_Length, _ n: vDSP_Length) { for i in 0..<Int(m) { for j in 0..<Int(n) { c[(i * Int(n) + j) * ic] = a[(j * Int(m) + i) * ia] } } }

// MARK: One number of many

public func vDSP_sve(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t += a[k * ia] }; r.pointee = t }
public func vDSP_sveD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t += a[k * ia] }; r.pointee = t }
public func vDSP_svesq(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t += a[k * ia] * a[k * ia] }; r.pointee = t }
public func vDSP_svesqD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t += a[k * ia] * a[k * ia] }; r.pointee = t }
public func vDSP_svemg(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t += abs(a[k * ia]) }; r.pointee = t }
public func vDSP_svemgD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t += abs(a[k * ia]) }; r.pointee = t }
public func vDSP_meanv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t += a[k * ia] }; r.pointee = t / Float(n) }
public func vDSP_meanvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t += a[k * ia] }; r.pointee = t / Double(n) }
public func vDSP_meamgv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t += abs(a[k * ia]) }; r.pointee = t / Float(n) }
public func vDSP_meamgvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t += abs(a[k * ia]) }; r.pointee = t / Double(n) }
public func vDSP_measqv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t += a[k * ia] * a[k * ia] }; r.pointee = t / Float(n) }
public func vDSP_measqvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t += a[k * ia] * a[k * ia] }; r.pointee = t / Double(n) }
public func vDSP_rmsqv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t += a[k * ia] * a[k * ia] }; r.pointee = (t / Float(n)).squareRoot() }
public func vDSP_rmsqvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t += a[k * ia] * a[k * ia] }; r.pointee = (t / Double(n)).squareRoot() }
public func vDSP_dotpr(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t += a[k * ia] * b[k * ib] }; r.pointee = t }
public func vDSP_dotprD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t += a[k * ia] * b[k * ib] }; r.pointee = t }
public func vDSP_distancesq(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { let d = a[k * ia] - b[k * ib]; t += d * d }; r.pointee = t }
public func vDSP_distancesqD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { let d = a[k * ia] - b[k * ib]; t += d * d }; r.pointee = t }
public func vDSP_maxv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = -.infinity; for k in 0..<Int(n) { t = max(t, a[k * ia]) }; r.pointee = t }
public func vDSP_maxvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = -.infinity; for k in 0..<Int(n) { t = max(t, a[k * ia]) }; r.pointee = t }
public func vDSP_minv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = .infinity; for k in 0..<Int(n) { t = min(t, a[k * ia]) }; r.pointee = t }
public func vDSP_minvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = .infinity; for k in 0..<Int(n) { t = min(t, a[k * ia]) }; r.pointee = t }
public func vDSP_maxmgv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0; for k in 0..<Int(n) { t = max(t, abs(a[k * ia])) }; r.pointee = t }
public func vDSP_maxmgvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0; for k in 0..<Int(n) { t = max(t, abs(a[k * ia])) }; r.pointee = t }
public func vDSP_minmgv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = .infinity; for k in 0..<Int(n) { t = min(t, abs(a[k * ia])) }; r.pointee = t }
public func vDSP_minmgvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = .infinity; for k in 0..<Int(n) { t = min(t, abs(a[k * ia])) }; r.pointee = t }
public func vDSP_maxvi(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ at: UnsafeMutablePointer<vDSP_Length>, _ n: vDSP_Length) { var t: Float = -.infinity; at.pointee = 0; for k in 0..<Int(n) where a[k * ia] > t { t = a[k * ia]; at.pointee = UInt(k * ia) }; r.pointee = t }
public func vDSP_maxviD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ at: UnsafeMutablePointer<vDSP_Length>, _ n: vDSP_Length) { var t: Double = -.infinity; at.pointee = 0; for k in 0..<Int(n) where a[k * ia] > t { t = a[k * ia]; at.pointee = UInt(k * ia) }; r.pointee = t }
public func vDSP_minvi(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Float>, _ at: UnsafeMutablePointer<vDSP_Length>, _ n: vDSP_Length) { var t: Float = .infinity; at.pointee = 0; for k in 0..<Int(n) where a[k * ia] < t { t = a[k * ia]; at.pointee = UInt(k * ia) }; r.pointee = t }
public func vDSP_minviD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ r: UnsafeMutablePointer<Double>, _ at: UnsafeMutablePointer<vDSP_Length>, _ n: vDSP_Length) { var t: Double = .infinity; at.pointee = 0; for k in 0..<Int(n) where a[k * ia] < t { t = a[k * ia]; at.pointee = UInt(k * ia) }; r.pointee = t }
public func vDSP_normalize(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>?, _ ic: vDSP_Stride, _ mean: UnsafeMutablePointer<Float>, _ deviation: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { var t: Float = 0, q: Float = 0; for k in 0..<Int(n) { t += a[k * ia] }; let m = t / Float(n); for k in 0..<Int(n) { let d = a[k * ia] - m; q += d * d }; let s = (q / Float(n)).squareRoot(); mean.pointee = m; deviation.pointee = s; if let c { for k in 0..<Int(n) { c[k * ic] = (a[k * ia] - m) / s } } }
public func vDSP_normalizeD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>?, _ ic: vDSP_Stride, _ mean: UnsafeMutablePointer<Double>, _ deviation: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { var t: Double = 0, q: Double = 0; for k in 0..<Int(n) { t += a[k * ia] }; let m = t / Double(n); for k in 0..<Int(n) { let d = a[k * ia] - m; q += d * d }; let s = (q / Double(n)).squareRoot(); mean.pointee = m; deviation.pointee = s; if let c { for k in 0..<Int(n) { c[k * ic] = (a[k * ia] - m) / s } } }

// MARK: Windows

/// Only the first half of one is made if that is asked for.
public func vDSP_hann_window(_ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length, _ flag: Int32) { let f: (Float) -> Float = { x in (2 & flag != 0 ? 0.8165 : 0.5) * (1 - cos(x)) }; for k in 0..<(1 & flag != 0 ? (Int(n) + 1) / 2 : Int(n)) { c[k] = f(2 * .pi * Float(k) / Float(n)) } }
public func vDSP_hann_windowD(_ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length, _ flag: Int32) { let f: (Double) -> Double = { x in (2 & flag != 0 ? 0.8165 : 0.5) * (1 - cos(x)) }; for k in 0..<(1 & flag != 0 ? (Int(n) + 1) / 2 : Int(n)) { c[k] = f(2 * .pi * Double(k) / Double(n)) } }
public func vDSP_hamm_window(_ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length, _ flag: Int32) { let f: (Float) -> Float = { x in 0.54 - 0.46 * cos(x) }; for k in 0..<(1 & flag != 0 ? (Int(n) + 1) / 2 : Int(n)) { c[k] = f(2 * .pi * Float(k) / Float(n)) } }
public func vDSP_hamm_windowD(_ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length, _ flag: Int32) { let f: (Double) -> Double = { x in 0.54 - 0.46 * cos(x) }; for k in 0..<(1 & flag != 0 ? (Int(n) + 1) / 2 : Int(n)) { c[k] = f(2 * .pi * Double(k) / Double(n)) } }
public func vDSP_blkman_window(_ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length, _ flag: Int32) { let f: (Float) -> Float = { x in 0.42 - 0.5 * cos(x) + 0.08 * cos(2 * x) }; for k in 0..<(1 & flag != 0 ? (Int(n) + 1) / 2 : Int(n)) { c[k] = f(2 * .pi * Float(k) / Float(n)) } }
public func vDSP_blkman_windowD(_ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length, _ flag: Int32) { let f: (Double) -> Double = { x in 0.42 - 0.5 * cos(x) + 0.08 * cos(2 * x) }; for k in 0..<(1 & flag != 0 ? (Int(n) + 1) / 2 : Int(n)) { c[k] = f(2 * .pi * Double(k) / Double(n)) } }

// MARK: Kinds of numbers

public func vDSP_vspdp(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Double(a[k * ia]) } }
public func vDSP_vdpsp(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Float(a[k * ia]) } }
public func vDSP_vflt8(_ a: UnsafePointer<Int8>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Float(a[k * ia]) } }
public func vDSP_vflt8D(_ a: UnsafePointer<Int8>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Double(a[k * ia]) } }
public func vDSP_vfix8(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int8>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int8(a[k * ia]) } }
public func vDSP_vfix8D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int8>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int8(a[k * ia]) } }
public func vDSP_vfixr8(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int8>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int8(a[k * ia].rounded(.toNearestOrEven)) } }
public func vDSP_vfixr8D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int8>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int8(a[k * ia].rounded(.toNearestOrEven)) } }
public func vDSP_vflt16(_ a: UnsafePointer<Int16>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Float(a[k * ia]) } }
public func vDSP_vflt16D(_ a: UnsafePointer<Int16>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Double(a[k * ia]) } }
public func vDSP_vfix16(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int16>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int16(a[k * ia]) } }
public func vDSP_vfix16D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int16>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int16(a[k * ia]) } }
public func vDSP_vfixr16(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int16>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int16(a[k * ia].rounded(.toNearestOrEven)) } }
public func vDSP_vfixr16D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int16>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int16(a[k * ia].rounded(.toNearestOrEven)) } }
public func vDSP_vflt32(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Float(a[k * ia]) } }
public func vDSP_vflt32D(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Double(a[k * ia]) } }
public func vDSP_vfix32(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int32(a[k * ia]) } }
public func vDSP_vfix32D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int32(a[k * ia]) } }
public func vDSP_vfixr32(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int32(a[k * ia].rounded(.toNearestOrEven)) } }
public func vDSP_vfixr32D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Int32(a[k * ia].rounded(.toNearestOrEven)) } }
public func vDSP_vfltu8(_ a: UnsafePointer<UInt8>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Float(a[k * ia]) } }
public func vDSP_vfltu8D(_ a: UnsafePointer<UInt8>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic] = Double(a[k * ia]) } }

// MARK: vForce

public func vvsqrtf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = y[k].squareRoot() } }
public func vvsqrt(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = y[k].squareRoot() } }
public func vvexpf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = exp(y[k]) } }
public func vvexp(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = exp(y[k]) } }
public func vvexp2f(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = exp2(y[k]) } }
public func vvexp2(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = exp2(y[k]) } }
public func vvlogf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = log(y[k]) } }
public func vvlog(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = log(y[k]) } }
public func vvlog2f(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = log2(y[k]) } }
public func vvlog2(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = log2(y[k]) } }
public func vvlog10f(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = log10(y[k]) } }
public func vvlog10(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = log10(y[k]) } }
public func vvsinf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = sin(y[k]) } }
public func vvsin(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = sin(y[k]) } }
public func vvcosf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = cos(y[k]) } }
public func vvcos(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = cos(y[k]) } }
public func vvtanf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = tan(y[k]) } }
public func vvtan(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = tan(y[k]) } }
public func vvtanhf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = tanh(y[k]) } }
public func vvtanh(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = tanh(y[k]) } }
public func vvfabsf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = abs(y[k]) } }
public func vvfabs(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = abs(y[k]) } }
public func vvfloorf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = floor(y[k]) } }
public func vvfloor(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = floor(y[k]) } }
public func vvceilf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = ceil(y[k]) } }
public func vvceil(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = ceil(y[k]) } }
public func vvrecf(_ x: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = 1 / y[k] } }
public func vvrec(_ x: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = 1 / y[k] } }
/// The powers come before what is raised to them.
public func vvpowf(_ x: UnsafeMutablePointer<Float>, _ e: UnsafePointer<Float>, _ y: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = pow(y[k], e[k]) } }
public func vvpow(_ x: UnsafeMutablePointer<Double>, _ e: UnsafePointer<Double>, _ y: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for k in 0..<Int(n.pointee) { x[k] = pow(y[k], e[k]) } }

// MARK: BLAS

public struct CBLAS_ORDER: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ v: UInt32) { rawValue = v } }
public struct CBLAS_TRANSPOSE: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ v: UInt32) { rawValue = v } }
public let CblasRowMajor = CBLAS_ORDER(101), CblasColMajor = CBLAS_ORDER(102), CblasNoTrans = CBLAS_TRANSPOSE(111), CblasTrans = CBLAS_TRANSPOSE(112), CblasConjTrans = CBLAS_TRANSPOSE(113)

/// Where a line that is gone through backwards begins.
private func from(_ n: Int32, _ i: Int32) -> Int { i < 0 ? Int((1 - n) * i) : 0 }
public func cblas_sdot(_ n: Int32, _ x: UnsafePointer<Float>, _ ix: Int32, _ y: UnsafePointer<Float>, _ iy: Int32) -> Float { let bx = from(n, ix), by = from(n, iy); return (0..<Int(n)).reduce(0) { $0 + x[bx + $1 * Int(ix)] * y[by + $1 * Int(iy)] } }
public func cblas_saxpy(_ n: Int32, _ a: Float, _ x: UnsafePointer<Float>, _ ix: Int32, _ y: UnsafeMutablePointer<Float>, _ iy: Int32) { let bx = from(n, ix), by = from(n, iy); for k in 0..<Int(n) { y[by + k * Int(iy)] += a * x[bx + k * Int(ix)] } }
public func cblas_scopy(_ n: Int32, _ x: UnsafePointer<Float>, _ ix: Int32, _ y: UnsafeMutablePointer<Float>, _ iy: Int32) { let bx = from(n, ix), by = from(n, iy); for k in 0..<Int(n) { y[by + k * Int(iy)] = x[bx + k * Int(ix)] } }
public func cblas_sscal(_ n: Int32, _ a: Float, _ x: UnsafeMutablePointer<Float>, _ ix: Int32) { for k in 0..<Int(n) { x[k * Int(ix)] *= a } }
public func cblas_snrm2(_ n: Int32, _ x: UnsafePointer<Float>, _ ix: Int32) -> Float { (0..<Int(n)).reduce(Float(0)) { $0 + x[$1 * Int(ix)] * x[$1 * Int(ix)] }.squareRoot() }
public func cblas_sasum(_ n: Int32, _ x: UnsafePointer<Float>, _ ix: Int32) -> Float { (0..<Int(n)).reduce(0) { $0 + abs(x[$1 * Int(ix)]) } }
public func cblas_isamax(_ n: Int32, _ x: UnsafePointer<Float>, _ ix: Int32) -> Int32 { Int32((0..<Int(n)).max { abs(x[$0 * Int(ix)]) < abs(x[$1 * Int(ix)]) } ?? 0) }
public func cblas_sgemv(_ order: CBLAS_ORDER, _ turned: CBLAS_TRANSPOSE, _ m: Int32, _ n: Int32, _ alpha: Float, _ a: UnsafePointer<Float>, _ la: Int32, _ x: UnsafePointer<Float>, _ ix: Int32, _ beta: Float, _ y: UnsafeMutablePointer<Float>, _ iy: Int32) {
    let flat = (turned == CblasNoTrans) == (order == CblasRowMajor), t = turned != CblasNoTrans, rows = t ? n : m, columns = t ? m : n, bx = from(columns, ix), by = from(rows, iy)
    for i in 0..<Int(rows) { var s: Float = 0; for j in 0..<Int(columns) { s += a[flat ? i * Int(la) + j : j * Int(la) + i] * x[bx + j * Int(ix)] }; let p = by + i * Int(iy); y[p] = alpha * s + (beta == 0 ? 0 : beta * y[p]) }
}
public func cblas_sgemm(_ order: CBLAS_ORDER, _ ta: CBLAS_TRANSPOSE, _ tb: CBLAS_TRANSPOSE, _ m: Int32, _ n: Int32, _ k: Int32, _ alpha: Float, _ a: UnsafePointer<Float>, _ la: Int32, _ b: UnsafePointer<Float>, _ lb: Int32, _ beta: Float, _ c: UnsafeMutablePointer<Float>, _ lc: Int32) {
    let row = order == CblasRowMajor, fa = (ta == CblasNoTrans) == row, fb = (tb == CblasNoTrans) == row
    for i in 0..<Int(m) { for j in 0..<Int(n) {
        var s: Float = 0
        for l in 0..<Int(k) { s += a[fa ? i * Int(la) + l : l * Int(la) + i] * b[fb ? l * Int(lb) + j : j * Int(lb) + l] }
        let p = row ? i * Int(lc) + j : j * Int(lc) + i
        c[p] = alpha * s + (beta == 0 ? 0 : beta * c[p])
    } }
}
public func cblas_ddot(_ n: Int32, _ x: UnsafePointer<Double>, _ ix: Int32, _ y: UnsafePointer<Double>, _ iy: Int32) -> Double { let bx = from(n, ix), by = from(n, iy); return (0..<Int(n)).reduce(0) { $0 + x[bx + $1 * Int(ix)] * y[by + $1 * Int(iy)] } }
public func cblas_daxpy(_ n: Int32, _ a: Double, _ x: UnsafePointer<Double>, _ ix: Int32, _ y: UnsafeMutablePointer<Double>, _ iy: Int32) { let bx = from(n, ix), by = from(n, iy); for k in 0..<Int(n) { y[by + k * Int(iy)] += a * x[bx + k * Int(ix)] } }
public func cblas_dcopy(_ n: Int32, _ x: UnsafePointer<Double>, _ ix: Int32, _ y: UnsafeMutablePointer<Double>, _ iy: Int32) { let bx = from(n, ix), by = from(n, iy); for k in 0..<Int(n) { y[by + k * Int(iy)] = x[bx + k * Int(ix)] } }
public func cblas_dscal(_ n: Int32, _ a: Double, _ x: UnsafeMutablePointer<Double>, _ ix: Int32) { for k in 0..<Int(n) { x[k * Int(ix)] *= a } }
public func cblas_dnrm2(_ n: Int32, _ x: UnsafePointer<Double>, _ ix: Int32) -> Double { (0..<Int(n)).reduce(Double(0)) { $0 + x[$1 * Int(ix)] * x[$1 * Int(ix)] }.squareRoot() }
public func cblas_dasum(_ n: Int32, _ x: UnsafePointer<Double>, _ ix: Int32) -> Double { (0..<Int(n)).reduce(0) { $0 + abs(x[$1 * Int(ix)]) } }
public func cblas_idamax(_ n: Int32, _ x: UnsafePointer<Double>, _ ix: Int32) -> Int32 { Int32((0..<Int(n)).max { abs(x[$0 * Int(ix)]) < abs(x[$1 * Int(ix)]) } ?? 0) }
public func cblas_dgemv(_ order: CBLAS_ORDER, _ turned: CBLAS_TRANSPOSE, _ m: Int32, _ n: Int32, _ alpha: Double, _ a: UnsafePointer<Double>, _ la: Int32, _ x: UnsafePointer<Double>, _ ix: Int32, _ beta: Double, _ y: UnsafeMutablePointer<Double>, _ iy: Int32) {
    let flat = (turned == CblasNoTrans) == (order == CblasRowMajor), t = turned != CblasNoTrans, rows = t ? n : m, columns = t ? m : n, bx = from(columns, ix), by = from(rows, iy)
    for i in 0..<Int(rows) { var s: Double = 0; for j in 0..<Int(columns) { s += a[flat ? i * Int(la) + j : j * Int(la) + i] * x[bx + j * Int(ix)] }; let p = by + i * Int(iy); y[p] = alpha * s + (beta == 0 ? 0 : beta * y[p]) }
}
public func cblas_dgemm(_ order: CBLAS_ORDER, _ ta: CBLAS_TRANSPOSE, _ tb: CBLAS_TRANSPOSE, _ m: Int32, _ n: Int32, _ k: Int32, _ alpha: Double, _ a: UnsafePointer<Double>, _ la: Int32, _ b: UnsafePointer<Double>, _ lb: Int32, _ beta: Double, _ c: UnsafeMutablePointer<Double>, _ lc: Int32) {
    let row = order == CblasRowMajor, fa = (ta == CblasNoTrans) == row, fb = (tb == CblasNoTrans) == row
    for i in 0..<Int(m) { for j in 0..<Int(n) {
        var s: Double = 0
        for l in 0..<Int(k) { s += a[fa ? i * Int(la) + l : l * Int(la) + i] * b[fb ? l * Int(lb) + j : j * Int(lb) + l] }
        let p = row ? i * Int(lc) + j : j * Int(lc) + i
        c[p] = alpha * s + (beta == 0 ? 0 : beta * c[p])
    } }
}
