// Who sleeps is woken in time, whatever another task works at: here mostly what the library does.
func work(_ ms: Double) -> Int {
    let c = ContinuousClock(), t = c.now
    var n = 0
    while c.now - t < .milliseconds(ms), !Task.isCancelled {
        var a: [String] = []
        for i in 0..<200 { a.append("line \(i)") }
        n += a.joined(separator: "\n").count
    }
    return n
}
/// How many milliseconds later than it asked for, twelve times together
func late() async -> Double {
    var sum = 0.0
    for _ in 0..<12 {
        let t = Task.detached { work(60) }, c = ContinuousClock(), from = c.now
        try? await Task.sleep(for: .milliseconds(10))
        sum += (c.now - from) / .milliseconds(1) - 10
        t.cancel()
        _ = await t.value
    }
    return sum
}
var least = Double.infinity
for _ in 0..<4 where least >= 60 { least = min(least, await late()) }
print(least < 60 ? "in time" : "late by \(least)")
