// ways: --warnings
// Where a word of access has no place, or says nothing that isn't so already.

public public func twice() {} // refused: duplicate modifier
private public var x = 1 // refused: multiple incompatible access-level modifiers specified
private(get) var y = 2 // refused: expected 'set' as subject of 'private' modifier
public private(set) var z = 2
private public(set) var w = 2 // refused: private variable cannot have a public setter

protocol P {
    public func f() // refused: 'public' modifier cannot be used in protocols
}

private extension Int {
    private func a() {}
    public func b() {} // refused: warning: 'public' modifier conflicts with extension's default access of 'private'
}

private protocol Secret {}
struct S {}
private extension S: Secret {} // refused: 'private' modifier cannot be used with extensions that declare protocol conformances

open struct T {} // refused: only classes and overridable class members can be declared 'open'; use 'public'
open func g() {} // refused: only classes and overridable class members can be declared 'open'; use 'public'

enum E { private case one } // refused: 'private' modifier cannot be applied to this declaration
