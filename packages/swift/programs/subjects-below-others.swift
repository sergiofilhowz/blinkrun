import Combine

// A subject that hears another asks it for something only once somebody wants something of itself.
func late() {
    let first = CurrentValueSubject<String, Never>("first"), second = PassthroughSubject<String, Never>()
    let joined = first.handleEvents(receiveRequest: { print("asked for", $0) }).subscribe(second)
    print("joined")
    let heard = second.sink { print("heard", $0) }
    first.send("next")
    withExtendedLifetime((joined, heard)) {}
}

final class Source: Publisher {
    typealias Output = Int
    typealias Failure = Never
    let subject = PassthroughSubject<Int, Never>()
    func receive<S: Subscriber>(subscriber: S) where S.Input == Int, S.Failure == Never { subject.receive(subscriber: subscriber) }
    deinit { Swift.print("the source goes") }
}

// What tells of events doesn't keep the publisher that is above it.
func told() {
    var source: Source? = Source()
    let subject = source!.subject
    let heard = source!.handleEvents(receiveOutput: { print("output", $0) }, receiveCancel: { print("cancelled") }).sink { print("heard", $0) }
    source = nil
    print("without a source")
    subject.send(1)
    heard.cancel()
}

func subjects() { late(); told() }
subjects()
