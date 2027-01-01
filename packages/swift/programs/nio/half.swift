// Who has nothing more to say still hears the other side.
import NIOCore
import NIOPosix

final class Sums: ChannelInboundHandler {
    typealias InboundIn = ByteBuffer
    var sum = 0
    func channelRead(context: ChannelHandlerContext, data: NIOAny) { for b in self.unwrapInboundIn(data).readableBytesView { sum += Int(b) } }
    func userInboundEventTriggered(context: ChannelHandlerContext, event: Any) {
        guard let e = event as? ChannelEvent, e == .inputClosed else { return context.fireUserInboundEventTriggered(event) }
        // Later, so that the other side has the time to find out that it can't write.
        let channel = context.channel, text = "sum \(sum)"
        context.eventLoop.scheduleTask(in: .milliseconds(150)) {
            channel.writeAndFlush(channel.allocator.buffer(string: text), promise: nil)
            channel.close(promise: nil)
        }
    }
}
final class Log: ChannelInboundHandler {
    typealias InboundIn = ByteBuffer
    var log: [String] = [], text = ""
    let done: EventLoopPromise<[String]>
    init(_ done: EventLoopPromise<[String]>) { self.done = done }
    func channelRead(context: ChannelHandlerContext, data: NIOAny) { let b = self.unwrapInboundIn(data); text += b.getString(at: b.readerIndex, length: b.readableBytes) ?? "?" }
    func userInboundEventTriggered(context: ChannelHandlerContext, event: Any) { log.append("\(event)") }
    func channelInactive(context: ChannelHandlerContext) { log.append("inactive"); done.succeed([text] + log) }
    func errorCaught(context: ChannelHandlerContext, error: any Error) { log.append("\(error)") }
}
let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
let server = try ServerBootstrap(group: group)
    .childChannelOption(ChannelOptions.allowRemoteHalfClosure, value: true)
    .childChannelInitializer { ch in ch.eventLoop.makeCompletedFuture { try ch.pipeline.syncOperations.addHandler(Sums()) } }
    .bind(host: "127.0.0.1", port: 0).wait()
for remote in [true, false] {
    let done = group.next().makePromise(of: [String].self)
    let c = try ClientBootstrap(group: group)
        .channelOption(ChannelOptions.allowRemoteHalfClosure, value: remote)
        .channelInitializer { ch in ch.eventLoop.makeCompletedFuture { try ch.pipeline.syncOperations.addHandler(Log(done)) } }
        .connect(to: server.localAddress!).wait()
    try c.writeAndFlush(c.allocator.buffer(bytes: [1, 2, 3, 4])).wait()
    try c.writeAndFlush(c.allocator.buffer(bytes: [90])).wait()
    try c.close(mode: .output).wait()
    do { try c.writeAndFlush(c.allocator.buffer(bytes: [1])).wait(); print("written?") } catch { print("after:", error) }
    if remote {
        // It is open until this side closes it.
        print("open", c.isActive)
        try c.eventLoop.scheduleTask(in: .milliseconds(400)) {}.futureResult.wait()
        print("open", c.isActive)
        try? c.close().wait()
    }
    print(try done.futureResult.wait())
}
try server.close().wait()
try group.syncShutdownGracefully()
print("over")
