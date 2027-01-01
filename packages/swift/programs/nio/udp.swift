// Datagrams by swift-nio, one at a time and many at once.
import NIOCore
import NIOPosix

final class Shout: ChannelInboundHandler, Sendable {
    typealias InboundIn = AddressedEnvelope<ByteBuffer>
    typealias OutboundOut = AddressedEnvelope<ByteBuffer>
    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let e = self.unwrapInboundIn(data), text = e.data.getString(at: e.data.readerIndex, length: e.data.readableBytes) ?? "?"
        context.writeAndFlush(self.wrapOutboundOut(AddressedEnvelope(remoteAddress: e.remoteAddress, data: context.channel.allocator.buffer(string: text.uppercased()))), promise: nil)
    }
}
final class Hear: ChannelInboundHandler {
    typealias InboundIn = AddressedEnvelope<ByteBuffer>
    var got: [String] = []
    let wanted: Int, from: SocketAddress, done: EventLoopPromise<[String]>
    init(_ wanted: Int, _ from: SocketAddress, _ done: EventLoopPromise<[String]>) { (self.wanted, self.from, self.done) = (wanted, from, done) }
    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let e = self.unwrapInboundIn(data)
        got.append("\(e.data.getString(at: e.data.readerIndex, length: min(12, e.data.readableBytes)) ?? "?") \(e.data.readableBytes) \(e.remoteAddress == from) \(e.metadata.map { "\($0.ecnState) \($0.packetInfo?.destinationAddress.ipAddress ?? "-")" } ?? "plain")")
        if got.count == wanted { done.succeed(got) }
    }
    func errorCaught(context: ChannelHandlerContext, error: any Error) { done.fail(error) }
}
let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
let server = try DatagramBootstrap(group: group)
    .channelOption(ChannelOptions.socketOption(.so_reuseaddr), value: 1)
    .channelInitializer { $0.pipeline.addHandler(Shout()) }
    .bind(host: "127.0.0.1", port: 0).wait()
for (along, connected) in [(false, false), (true, false), (false, true)] {
    let done = group.next().makePromise(of: [String].self)
    let c = try DatagramBootstrap(group: group)
        .channelOption(ChannelOptions.explicitCongestionNotification, value: along)
        .channelOption(ChannelOptions.receivePacketInfo, value: along)
        .channelInitializer { ch in ch.eventLoop.makeCompletedFuture { try ch.pipeline.syncOperations.addHandler(Hear(4, server.localAddress!, done)) } }
        .bind(host: "127.0.0.1", port: 0).wait()
    if connected { try c.connect(to: server.localAddress!).wait() }
    for text in ["a", "to be heard", "", String(repeating: "x", count: 1400)] {
        let data = c.allocator.buffer(string: text)
        if connected { c.write(data, promise: nil) } else { c.write(AddressedEnvelope(remoteAddress: server.localAddress!, data: data), promise: nil) }
    }
    c.flush()
    print(along, connected)
    for line in try done.futureResult.wait() { print("  ", line) }
    do { try c.writeAndFlush(AddressedEnvelope(remoteAddress: server.localAddress!, data: c.allocator.buffer(repeating: 1, count: 70_000))).wait(); print("sent?") } catch { print("  ", error) }
    try c.close().wait()
}
try server.close().wait()
try group.syncShutdownGracefully()
print("over")
