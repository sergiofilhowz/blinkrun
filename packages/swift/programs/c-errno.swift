// What a call in C leaves in `errno` Swift reads, and the other way; other threads don't see it
import Darwin
import Errors

print(fails_in_c(), errno == ENOENT, __error().pointee == ENOENT)
errno = ERANGE
print(seen_in_c() == ERANGE)
leave_in_c(EPERM)
left_in_c = EINTR
print(errno == EINTR, left_in_c)
errno = EPERM
print(errno == EPERM, String(cString: strerror(errno)))
print(close(-1), seen_in_c() == EBADF)
print("lost in C", lost_in_c())

final class One {
    let mine: Int32
    var lost = 0, worked: UInt32 = 0, began: Int32 = -1
    init(_ mine: Int32) { self.mine = mine }
}
func keep(_ me: One) {
    me.began = errno
    for i in 0..<3000 {
        errno = me.mine
        var x = me.worked &+ UInt32(i)
        for _ in 0..<2000 { x = x &* 1103515245 &+ 12345 }
        me.worked = work(x)
        if errno != me.mine { me.lost += 1 }
    }
}
let all = [One(EBADF), One(EAGAIN), One(ENOTSUP)]
errno = EDOM
var ids: [pthread_t] = []
for one in all {
    var id: pthread_t?
    pthread_create(&id, nil, { at in
        keep(Unmanaged<One>.fromOpaque(at).takeUnretainedValue())
        return nil
    }, Unmanaged.passUnretained(one).toOpaque())
    ids.append(id!)
}
for id in ids { pthread_join(id, nil) }
print("lost in Swift", all.map(\.lost), "began with", all.map(\.began), errno == EDOM)
