struct F: OptionSet { let rawValue: Int; static let a = F(rawValue: 1), b = F(rawValue: 2) }
func h<T: Hashable>(_ v: T, _ f: F) { print(v, f.rawValue) }
func s<T: Hashable>(_ v: T, _ f: Set<Int>) { print(v, f) }
func q<T: Sequence>(_ f: F, _ v: T) { print(f.rawValue, Array(v)) }
h([Int](), [.a]); h([Int](), []); h([Int: Int](), [.a, .b]); h(Set<Int>(), .b); h([Int](repeating: 1, count: 2), [.a])
s([Int](), [1]); s(Array("ab"), []); q([.a], [Int]()); q([], 0..<2)
