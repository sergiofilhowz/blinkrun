import CoreFoundation
import Darwin
import Foundation

/// What the glass and a keyboard with a wire tell an app, as IOKit has it. An app's own tests make these to have a finger or a key go all the way that the
/// system's go, and ask for the functions by name, as no header has them: `dlsym(dlopen(".../IOKit"), "IOHIDEventCreateKeyboardEvent")`.
final class HardEvent: NSObject {
    enum Kind { case key, hand, finger }
    let kind: Kind, time: UInt64
    /// Of a key: which one. Of a finger: whose it is, as long as it is down.
    let code: UInt32
    /// Whether the key is down, or the finger on the glass
    let isDown: Bool
    /// Of a finger: what is new of it, 1 and 2 that it comes or goes and 4 that it is elsewhere
    let news: UInt32, at: CGPoint, radius: Double?
    var fingers: [HardEvent] = [], window: UInt32 = 0
    init(_ kind: Kind, _ time: UInt64, _ code: UInt32, _ isDown: Bool, _ news: UInt32 = 0, _ at: CGPoint = .zero, _ radius: Double? = nil) {
        (self.kind, self.time, self.code, self.isDown, self.news, self.at, self.radius) = (kind, time, code, isDown, news, at, radius)
    }
    private typealias Made = Unmanaged<AnyObject>?
    private typealias Key = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt8, UInt32) -> Made
    private typealias Hand = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt32, UInt32, UInt32, Double, Double, Double, Double, Double, UInt8, UInt8, UInt32) -> Made
    private typealias One = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt32, Double, Double, Double, Double, Double, UInt8, UInt8, UInt32) -> Made
    private typealias Sized = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt32, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, UInt8, UInt8, UInt32) -> Made
    /// A function of one of the two libraries, or nil as it would be for one that is in neither.
    static func function(_ name: String) -> UnsafeMutableRawPointer? {
        func at<F>(_ f: F) -> UnsafeMutableRawPointer { unsafeBitCast(f, to: UnsafeMutableRawPointer.self) }
        switch name {
        case "IOHIDEventCreateKeyboardEvent": let f: Key = { _, t, page, code, down, _ in Unmanaged.passRetained(HardEvent(.key, t, page == 7 ? code : 0, down != 0)) }; return at(f)
        case "IOHIDEventCreateDigitizerEvent": let f: Hand = { _, t, _, _, id, news, _, x, y, _, _, _, _, on, _ in Unmanaged.passRetained(HardEvent(.hand, t, id, on != 0, news, CGPoint(x: x, y: y))) }; return at(f)
        case "IOHIDEventCreateDigitizerFingerEvent": let f: One = { _, t, _, id, news, x, y, _, _, _, _, on, _ in Unmanaged.passRetained(HardEvent(.finger, t, id, on != 0, news, CGPoint(x: x, y: y))) }; return at(f)
        case "IOHIDEventCreateDigitizerFingerEventWithQuality":
            let f: Sized = { _, t, _, id, news, x, y, _, _, _, _, wide, _, _, _, _, on, _ in Unmanaged.passRetained(HardEvent(.finger, t, id, on != 0, news, CGPoint(x: x, y: y), wide)) }
            return at(f)
        case "IOHIDEventAppendEvent": let f: @convention(c) (AnyObject, AnyObject, UInt32) -> Void = { hand, one, _ in if let one = one as? HardEvent { (hand as? HardEvent)?.fingers.append(one) } }; return at(f)
        // Who sent it, and whether the glass is the screen's own: it is, whoever did.
        case "IOHIDEventSetIntegerValue": let f: @convention(c) (AnyObject, UInt32, Int) -> Void = { _, _, _ in }; return at(f)
        case "IOHIDEventSetSenderID": let f: @convention(c) (AnyObject, UInt64) -> Void = { _, _ in }; return at(f)
        case "BKSHIDEventSetDigitizerInfo": let f: @convention(c) (AnyObject, UInt32, UInt8, UInt8, CFString?, Double, Float) -> Void = { e, window, _, _, _, _, _ in (e as? HardEvent)?.window = window }; return at(f)
        default: return nil
        }
    }
}

/// Where those go on to: the finger to the window that it says, the key to who has the keyboard.
@MainActor private enum Hard {
    static var fingers: [UInt32: Finger] = [:], keys: [UInt32: UIPress] = [:]
    /// The last finger that came down, for the one after it to be its second tap
    static var last: (at: CGPoint, time: TimeInterval, taps: Int, window: UInt32)?
    static let holds: [UInt32: UIKeyModifierFlags] = [0xE0: .control, 0xE1: .shift, 0xE2: .alternate, 0xE3: .command, 0xE4: .control, 0xE5: .shift, 0xE6: .alternate, 0xE7: .command]
    static var held: UIKeyModifierFlags { keys.keys.reduce(into: []) { $0.formUnion(holds[$1] ?? []) } }
    static func seconds(_ ticks: UInt64) -> TimeInterval {
        var tick = mach_timebase_info_data_t()
        mach_timebase_info(&tick)
        return ProcessInfo.processInfo.systemUptime - (Double(mach_absolute_time()) - Double(ticks)) * Double(tick.numer) / Double(tick.denom) / 1e9
    }
    static func come(_ e: HardEvent) {
        let time = seconds(e.time)
        if e.kind == .key { key(e.code, e.isDown, time); return }
        // A finger that is down stays with the window that it came down on, and lifts from it also when that is hidden.
        let window = UIWindow.seen.first { $0.contextId == e.window }
        var (down, moved, up): ([Finger], [(Finger, CGPoint)], [(Finger, CGPoint)]) = ([], [], [])
        for f in e.kind == .finger ? [e] : e.fingers {
            if let old = fingers[f.code] {
                if !f.isDown { if f.news != 0 { fingers[f.code] = nil; up.append((old, f.at)) } } else if f.news & 4 != 0 { moved.append((old, f.at)) }
            } else if f.isDown, f.news != 0, let window {
                let again = last.map { $0.window == e.window && time - $0.time < 0.35 && hypot($0.at.x - f.at.x, $0.at.y - f.at.y) < 45 } ?? false
                let taps = again ? last!.taps + 1 : 1
                last = (f.at, time, taps, e.window)
                let new = Finger(f.at, in: window, taps: taps, straight: true)
                new.wide = f.radius.map { CGFloat($0) }
                fingers[f.code] = new
                down.append(new)
            }
        }
        if !down.isEmpty { Finger.down(down, at: time) }
        if !moved.isEmpty { Finger.move(moved, at: time) }
        if !up.isEmpty { Finger.up(up, at: time) }
    }
    /// What an American keyboard writes with a key, and with the one for large letters held
    private static let signs: [UInt32: (String, String)] = [0x2C: (" ", " "), 0x2D: ("-", "_"), 0x2E: ("=", "+"), 0x2F: ("[", "{"), 0x30: ("]", "}"), 0x31: ("\\", "|"), 0x33: (";", ":"), 0x34: ("'", "\""), 0x35: ("`", "~"), 0x36: (",", "<"), 0x37: (".", ">"), 0x38: ("/", "?")]
    private static func letters(_ code: UInt32) -> (String, String) {
        switch code {
        case 0x04...0x1D: let c = String(UnicodeScalar(UInt8(code - 4 + 97))); return (c, c.uppercased())
        case 0x1E...0x27: let i = Int(code - 0x1E); return (String(Array("1234567890")[i]), String(Array("!@#$%^&*()")[i]))
        default: return signs[code] ?? ("", "")
        }
    }
    static func key(_ code: UInt32, _ isDown: Bool, _ time: TimeInterval) {
        guard isDown != (keys[code] != nil), let w = UIWindow.seen.last(where: { $0.holder != nil }) ?? UIApplication.shared.keyWindow else { return }
        let p = keys[code] ?? UIPress()
        if isDown {
            keys[code] = p
            let all = letters(code), held = held
            p.at = w.holder ?? w
            p.own = UIKey(keyCode: UIKeyboardHIDUsage(rawValue: Int(code)), characters: held.contains(.shift) ? all.1 : all.0, charactersIgnoringModifiers: all.0, modifierFlags: held)
        } else { keys[code] = nil }
        (p.step, p.time) = (isDown ? .began : .ended, time)
        let e = UIPressesEvent()
        e.presses = [p]
        w.sendEvent(e)
    }
}
extension UIApplication {
    /// One of them comes in, and is heard of when the app has done what it is at.
    @objc(_enqueueHIDEvent:) func comesIn(_ e: AnyObject) { guard let e = e as? HardEvent else { return }; DispatchQueue.main.async { Hard.come(e) } }
}
extension UIWindow {
    private static var ids: [ObjectIdentifier: (WeakWindow, UInt32)] = [:], count: UInt32 = 0
    private final class WeakWindow { weak var it: UIWindow?; init(_ w: UIWindow) { it = w } }
    /// What the glass calls this window by
    @objc(_contextId) var contextId: UInt32 {
        if let known = Self.ids[ObjectIdentifier(self)], known.0.it === self { return known.1 }
        Self.ids = Self.ids.filter { $0.value.0.it != nil }
        Self.count += 1
        Self.ids[ObjectIdentifier(self)] = (WeakWindow(self), Self.count)
        return Self.count
    }
}
