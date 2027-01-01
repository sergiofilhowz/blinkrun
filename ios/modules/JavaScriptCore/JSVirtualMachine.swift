import Foundation
import Native

/// One heap, with the contexts that share its values.
open class JSVirtualMachine: NSObject {
    let id: UInt32
    /// Places of values that nobody here has any more: the next request tells the engine.
    var released: [UInt32] = []
    /// What scripts have of the program's, by its number, and the other way. An object stays as long as a script can reach it.
    private var things: [UInt32: AnyObject] = [:]
    private var numbers: [ObjectIdentifier: UInt32] = [:]
    private var last: UInt32 = 0
    private var classes: [ObjectIdentifier: (number: UInt32, object: Opaque, exports: [Export])] = [:]
    /// The calls out of scripts that haven't come back. Only the last one can: who else has an answer waits until it is the last.
    private var calls: [UInt32] = []
    private let line = _Line()
    final class Known { weak var context: JSContext?; init(_ c: JSContext) { context = c } }
    var contexts: [UInt32: Known] = [:]

    public override init!() {
        var wire = Wire()
        wire.byte(Ask.machine.rawValue)
        wire.word(0)
        wire.word(0)
        wire.word(0)
        wire.text(Locale.preferredLanguages.first ?? "en-US")
        wire.text(TimeZone.current.identifier)
        var reply = Reply(_native_script(false, wire.bytes))
        reply.at = 5
        id = reply.word()
        super.init()
    }
    deinit {
        var wire = Wire()
        wire.byte(Ask.end.rawValue)
        wire.word(id)
        _ = _native_script(false, wire.bytes)
    }

    /// On a phone these keep a `JSManagedValue`'s value for as long as a script can reach its owner. Here it has it for as long as it is there.
    open func addManagedReference(_ object: Any!, withOwner owner: Any!) {}
    open func removeManagedReference(_ object: Any!, withOwner owner: Any!) {}

    /// The context that a function runs in, which is another object for it when the program has let go of the first.
    func context(_ number: UInt32) -> JSContext {
        if let there = contexts[number]?.context { return there }
        return JSContext(self, again: number)
    }

    func number(of key: AnyObject, _ thing: AnyObject) -> UInt32 {
        if let known = numbers[ObjectIdentifier(key)] { return known }
        last += 1
        things[last] = thing
        numbers[ObjectIdentifier(key)] = last
        return last
    }
    /// Classes have numbers of their own.
    func number(ofClass type: AnyClass) -> UInt32 {
        if let known = classes[ObjectIdentifier(type)] { return known.number }
        let number = UInt32(classes.count + 1)
        classes[ObjectIdentifier(type)] = (number, Opaque(type), Export.all(of: type))
        return number
    }
    /// A class as an object that scripts can have
    func number(ofObject type: AnyClass) -> UInt32 {
        let object = classes[ObjectIdentifier(type)]!.object
        return number(of: object, object)
    }
    func exports(of type: AnyClass) -> [Export] { classes[ObjectIdentifier(type)]!.exports }
    /// What a script had of ours, as it was.
    func thing(_ number: UInt32) -> Any? {
        switch things[number] {
        case let opaque as Opaque: return opaque.value
        case let function as Function: return function.value
        case let object: return object
        }
    }
    private func forget(_ number: UInt32) {
        guard let thing = things.removeValue(forKey: number) else { return }
        numbers[ObjectIdentifier((thing as? Function)?.identity ?? thing)] = nil
    }

    func begin(_ ask: Ask, _ context: UInt32) -> Wire {
        var wire = Wire()
        wire.bytes.reserveCapacity(64)
        wire.byte(ask.rawValue)
        wire.word(id)
        wire.word(context)
        wire.word(UInt32(released.count))
        for place in released { wire.word(place) }
        released.removeAll(keepingCapacity: true)
        return wire
    }
    /// Asks, and runs the functions of the program that scripts call on the way.
    func answer(_ wire: Wire) -> (kind: Reply.Kind, reply: Reply) {
        var reply = Reply(_native_script(false, wire.bytes))
        while true {
            for _ in 0 ..< reply.word() { forget(reply.word()) }
            let kind = Reply.Kind(rawValue: reply.byte())!
            if kind != .call { return (kind, reply) }
            let fiber = reply.word()
            calls.append(fiber)
            var back = Wire()
            back.word(id)
            back.word(fiber)
            let context = context(reply.word())
            context.run(things[reply.word()] as! Function, things[reply.word()], &reply, &back)
            while calls.last != fiber { line.wait() }
            calls.removeLast()
            line.callAll()
            reply = Reply(_native_script(true, back.bytes))
        }
    }
    func letGo(_ place: UInt32) {
        released.append(place)
        // Who never asks again would keep them all.
        if released.count >= 4096 { _ = answer(begin(.nothing, 0)) }
    }
}

/// A value that doesn't keep its context, for what a script has itself: a `JSValue` there would keep all of it for ever.
open class JSManagedValue: NSObject {
    private weak var context: JSContext?
    private weak var machine: JSVirtualMachine?
    private let kind: UInt8, number: Double, place: UInt32

    public init!(value: JSValue!) {
        let own = value.flatMap { $0.again() }
        context = value?.context
        machine = value?.context.virtualMachine
        (kind, number, place) = (own?.kind ?? Tag.undefined, own?.number ?? 0, own?.place ?? 0)
        own?.isLent = true
        super.init()
    }
    public convenience init!(value: JSValue!, andOwner owner: Any!) { self.init(value: value) }
    deinit { if kind >= Tag.held { machine?.letGo(place) } }

    /// Nil once the context is gone.
    open var value: JSValue! {
        guard let context else { return nil }
        let one = JSValue(context, kind, number: number, place: place)
        one.isLent = true
        return one.again()
    }
}
