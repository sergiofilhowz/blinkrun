// `_Inner?.self`, where the type's name begins with no capital letter
public struct Track: Sendable {
    struct Entry: @unchecked Sendable {}
    struct _AccessList: Sendable { var n = 0; internal init() {}; mutating func merge(_ o: _AccessList) { n += o.n } }
}
enum Local { nonisolated(unsafe) static var value: UnsafeMutableRawPointer? }
@available(iOS, deprecated: 26) @discardableResult
private func make<T>(_ apply: () -> T) -> (T, Track._AccessList?) {
  var accessList: Track._AccessList?
  let result = withUnsafeMutablePointer(to: &accessList) { ptr in
    let previous = Local.value
    Local.value = UnsafeMutableRawPointer(ptr)
    defer {
      if let scoped = ptr.pointee, let previous {
        if var prevList = previous.assumingMemoryBound(to: Track._AccessList?.self)
          .pointee
        {
          prevList.merge(scoped)
          previous.assumingMemoryBound(to: Track._AccessList?.self).pointee = prevList
        } else {
          previous.assumingMemoryBound(to: Track._AccessList?.self).pointee = scoped
        }
      }
      Local.value = previous
    }
    return apply()
  }
  return (result, accessList)
}
func touch() { if let p = Local.value?
      .assumingMemoryBound(to: Track._AccessList?.self) { if p.pointee == nil { p.pointee = Track._AccessList() }; p.pointee?.n += 1 } }
print(make { touch(); return make { touch(); touch() }.1!.n }.1!.n)
