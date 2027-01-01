@_exported import Foundation
import Native

/// A global object and what scripts have made of it.
open class JSContext: NSObject {
    public private(set) var virtualMachine: JSVirtualMachine!
    let number: UInt32
    /// The classes of the program that scripts in here have met.
    private var classes: Set<UInt32> = []

    /// What was thrown last and nobody caught. It stays until somebody sets it to nil.
    open var exception: JSValue!
    /// Gets what a script throws. The one that is there first puts it in `exception`; who sets another has to do that too.
    open var exceptionHandler: ((JSContext?, JSValue?) -> Void)! = { context, exception in context?.exception = exception }
    open var name: String!
    open var isInspectable = false

    // Not NSObject's `init()`, which can't fail as this one says it may.
    public convenience init!(nothing: Void = ()) { self.init(virtualMachine: JSVirtualMachine()) }
    public init!(virtualMachine machine: JSVirtualMachine!) {
        let machine: JSVirtualMachine = machine ?? JSVirtualMachine()!
        var (_, reply) = machine.answer(machine.begin(.context, 0))
        virtualMachine = machine
        number = reply.word()
        super.init()
        machine.contexts[number] = .init(self)
    }
    /// One more object for a context whose first one is gone, for a function of it that still runs.
    init(_ machine: JSVirtualMachine, again number: UInt32) {
        virtualMachine = machine
        self.number = number
        super.init()
        machine.contexts[number] = .init(self)
        _ = machine.answer(machine.begin(.contextAgain, number))
    }
    deinit { _ = virtualMachine.answer(virtualMachine.begin(.endContext, number)) }

    /// Runs a script; nothing of it, or `undefined`, when it threw.
    @discardableResult open func evaluateScript(_ script: String!) -> JSValue! { evaluateScript(script, withSourceURL: nil) }
    @discardableResult open func evaluateScript(_ script: String!, withSourceURL url: URL!) -> JSValue! {
        ask(.run) { wire in
            wire.text(script ?? "")
            wire.text(url?.absoluteString ?? "")
            wire.word(1)
        }
    }
    open var globalObject: JSValue! { ask(.keep) { $0.byte(Tag.global) } }

    open func objectForKeyedSubscript(_ key: Any!) -> JSValue! { globalObject.objectForKeyedSubscript(key) }
    open func setObject(_ object: Any!, forKeyedSubscript key: (any NSCopying & NSObjectProtocol)!) { globalObject.setObject(object, forKeyedSubscript: key) }

    // ---- what runs ----

    /// Functions of the program that scripts are in, on whichever stack.
    private struct Call { let context: JSContext, stack: Int }
    private static var calls: [Call] = []
    private static var top: JSContext? {
        let stack = _stackSerial()
        return calls.last { $0.stack == stack }?.context
    }
    /// The context of the script that has called this function; nil outside of one. So are the three below.
    open class func current() -> JSContext! { top }
    open class func currentThis() -> JSValue! { called()?.this }
    open class func currentCallee() -> JSValue! { called()?.callee }
    open class func currentArguments() -> [Any]! { called()?.arguments }
    private class func called() -> (this: JSValue, callee: JSValue, arguments: [JSValue])? {
        guard let context = top else { return nil }
        var (kind, reply) = context.virtualMachine.answer(context.virtualMachine.begin(.called, context.number))
        guard kind == .data else { return nil }
        let this = reply.value(context), callee = reply.value(context)
        return (this, callee, (0 ..< reply.word()).map { _ in reply.value(context) })
    }

    /// Calls a function of the program for a script: its arguments are in `reply`, and what it gives goes to `back`.
    func run(_ function: Function, _ this: AnyObject?, _ reply: inout Reply, _ back: inout Wire) {
        let before = exception
        exception = nil
        JSContext.calls.append(Call(context: self, stack: _stackSerial()))
        let result = function.call(&reply, self, this)
        let mine = JSContext.calls.lastIndex { $0.context === self }!
        JSContext.calls.remove(at: mine)
        if let thrown = exception {
            back.byte(1)
            back.held(thrown, self)
        } else if case .failure(let wrong) = result {
            back.byte(1)
            back.byte(Tag.error)
            back.text(wrong.text)
        } else if case .success(let value) = result {
            back.byte(0)
            back.value(value, self)
        }
        exception = before
    }

    // ---- asking ----

    func number(of type: AnyClass) -> (UInt32, known: Bool) {
        let number = virtualMachine.number(ofClass: type)
        return (number, !classes.insert(number).inserted)
    }
    /// Asks something. What was thrown goes to the handler, and then there is no answer.
    func data(_ what: Ask, _ fill: (inout Wire) -> Void) -> Reply? {
        var wire = virtualMachine.begin(what, number)
        fill(&wire)
        var (kind, reply) = virtualMachine.answer(wire)
        if kind == .threw {
            exceptionHandler(self, reply.value(self))
            return nil
        }
        return kind == .nothing ? nil : reply
    }
    /// The same for what answers with a value: `undefined` when something was thrown.
    func ask(_ what: Ask, _ fill: (inout Wire) -> Void) -> JSValue {
        guard var reply = data(what, fill) else { return JSValue(self, Tag.undefined) }
        return reply.value(self)
    }
}
