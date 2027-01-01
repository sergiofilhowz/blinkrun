// Aliases of extensions that hold for some types only
class Base<T> { init() {} }
extension Base where T: Comparable { typealias Item = [T] }
extension Base where T == Any { typealias Item = Bool }
print(Base<Int>.Item.self, Base<Any>.Item.self)
struct Bose<T> { init() {} }
extension Bose where T: Comparable { typealias Item = [T] }
extension Bose where T == String? { typealias Item = Bool }
print(Bose<Int>.Item.self, Bose<String?>.Item.self)
