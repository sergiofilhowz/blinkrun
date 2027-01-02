// Dictionaries, lists and sets whose parts go from Objective-C to Swift, and operators of one's own on them
import Foundation
func f(_ k: Any?) -> [String: any Sendable]? { guard let a = k as? [CFString: any Sendable] else { return nil }; return a as [String: any Sendable] }
print(f(["a": 1]) ?? [:])
let n: [NSString: Any] = ["b": 2], l = [NSNumber(value: 1), 2] as [NSNumber], s: Set<NSString> = ["x"]
print((n as [String: Any])["b"] ?? 0, l as? [Int] ?? [], s as Set<String>, (["k": ["z" as NSString]] as [String: [NSString]]) as [String: [String]])
protocol U { var d: [String: String] { get } }
struct T: U { var n: String; var d: [String: String] { ["t": n] } }
func |<Key: Any, Value: Any> (l: Dictionary<Key, Value>, r: Dictionary<Key, Value>) -> Dictionary<Key, Any> {
    var m: Dictionary<Key, Any> = l
    r.forEach { k, v in m[k] = v }
    return m
}
func | (l: U, r: U) -> Dictionary<String, Any> { return l.d | r.d }
func | (l: U, r: Dictionary<String, Any>) -> Dictionary<String, Any> { return l.d | r }
func | (l: Dictionary<String, Any>, r: U) -> Dictionary<String, Any> { return r.d | l }
print((T(n: "a") | T(n: "b")).count, (T(n: "a") | ["x": 1]).count, (["x": 1, "y": 2] | T(n: "a")).count)
let text = "hello world"
if let r: Range = text.range(of: "wor") { print(text[r]) }
