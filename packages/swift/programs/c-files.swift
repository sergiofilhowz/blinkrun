// Calls of C that wait for files: only the thread that makes one waits
import Darwin
import Files

setvbuf(stdout, nil, _IONBF, 0)
var threads: [pthread_t] = []
final class Work { let body: () -> Void; init(_ body: @escaping () -> Void) { self.body = body } }
func begin(_ body: @escaping () -> Void) {
    var one: pthread_t?
    pthread_create(&one, nil, { Unmanaged<Work>.fromOpaque($0).takeRetainedValue().body(); return nil }, Unmanaged.passRetained(Work(body)).toOpaque())
    threads.append(one!)
}
func end() { for one in threads { pthread_join(one, nil) }; threads = [] }
func rest(_ millis: UInt32) { usleep(millis * 1000) }
func two(_ make: (UnsafeMutablePointer<Int32>) -> Int32) -> (Int32, Int32) { var both: [Int32] = [0, 0]; print("made", make(&both)); return (both[0], both[1]) }

// Who reads waits for who writes, whoever made the pipe.
for swift in [false, true] {
    let (out, into) = two { swift ? pipe($0) : c_pipe($0) }
    begin { var b = [UInt8](repeating: 0, count: 16); print("read", c_read(out, &b, 16), b[0]) }
    rest(20)
    print("write", swift ? c_write(into, "a", 1) : write(into, "a", 1))
    end()
    // More than a pipe holds
    let many = [UInt8](repeating: 7, count: 300_000)
    begin { print("wrote", c_write(into, many, many.count)) }
    var got = 0, sum = 0, room = [UInt8](repeating: 0, count: 40_000)
    while got < many.count { let n = swift ? c_read(out, &room, 40_000) : read(out, &room, 40_000); got += n; sum += room[..<n].reduce(0) { $0 + Int($1) } }
    end()
    print(got, sum, c_blocks(out), c_blocks(into))
    print("poll", c_poll(out, 1, 0), c_poll(out, 1, 30), c_poll(into, 4, -1), c_select(out, 0), c_select(out, 20))
    begin { print("poll", c_poll(out, 1, -1)) }
    rest(20); _ = c_write(into, "b", 1); end()
    print("select", c_select(out, -1), c_read(out, &room, 9))
    begin { print("select", c_select(out, 5000)) }
    rest(20); _ = write(into, "c", 1); end()
    print(c_read(out, &room, 9), c_dont_block(out), c_blocks(out), c_read(out, &room, 9), fcntl(out, F_GETFL) & O_NONBLOCK != 0, read(out, &room, 9), errno)
    let more = c_dup(out)
    print(c_blocks(more), c_read(more, &room, 9), c_close(more), c_close(into), c_read(out, &room, 9), c_poll(out, 1, -1), c_close(out), c_read(out, &room, 9), read(out, &room, 9))
}
// A stream that blocks sends all, and gives all to who asks for it.
for swift in [false, true] {
    let (a, b) = two { swift ? socketpair(AF_UNIX, SOCK_STREAM, 0, $0) : c_pair($0) }
    var many = [Int8](repeating: 3, count: 900_000), room = [UInt8](repeating: 0, count: 900_000)
    begin { print("sent", c_send_parts(a, &many, many.count)) }
    print("got", c_receive(b, &room, room.count, 1), room.reduce(0) { $0 + Int($1) })
    end()
    print(c_patience(b, 40), c_receive(b, &room, 10, 0), c_read(b, &room, 10), c_close(a), c_receive(b, &room, 10, 0), c_close(b))
}
// Who calls and who answers, both in this process
var port: UInt16 = 0
let s = c_listen(&port)
begin { let one = c_accept(s); var b = [UInt8](repeating: 0, count: 9); print("heard", c_receive(one, &b, 9, 0), c_write(one, "hello", 5)); print(c_close(one)) }
let c = c_connect(port)
rest(10)
print("called", c > 0, c_blocks(c), c_write(c, "hi", 2))
var b = [UInt8](repeating: 0, count: 9)
print(c_receive(c, &b, 9, 1), c_receive(c, &b, 9, 0), c_close(c), c_close(s))
end()
print("nobody there", c_connect(port))
// A lock that another has
let path = NSTemporary() + "blinkrun-c-files"
func NSTemporary() -> String { return String(cString: getenv("TMPDIR") ?? strdup("/tmp")) + "/" }
let mine = c_lock(path, 0)
print("lock", mine > 0, c_lock(path, 0))
begin { let other = c_lock(path, 1); print("lock", other > 0) }
rest(20)
print("unlock", c_close(mine))
end()
unlink(path)
