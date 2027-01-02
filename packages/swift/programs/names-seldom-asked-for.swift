// Names that packages ask for here and there: timers and numbers of Core Foundation, what goes through any collection,
// who owns a slice, a parser of ASCII, and who hears of what is printed.
import Foundation

print(NSString.localizedStringWithFormat("%d of %@", 1234, "them"))
var keys = NSFastEnumerationIterator(["a": 1] as NSDictionary), things = NSFastEnumerationIterator([1, "b"] as NSArray)
print(keys.next() ?? "-", keys.next() ?? "-", things.next() ?? "-", things.next() ?? "-", things.next() ?? "-")
let lisbon = NSTimeZone(name: "Europe/Lisbon")!, summer = Date(timeIntervalSince1970: 1_720_000_000), winter = Date(timeIntervalSince1970: 1_735_000_000)
print(lisbon.daylightSavingTimeOffset(for: summer), lisbon.daylightSavingTimeOffset(for: winter), lisbon.isDaylightSavingTime(for: summer), lisbon.nextDaylightSavingTimeTransition(after: winter)!.timeIntervalSince1970)

// A timer of Core Foundation's rings in the loop that it was added to, and is a Timer.
var rung = 0
let timer = CFRunLoopTimerCreateWithHandler(kCFAllocatorDefault, CFAbsoluteTimeGetCurrent(), 0.001, 0, 0) { t in
    rung += 1
    if rung == 3 { CFRunLoopTimerInvalidate(t) }
}!
CFRunLoopTimerSetTolerance(timer, 0.5)
CFRunLoopAddTimer(CFRunLoopGetCurrent(), timer, .defaultMode)
print(CFRunLoopTimerGetTolerance(timer) > 0, CFRunLoopTimerDoesRepeat(timer), CFRunLoopContainsTimer(CFRunLoopGetCurrent(), timer, .defaultMode), CFRunLoopTimerIsValid(timer))
while CFRunLoopTimerIsValid(timer) { _ = CFRunLoopRunInMode(.defaultMode, 0.05, false) }
print(rung, CFRunLoopContainsTimer(CFRunLoopGetCurrent(), timer, .defaultMode))

print(CFNumberGetType(1 as NSNumber).rawValue, CFNumberGetType(1.5 as NSNumber).rawValue, CFNumberGetType(true as NSNumber).rawValue, CFNumberIsFloatType(kCFNumberNaN), kCFNumberPositiveInfinity.doubleValue, kCFNumberNegativeInfinity.doubleValue)
print(CFErrorGetCode(CFErrorCreate(nil, "a.b" as CFString, 3, nil)), kCFBundleVersionKey as String)

var ascii = Unicode.ASCII.Parser(), bytes = [104, 200, 105].makeIterator() as IndexingIterator<[UInt8]>
loop: while true {
    switch ascii.parseScalar(from: &bytes) {
    case .valid(let x): print(Unicode.ASCII.decode(x), terminator: " ")
    case .error(let n): print("error of \(n)", terminator: " ")
    case .emptyInput: print("end"); break loop
    }
}
let whole = ["a", "b", "c"], slice = whole[1...]
print(slice._owner != nil, unsafeBitCast(slice._owner!, to: [String].self))

final class Kept { deinit { print("gone") } }
autoreleasepool { _ = Unmanaged.passRetained(Kept()).autorelease(); print("still here") }

nonisolated(unsafe) var heard: [String] = []
_playgroundPrintHook = { heard.append($0) }
print("one", 2, separator: "-")
debugPrint("x")
_playgroundPrintHook = nil
print(heard)
