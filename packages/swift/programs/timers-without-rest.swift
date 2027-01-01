import Dispatch
import Foundation

let timerQueue = DispatchQueue(label: "timers"), rung = DispatchSemaphore(value: 0)

// Without any time between: the handler runs as soon as the queue lets it, and the queue serves others too.
func often() {
    let timer = DispatchSource.makeTimerSource(queue: timerQueue)
    var times = 0
    timer.schedule(deadline: .now(), repeating: .seconds(0))
    timer.setEventHandler { times += 1; if times == 10 { timer.cancel() } }
    timer.setCancelHandler { rung.signal() }
    timer.resume()
    print(rung.wait(timeout: .now() + 5) == .success, times)
}

// What comes while the queue is busy is told of at once.
func busy() {
    let timer = DispatchSource.makeTimerSource(queue: timerQueue)
    var told: [UInt] = []
    timer.setEventHandler { [unowned timer] in told.append(timer.data); if told.count == 1 { rung.signal() } }
    timer.schedule(deadline: .now() + 0.01, repeating: 0.01)
    timerQueue.async { Thread.sleep(forTimeInterval: 0.055) }
    timer.resume()
    rung.wait()
    timerQueue.sync { timer.cancel(); print(told[0] >= 4) }
}

// Set again while it's suspended
func later() {
    let timer = DispatchSource.makeTimerSource(queue: timerQueue)
    timer.setEventHandler { print("rings"); rung.signal() }
    timer.schedule(deadline: .distantFuture)
    timer.resume()
    timer.suspend()
    timer.schedule(deadline: .now() + 0.01)
    print(rung.wait(timeout: .now() + 0.05) == .timedOut)
    timer.resume()
    rung.wait()
}

func timers() { often(); busy(); later() }
timers()
