// Lists beside others with `+` where something else than an `Array` is wanted
import Foundation
enum Part: Equatable { case none, body(ArraySlice<UInt8>), all(ContiguousArray<UInt8>) }
func sumsOfSlices() {
    func list(_ s: String) -> [UInt8] { Array(s.utf8) }
    func chunk(_ s: String) -> ArraySlice<UInt8> { ArraySlice(s.utf8) }
    func take(_ x: ArraySlice<UInt8>) { print(Array(x), x.startIndex, type(of: x)) }
    take(list("24") + [13, 10])
    take([13, 10] + list("24"))
    take(list("24") + [13, 10] + list("1"))
    take([1] + list("24") + [13] + chunk("2") + [2])
    take(chunk("2") + [13] + list("1"))
    let a: ArraySlice<UInt8> = list("24") + [13, 10] + list("1") + [1] + [2]
    print(Array(a))
    let all: [Part] = [.body(list("24") + [13, 10]), .none, .body([1] + list("2") + [3])]
    print(all.map { if case .body(let x) = $0 { return Array(x) } else { return [] } })
    print(Part.body(list("1") + [2] + list("3")) == .body([49, 2, 51]))
    let plain = list("2") + [1] + list("3")
    print(type(of: plain), plain)
    var data = Data([1]); data += list("1") + [2]
    print(Array(data))
}
sumsOfSlices()
