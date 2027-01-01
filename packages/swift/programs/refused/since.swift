// ways: --oldest=16.4 --warnings
// What the oldest system that an app is made for doesn't have yet, and what is deprecated.
import Foundation

@available(iOS 17, *)
struct NewType { var n = 0 }

@available(iOS 17.2, *)
func newer() -> Int { return 1 }

@available(iOS 16, *)
func known() -> Int { return 1 }

@available(macOS 99, *)
func elsewhere() -> Int { return 1 }

func older() -> Int {
    return newer() // refused: 'newer()' is only available in iOS 17.2 or newer
}

func plain() -> Int { return known() + elsewhere() }

extension NewType { func f() {} } // refused: 'NewType' is only available in iOS 17 or newer

@available(iOS 18, *)
extension NewType { func g() -> Int { return newer() + n } }

func asked() -> Int {
    guard #available(iOS 17.2, *) else { return 0 }
    return newer() + NewType().n
}

func notAsked(_ type: NewType) { // refused: 'NewType' is only available in iOS 17 or newer
    if #unavailable(iOS 17.2) {
        _ = newer() // refused: 'newer()' is only available in iOS 17.2 or newer
    } else {
        _ = newer()
    }
    if #available(iOS 17, *) {
        _ = newer() // refused: 'newer()' is only available in iOS 17.2 or newer
        if #available(iOS 17.2, *), type.n > 1 { _ = newer() }
    }
}

func run(_ f: () -> Void) { f() }

func inside(_ n: Int) {
    run {
        guard #available(iOS 18, *) else { return }
        _ = newer()
    }
    switch n {
    case 1:
        guard #available(iOS 18, *) else { return }
        _ = newer()
    default:
        _ = newer() // refused: 'newer()' is only available in iOS 17.2 or newer
    }
    while #available(iOS 18, *) { _ = newer() }
}

struct Keeps {
    @available(iOS 17, *) // refused: stored properties cannot be marked potentially unavailable with '@available'
    var n = 0
    @available(iOS 17, *) var m: NewType { NewType() }
    @available(iOS 17, *) static var s = NewType()
    @available(iOS 17, *) lazy var l: NewType = NewType() // refused: stored properties cannot be marked potentially unavailable with '@available'
    @available(iOS 16, *) var o = 0
    var p: Int {
        if #available(iOS 17, *) { return NewType().n }
        return 0
    }
}

enum Kinds {
    @available(iOS 17, *) case one
    @available(iOS 17, *) case two(Int) // refused: enum cases with associated values cannot be marked potentially unavailable with '@available'
    case three
}

func name(_ kind: Kinds) -> Int {
    switch kind {
    case .one: return 1
    case .two(let n): return n
    case .three: return 3
    }
}

class Above {
    func f() {}
    @available(iOS 17, *) func g() {}
}

class Below: Above {
    @available(iOS 17, *) override func f() {} // refused: overriding 'f' must be as available as declaration it overrides
    @available(iOS 17, *) override func g() {}
}

@available(iOS 17, *)
class Later: Above {
    override func f() { _ = NewType() }
}

// Types may conform to what is newer than they are.
@available(iOS 17, *)
protocol NewPromise {}
struct Keeper: NewPromise {}
extension Keeps: NewPromise {}

// Of two with the same name the one that is there is taken.
@available(iOS 17, *)
func twice(_ n: Double) {}
func twice(_ n: Int) {}
func calls() { twice(1) }

@available(*, deprecated, renamed: "fresh()")
func stale() {}
@available(iOS, deprecated: 16.0, message: "use fresh()")
func staleSince() {}
@available(iOS, deprecated: 100.0, message: "use fresh()")
func staleLater() {}
@available(*, deprecated)
struct Ancient {
    func f() -> Ancient { stale(); return Ancient() }
}

func fresh() {
    stale() // refused: 'stale()' is deprecated: renamed to 'fresh()'
    staleSince() // refused: 'staleSince()' was deprecated in iOS 16.0: use fresh()
    staleLater()
    let a: Ancient? = nil // refused: 'Ancient' is deprecated
    _ = a
}

@available(*, unavailable)
struct Gone {}
@available(*, unavailable)
var gone: Gone { Gone() }
@available(*, unavailable, renamed: "fresh")
func went(_ a: Int, by b: Int) {}
func uses() {
    went(1, by: 2) // refused: 'went(_:by:)' has been renamed to 'fresh'
}
