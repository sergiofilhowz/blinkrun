import Foundation

class Work: NSObject {
    @objc(own:) func a(_ x: Int) {}
    @objc(own) func b(_ x: Int) {} // refused
    @objc(other:) func c(_ x: Int) throws {} // refused
    @objc(other:error:) func d(_ x: Int) throws {}
    @objc(rest) func e() async {} // refused
    @objc(restThen:) func f() async throws {}
    @objc(tell:with:) func g(_ x: Int) {} // refused
    @objc(initEmpty) init(empty: ()) {}
    @objc(initWithSize:and:) init(size: Int) {} // refused
    @objc func h(_ x: Int) throws {}
    @objc(kept) var k: Int { 1 }
}
