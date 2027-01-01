import Foundation
import Native

// What goes to the engine and what comes back, in bytes: packages/jscore is the other side, and says what each request takes.

/// What can be asked for.
enum Ask: UInt8 {
    case machine = 1, end, context, endContext, run, get, set, delete, has, call, new, invoke, text, number, tree, list, record, keep, regexp, error
    case promise, symbol, bigint, compare, what, called, nothing, whole, order, contextAgain
}

struct Wire {
    var bytes: [UInt8] = []

    mutating func byte(_ x: UInt8) { bytes.append(x) }
    mutating func word(_ x: UInt32) {
        bytes.append(UInt8(truncatingIfNeeded: x))
        bytes.append(UInt8(truncatingIfNeeded: x >> 8))
        bytes.append(UInt8(truncatingIfNeeded: x >> 16))
        bytes.append(UInt8(truncatingIfNeeded: x >> 24))
    }
    mutating func real(_ x: Double) {
        let bits = x.bitPattern
        word(UInt32(truncatingIfNeeded: bits))
        word(UInt32(truncatingIfNeeded: bits >> 32))
    }
    mutating func text(_ s: String) {
        word(UInt32(s.utf8.count))
        bytes.append(contentsOf: s.utf8)
    }
    mutating func name(_ s: String) { byte(Tag.text); text(s) }

    /// A value of the program as JavaScript sees it.
    mutating func value(_ value: Any?, _ context: JSContext) {
        guard let value = value.flat else { return byte(Tag.undefined) }
        switch value {
        case let v as JSValue: self.held(v, context)
        // Before all that a number of Apple's can be cast to
        case let v as NSObject: object(v, context)
        case let v as String: name(v)
        case let v as Bool: byte(v ? Tag.yes : Tag.no)
        case let v as Int: number(Double(v))
        case let v as Double: number(v)
        case let v as any FixedWidthInteger: number(Int64(exactly: v).map { Double($0) } ?? Double(UInt64(truncatingIfNeeded: v)))
        case let v as Float: number(Double(v))
        case let v as CGFloat: number(Double(v))
        case let v as [Any]: list(v, context)
        case let v as [AnyHashable: Any]: record(v, context)
        case let v as Date: byte(Tag.date); real(v.timeIntervalSince1970 * 1000)
        default:
            if let function = Function.of(value) { return self.function(function, context) }
            if let type = value as? AnyClass {
                byte(Tag.type)
                self.class(type, context)
                return word(context.virtualMachine.number(ofObject: type))
            }
            let object = value as AnyObject
            // What Apple has a class for goes as that; the rest is an object that says nothing of itself.
            if let object = object as? NSObject, String(describing: type(of: object)) != "SwiftValue" { return self.object(object, context) }
            thing(Opaque(value), context)
        }
    }
    private mutating func object(_ v: NSObject, _ context: JSContext) {
        switch v {
        case let v as NSNumber:
            if CFGetTypeID(v) == CFBooleanGetTypeID() { byte(v.boolValue ? Tag.yes : Tag.no) } else { number(v.doubleValue) }
        case is NSNull: byte(Tag.null)
        case let v as NSString: name(v as String)
        case let v as NSDate: byte(Tag.date); real(v.timeIntervalSince1970 * 1000)
        case let v as NSArray: list(v as! [Any], context)
        case let v as NSDictionary: record(v as! [AnyHashable: Any], context)
        case let v as JSManagedValue: value(v.value, context)
        case let v as JSContext: value(v.globalObject, context)
        default: thing(v, context)
        }
    }
    mutating func number(_ x: Double) { byte(Tag.number); real(x) }
    mutating func list(_ all: [Any], _ context: JSContext) {
        byte(Tag.list)
        word(UInt32(all.count))
        for one in all { value(one, context) }
    }
    private mutating func record(_ all: [AnyHashable: Any], _ context: JSContext) {
        // A key that is no text has no name to be a property by.
        let named = all.compactMap { key, value in ((key.base as? String) ?? (key.base as? NSString) as String?).map { ($0, value) } }
        byte(Tag.record)
        word(UInt32(named.count))
        for (key, one) in named { text(key); value(one, context) }
    }
    mutating func held(_ v: JSValue, _ context: JSContext) {
        if v.context.virtualMachine !== context.virtualMachine { fatalError("Cannot pass values between JSVirtualMachines") }
        byte(min(v.kind, Tag.held))
        if v.kind == Tag.number { real(v.number) } else if v.kind >= Tag.held { word(v.place) }
    }
    private mutating func function(_ f: Function, _ context: JSContext) {
        byte(Tag.function)
        called(f, context)
    }
    private mutating func called(_ f: Function, _ context: JSContext) {
        word(context.virtualMachine.number(of: f.identity, f))
        byte(UInt8(f.kinds.count))
        bytes.append(contentsOf: f.kinds)
    }
    private mutating func thing(_ object: AnyObject, _ context: JSContext) {
        byte(Tag.thing)
        word(context.virtualMachine.number(of: object, object))
        self.class(object is Opaque ? NSObject.self : type(of: object), context)
    }
    /// A class by its number, and the first time in a context by its name and the classes above it too.
    private mutating func `class`(_ type: AnyClass?, _ context: JSContext) {
        guard let type else { return word(0) }
        let (number, known) = context.number(of: type)
        word(number)
        byte(known ? 0 : 1)
        if known { return }
        text(NSStringFromClass(type))
        word(context.virtualMachine.number(ofObject: type))
        self.class(type == NSObject.self ? nil : _native_superclass(type), context)
        let exports = context.virtualMachine.exports(of: type)
        word(UInt32(exports.count))
        for one in exports {
            byte(one.kind.rawValue)
            text(one.name)
            for f in one.functions { called(f, context) }
        }
    }
}

/// Values on their way; `packages/jscore/src/values.kova` has the same list.
enum Tag {
    static let undefined: UInt8 = 0, null: UInt8 = 1, no: UInt8 = 2, yes: UInt8 = 3, number: UInt8 = 4
    // What the engine keeps for us, by a number: a string, a symbol, a BigInt, an object. Back to it all go as `held`.
    static let string: UInt8 = 5, symbol: UInt8 = 6, bigint: UInt8 = 7, object: UInt8 = 8, held: UInt8 = 5
    static let text: UInt8 = 9, date: UInt8 = 10, list: UInt8 = 11, record: UInt8 = 12, thing: UInt8 = 13, function: UInt8 = 14, error: UInt8 = 15, global: UInt8 = 16, type: UInt8 = 17
}

/// A value that Apple has no class for: scripts can hold it and give it back.
final class Opaque {
    let value: Any
    init(_ value: Any) { self.value = value }
}

struct Reply {
    enum Kind: UInt8 { case value, threw, call, nothing, data }
    var bytes: [UInt8]
    var at = 0
    init(_ bytes: [UInt8]) { self.bytes = bytes }

    mutating func byte() -> UInt8 { at += 1; return bytes[at - 1] }
    mutating func word() -> UInt32 {
        at += 4
        return UInt32(bytes[at - 4]) | UInt32(bytes[at - 3]) << 8 | UInt32(bytes[at - 2]) << 16 | UInt32(bytes[at - 1]) << 24
    }
    mutating func long() -> UInt64 {
        let low = word()
        return UInt64(low) | UInt64(word()) << 32
    }
    mutating func real() -> Double { Double(bitPattern: long()) }
    mutating func text() -> String {
        let count = Int(word())
        at += count
        return String(decoding: bytes[at - count ..< at], as: UTF8.self)
    }
    mutating func value(_ context: JSContext) -> JSValue {
        let kind = byte()
        if kind == Tag.number { return JSValue(context, kind, number: real()) }
        return JSValue(context, kind, place: kind >= Tag.held ? word() : 0)
    }

    /// What `toObject` gives, which the engine has written out. Nil: `undefined` has no object.
    mutating func tree(_ machine: JSVirtualMachine) -> Any? {
        var seen: [AnyObject] = []
        return tree(machine, &seen)
    }
    private mutating func tree(_ machine: JSVirtualMachine, _ seen: inout [AnyObject]) -> Any? {
        switch byte() {
        case 1: return NSNull()
        case 2: return NSNumber(value: false)
        case 3: return NSNumber(value: true)
        case 4: return NSNumber(value: real())
        case 5: return text()
        case 6: return NSDate(timeIntervalSince1970: real() / 1000)
        case 7:
            let out = NSMutableArray(), count = word()
            seen.append(out)
            for _ in 0 ..< count { out.add(tree(machine, &seen) ?? NSNull()) }
            return out
        case 8:
            let out = NSMutableDictionary(), count = word()
            seen.append(out)
            for _ in 0 ..< count { let key = text(); if let one = tree(machine, &seen) { out[key] = one } }
            return out
        case 9: return machine.thing(word())
        case 10: return seen[Int(word())]
        default: return nil
        }
    }
}
