// What no mode of Swift lets: who isn't in an actor doesn't get at what is its.
@MainActor final class Model {
    var count = 0
    let name = "model"
    nonisolated let id = 1
    init() {}
    func bump() { count += 1 }
    func wait() async {}
    nonisolated func free() -> Int { id }
    nonisolated func wrong() { bump() } // refused: call to main actor-isolated instance method 'bump()' in a synchronous nonisolated context
}
@MainActor func onMain(_ x: Int) -> Int { x }
@MainActor var shared = 1

actor Bank {
    var money = 0
    let owner = "me"
    init() {}
    func add(_ n: Int) { money += n }
    func give(to other: Bank) async {
        await other.add(money)
        other.add(1) // refused: actor-isolated instance method 'add' cannot be called from outside of the actor
        other.money = 2 // refused: actor-isolated property 'money' can not be mutated on a nonisolated actor instance
        _ = other.owner
    }
    nonisolated func look() -> String { owner }
    nonisolated func see() -> Int { money } // refused: actor-isolated property 'money' can not be referenced from a nonisolated context
    func later() {
        let keep: @Sendable () -> Void = { self.add(1) } // refused: call to actor-isolated instance method 'add' in a synchronous nonisolated context
        keep()
        Task { add(1) }
        Task.detached { await self.add(1) }
        Task.detached { self.add(1) } // refused: actor-isolated instance method 'add' cannot be called from outside of the actor
        _ = [1, 2].map { $0 + money }
    }
}

func plain(model: Model, bank: Bank) {
    model.bump() // refused: call to main actor-isolated instance method 'bump()' in a synchronous nonisolated context
    _ = model.count // refused: main actor-isolated property 'count' can not be referenced from a nonisolated context
    model.count = 1 // refused: main actor-isolated property 'count' can not be mutated from a nonisolated context
    _ = onMain(1) // refused: call to main actor-isolated global function 'onMain' in a synchronous nonisolated context
    shared += 1 // refused: main actor-isolated var 'shared' can not be mutated from a nonisolated context
    _ = model.name + bank.owner
    _ = model.free()
    _ = bank.money // refused: actor-isolated property 'money' can not be referenced from a nonisolated context
    let kept = bank.add // refused: actor-isolated instance method 'add' can not be partially applied
    _ = kept
    Task { @MainActor in model.bump(); shared = onMain(2) }
}
func waits(model: Model, bank: Bank) async {
    model.bump() // refused: main actor-isolated instance method 'bump()' cannot be called from outside of the actor
    _ = model.count // refused: main actor-isolated property 'count' cannot be accessed from outside of the actor
    _ = onMain(onMain(1)) // refused: expression is 'async' but is not marked with 'await'
    await model.bump()
    _ = await model.count + bank.money
    async let one = bank.money
    async let two = onMain(3)
    _ = await one + two
    _ = one // refused: expression is 'async' but is not marked with 'await'
    await MainActor.run { model.bump(); shared = 2 }
}
func given(_ bank: isolated Bank, other: Bank) {
    bank.add(1)
    bank.money += 1
    _ = other.money // refused: actor-isolated property 'money' can not be referenced on a nonisolated actor instance
}
@globalActor actor Store { static let shared = Store(); init() {} }
@Store func inStore() -> Int { 1 }
@Store func stored() { _ = inStore() }
@MainActor func elsewhere() async {
    _ = inStore() // refused: global actor 'Store'-isolated global function 'inStore()' cannot be called from outside of the actor
    _ = await inStore()
    let here = Model()
    here.bump()
}
@MainActor func sync() { _ = inStore() } // refused: call to global actor 'Store'-isolated global function 'inStore()' in a synchronous main actor-isolated context
