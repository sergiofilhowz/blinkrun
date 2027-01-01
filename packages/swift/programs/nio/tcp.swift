// A server and its clients on loopback, by swift-nio: what is sent comes back, in the order it was sent.
import NIOCore
import NIOPosix

final class Echo: ChannelInboundHandler, Sendable {
    typealias InboundIn = ByteBuffer
    func channelRead(context: ChannelHandlerContext, data: NIOAny) { context.write(data, promise: nil) }
    func channelReadComplete(context: ChannelHandlerContext) { context.flush() }
}
final class Client: ChannelInboundHandler {
    typealias InboundIn = ByteBuffer
    typealias OutboundOut = ByteBuffer
    let wanted: Int, done: EventLoopPromise<String>
    var got = "", count = 0, events: [String] = []
    init(_ wanted: Int, _ done: EventLoopPromise<String>) { (self.wanted, self.done) = (wanted, done) }
    func channelRegistered(context: ChannelHandlerContext) { events.append("registered") }
    func channelActive(context: ChannelHandlerContext) { events.append("active") }
    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let b = self.unwrapInboundIn(data)
        count += b.readableBytes
        if got.utf8.count < 40 { got += b.getString(at: b.readerIndex, length: min(40, b.readableBytes)) ?? "?" }
        if count >= wanted { context.close(promise: nil) }
    }
    func channelInactive(context: ChannelHandlerContext) { events.append("inactive") }
    func channelUnregistered(context: ChannelHandlerContext) { events.append("unregistered"); done.succeed("\(count) \(got.prefix(40)) \(events)") }
    func errorCaught(context: ChannelHandlerContext, error: any Error) { events.append("\(error)"); context.close(promise: nil) }
}
let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
let server = try ServerBootstrap(group: group)
    .serverChannelOption(ChannelOptions.backlog, value: 64)
    .serverChannelOption(ChannelOptions.socketOption(.so_reuseaddr), value: 1)
    .childChannelOption(ChannelOptions.socketOption(.tcp_nodelay), value: 1)
    .childChannelInitializer { $0.pipeline.addHandler(Echo()) }
    .bind(host: "127.0.0.1", port: 0).wait()
let port = server.localAddress!.port!
print("serves", server.localAddress!.ipAddress ?? "-", port > 0, server.isActive, server.isWritable)
func talk(_ parts: [String]) throws -> String {
    let done = group.next().makePromise(of: String.self), size = parts.reduce(0) { $0 + $1.utf8.count }
    let c = try ClientBootstrap(group: group)
        .connectTimeout(.seconds(5))
        .channelInitializer { ch in ch.eventLoop.makeCompletedFuture { try ch.pipeline.syncOperations.addHandler(Client(size, done)) } }
        .connect(host: "127.0.0.1", port: port).wait()
    for p in parts { c.write(c.allocator.buffer(string: p), promise: nil) }
    c.flush()
    return try done.futureResult.wait()
}
print(try talk(["hello"]))
print(try talk(["one ", "two ", "three"]))
print(try talk([String(repeating: "0123456789", count: 100_000)]))
print(try talk((0..<2000).map { "\($0 % 10)" }))
// Many at once
let all = try (0..<50).map { i in
    let done = group.next().makePromise(of: String.self), text = "client \(i)"
    let c = ClientBootstrap(group: group).channelInitializer { ch in ch.eventLoop.makeCompletedFuture { try ch.pipeline.syncOperations.addHandler(Client(text.utf8.count, done)) } }
        .connect(host: "127.0.0.1", port: port)
    c.whenSuccess { $0.writeAndFlush($0.allocator.buffer(string: text), promise: nil) }
    return done.futureResult
}.map { try $0.wait() }
print(all.count, all.first!, all.last!)
// Nobody serves there
let free = try ServerBootstrap(group: group).bind(host: "127.0.0.1", port: 0).wait(), gone = free.localAddress!.port!
try free.close().wait()
do { _ = try ClientBootstrap(group: group).connect(to: SocketAddress(ipAddress: "127.0.0.1", port: gone)).wait(); print("connected?") } catch let e as IOError { print("refused", e.errnoCode) } catch { print(type(of: error)) }
do { _ = try ServerBootstrap(group: group).bind(host: "127.0.0.1", port: port).wait(); print("bound?") } catch let e as IOError { print("taken", e.errnoCode) } catch { print(type(of: error)) }
try server.close().wait()
print(server.isActive)
do { try server.close().wait() } catch { print(error) }
try group.syncShutdownGracefully()
print("over")
