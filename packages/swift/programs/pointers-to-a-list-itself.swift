// `&list` where a pointer to lists is wanted is the list; where one to its elements is, those
func add<E>(_ all: [E], to first: UnsafeMutablePointer<ContiguousArray<E>>? = nil, and second: UnsafeMutablePointer<[E]>? = nil) {
    for one in all {
        first?.pointee.append(one)
        second?.pointee.append(one)
    }
}
func fill(_ place: UnsafeMutablePointer<[Int]>) { place.pointee = [7] }
func set<E>(_ place: UnsafeMutablePointer<E>, _ value: E) { place.pointee = value }
func second(_ place: UnsafeMutablePointer<[Int]>) { place[1] = [9] }
func look(_ place: UnsafePointer<[[Int]]>) { print(place.pointee) }
func raw(_ place: UnsafeMutableRawPointer) { place.storeBytes(of: 5, as: Int.self) }

var first = ContiguousArray<Int>(), other = [Int]()
add([1, 2], to: &first, and: &other)
print(Array(first), other)
fill(&other)
print(other)
set(&other, 8)
print(other)
set(&other, [1, 2, 3])
print(other)
raw(&other)
print(other)
var lists = [[1], [2]]
second(&lists)
print(lists)
look(&lists)
func inside<C: RangeReplaceableCollection>(_ all: C) -> C {
    var kept = ContiguousArray<C.Element>()
    add(Array(all), to: &kept)
    return C(kept)
}
print(inside("text"), inside([1.5]))
