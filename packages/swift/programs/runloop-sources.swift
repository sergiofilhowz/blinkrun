import Foundation

final class Served { var done: [String] = [] }

func name(_ mode: CFRunLoopMode?) -> String { mode == .commonModes ? "common" : mode == .defaultMode ? "default" : "another" }

func serve() {
    let work = Served()
    var context = CFRunLoopSourceContext()
    context.info = Unmanaged.passUnretained(work).toOpaque()
    context.perform = { Unmanaged<Served>.fromOpaque($0!).takeUnretainedValue().done.append("performed") }
    context.schedule = { info, loop, mode in Unmanaged<Served>.fromOpaque(info!).takeUnretainedValue().done.append("added to \(name(mode))") }
    context.cancel = { info, loop, mode in Unmanaged<Served>.fromOpaque(info!).takeUnretainedValue().done.append("removed from \(name(mode))") }
    let loop = CFRunLoopGetCurrent()!, source = CFRunLoopSourceCreate(nil, 0, &context)!
    print(CFRunLoopContainsSource(loop, source, .defaultMode), CFRunLoopSourceIsValid(source))
    CFRunLoopAddSource(loop, source, .defaultMode)
    print(CFRunLoopContainsSource(loop, source, .defaultMode))
    print(CFRunLoopRunInMode(.defaultMode, 0, true) == .timedOut, work.done)
    CFRunLoopSourceSignal(source)
    print(CFRunLoopRunInMode(.defaultMode, 1, true) == .handledSource, work.done)
    // What is told from another thread ends the wait.
    Thread.detachNewThread {
        Thread.sleep(forTimeInterval: 0.02)
        CFRunLoopSourceSignal(source)
        CFRunLoopWakeUp(loop)
    }
    print(CFRunLoopRunInMode(.defaultMode, 5, true) == .handledSource, work.done.count)
    CFRunLoopRemoveSource(loop, source, .defaultMode)
    print(CFRunLoopContainsSource(loop, source, .defaultMode), work.done.last!)
    CFRunLoopAddSource(loop, source, .defaultMode)
    CFRunLoopSourceInvalidate(source)
    print(CFRunLoopSourceIsValid(source), CFRunLoopContainsSource(loop, source, .defaultMode), work.done.count, work.done.last!)
}

// On a thread of its own, whose loop has nothing else
func serveApart() {
    let finished = DispatchSemaphore(value: 0)
    Thread.detachNewThread { serve(); finished.signal() }
    finished.wait()
}
serveApart()
