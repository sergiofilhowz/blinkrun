// A closure that stays names the object that it keeps alive
class Keeper {
    var x = 1
    var late: () -> Void = {}
    static var shared = 1
    static func all() {}
    func m() {}
    func keep(_ f: @escaping () -> Void) { late = f }
    func use(_ f: () -> Void) { f() }
    func lazily(_ f: @autoclosure @escaping () -> Int) { late = { _ = f() } }
    func now(_ f: @autoclosure () -> Int) { _ = f() }
    func all(_ yes: Bool) {
        use { x += 1; m() }
        keep { self.x += 1; self.m() }
        keep { [self] in x += 1; m() }
        keep { [unowned self] in x += 1; m() }
        keep { x += 1 } // refused: reference to property 'x' in closure requires explicit use of 'self' to make capture semantics explicit
        keep { m() } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
        keep { use { m() } } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
        use { keep { m() } } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
        keep { [x] in print(x); let m = 2; print(m) }
        keep { let x = 2; print(x) }
        late = { m() } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
        let kept = { m() } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
        kept()
        let _: Void = { m() }()
        lazily(x) // refused: reference to property 'x' in closure requires explicit use of 'self' to make capture semantics explicit
        lazily(self.x)
        now(x)
        keep(yes ? { m() } : { self.m() }) // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
        keep { _ = [1].map { $0 + x } } // refused: reference to property 'x' in closure requires explicit use of 'self' to make capture semantics explicit
        keep { Self.all(); _ = Self.shared }
        func inner() { m() }
        keep { inner() }
        keep {
            func inside() { m() } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
            inside()
        }
    }
    func weakly() {
        keep { [weak self] in
            guard let self else { return }
            m()
            x += 1
        }
        keep { [weak self] in if let self { m() } }
        keep { [weak self] in guard let self = self else { return }; m() }
        keep { [weak self] in self?.m() }
        keep { [weak self] in
            m() // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
            guard let self else { return }
            keep { m() } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
            keep { [self] in m() } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
            keep { self.m() }
        }
        // What is within names it too, also where it doesn't stay
        keep { [weak self] in guard let self else { return }; use { m() } } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
        keep { [weak self] in if let self { use { self.m() }; _ = [1].map { $0 + x } } } // refused: reference to property 'x' in closure requires explicit use of 'self' to make capture semantics explicit
    }
    lazy var made: () -> Void = { [weak self] in self?.m() }
    deinit { use { m() } }
}
struct Value {
    var x = 1
    func m() {}
    func keep(_ f: @escaping () -> Void) {}
    func all() { keep { m(); _ = x } }
}
extension Keeper {
    func task() {
        Task { m(); x += 1 }
        Task.detached { await self.slow() }
        Task.detached { await slow() } // refused: call to method 'slow' in closure requires explicit use of 'self' to make capture semantics explicit
        Task { keep { m() } } // refused: call to method 'm' in closure requires explicit use of 'self' to make capture semantics explicit
    }
    func slow() async {}
}
