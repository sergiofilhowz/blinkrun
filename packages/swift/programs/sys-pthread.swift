// Locks, conditions and threads of C: their sizes, what each call answers, and who waits for whom.
import Darwin

func size<T>(_ t: T.Type) { print(t, MemoryLayout<T>.size, MemoryLayout<T>.alignment) }
size(pthread_mutex_t.self); size(pthread_mutexattr_t.self); size(pthread_cond_t.self); size(pthread_condattr_t.self)
size(pthread_rwlock_t.self); size(pthread_rwlockattr_t.self); size(pthread_attr_t.self); size(pthread_once_t.self)
size(pthread_key_t.self); size(sched_param.self); size(os_unfair_lock.self); size(pthread_t.self); size(_opaque_pthread_t.self)

// What nobody has made
var m = pthread_mutex_t(), c = pthread_cond_t(), l = pthread_rwlock_t(), ma = pthread_mutexattr_t(), at = pthread_attr_t()
print(pthread_mutex_lock(&m), pthread_mutex_trylock(&m), pthread_mutex_unlock(&m), pthread_mutex_destroy(&m), pthread_mutex_init(&m, &ma))
print(pthread_cond_signal(&c), pthread_cond_broadcast(&c), pthread_cond_destroy(&c), pthread_rwlock_rdlock(&l), pthread_rwlock_unlock(&l), pthread_rwlock_destroy(&l))
print(pthread_mutexattr_settype(&ma, 1), pthread_attr_setstacksize(&at, 65536))

// The three kinds
var kind: Int32 = -1
print(pthread_mutexattr_init(&ma), pthread_mutexattr_settype(&ma, 9), pthread_mutexattr_gettype(&ma, &kind), kind)
var r = pthread_mutex_t(), e = pthread_mutex_t()
pthread_mutex_init(&m, nil)
pthread_mutexattr_settype(&ma, PTHREAD_MUTEX_RECURSIVE); pthread_mutex_init(&r, &ma)
pthread_mutexattr_settype(&ma, PTHREAD_MUTEX_ERRORCHECK); pthread_mutex_init(&e, &ma)
print(pthread_mutexattr_destroy(&ma))
print("first", pthread_mutex_lock(&m), pthread_mutex_trylock(&m), pthread_mutex_destroy(&m))
print("again", pthread_mutex_lock(&r), pthread_mutex_lock(&r), pthread_mutex_trylock(&r), pthread_mutex_unlock(&r), pthread_mutex_destroy(&r))
print("looks", pthread_mutex_lock(&e), pthread_mutex_lock(&e), pthread_mutex_trylock(&e), pthread_mutex_destroy(&e))

pthread_rwlock_init(&l, nil)
print("rw", pthread_rwlock_rdlock(&l), pthread_rwlock_tryrdlock(&l), pthread_rwlock_trywrlock(&l), pthread_rwlock_unlock(&l), pthread_rwlock_unlock(&l))
print("rw", pthread_rwlock_wrlock(&l), pthread_rwlock_tryrdlock(&l), pthread_rwlock_trywrlock(&l), pthread_rwlock_wrlock(&l), pthread_rwlock_destroy(&l))

// Another thread
func thread(_ how: UnsafePointer<pthread_attr_t>? = nil, _ body: @escaping () -> Void) -> pthread_t {
    final class Box { let body: () -> Void; init(_ body: @escaping () -> Void) { self.body = body } }
    var t: pthread_t?
    let code = pthread_create(&t, how, { given in
        Unmanaged<Box>.fromOpaque(given).takeRetainedValue().body()
        return UnsafeMutableRawPointer(bitPattern: 7)
    }, Unmanaged.passRetained(Box(body)).toOpaque())
    precondition(code == 0)
    return t!
}
func join(_ t: pthread_t) { var out: UnsafeMutableRawPointer?; print("join", pthread_join(t, &out), Int(bitPattern: out)) }
join(thread {
    print("other", pthread_mutex_trylock(&m), pthread_mutex_trylock(&r), pthread_mutex_trylock(&e))
    print("other", pthread_mutex_unlock(&m), pthread_mutex_unlock(&r), pthread_mutex_unlock(&e))
    print("other", pthread_rwlock_tryrdlock(&l), pthread_rwlock_trywrlock(&l), pthread_rwlock_unlock(&l))
    var name = [CChar](repeating: 97, count: 200)
    name[199] = 0
    print(pthread_setname_np(name), errno, pthread_setname_np("one with a name of its own"), pthread_getname_np(pthread_self(), &name, 200), String(cString: name))
    print(pthread_getname_np(pthread_self(), &name, 5), String(cString: name), pthread_main_np())
})
print(pthread_mutex_unlock(&r), pthread_mutex_unlock(&r), pthread_mutex_unlock(&r), pthread_mutex_unlock(&e), pthread_mutex_unlock(&e))
print(pthread_mutex_destroy(&r), pthread_mutex_lock(&r), pthread_rwlock_destroy(&l), pthread_rwlock_rdlock(&l))

// Waiting
pthread_cond_init(&c, nil)
var time = timespec(tv_sec: 0, tv_nsec: 2_000_000)
pthread_mutex_lock(&m)
print("wait", pthread_cond_timedwait_relative_np(&c, &m, &time), pthread_cond_timedwait(&c, &m, &time))
time.tv_nsec = -1
print("wait", pthread_cond_timedwait(&c, &m, &time))
var told = 0, heard = 0
let some = (0..<3).map { _ in thread {
    pthread_mutex_lock(&m)
    while told == 0 { pthread_cond_wait(&c, &m) }
    told -= 1; heard += 1
    pthread_mutex_unlock(&m)
} }
told = 1; pthread_mutex_unlock(&m); pthread_cond_signal(&c)
while true { pthread_mutex_lock(&m); let now = heard; pthread_mutex_unlock(&m); if now == 1 { break }; usleep(1000) }
pthread_mutex_lock(&m); told = 2; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m)
some.forEach(join)
print("heard", heard, pthread_cond_destroy(&c), pthread_cond_signal(&c))

// A lock that others have to wait for
var sum = 0
let adders = (0..<4).map { _ in thread { for _ in 0..<50 { pthread_mutex_lock(&m); let had = sum; sched_yield(); sum = had + 1; pthread_mutex_unlock(&m) } } }
adders.forEach { pthread_join($0, nil) }
print("sum", sum)

// What each keeps
var key = pthread_key_t()
print(pthread_key_create(&key) { print("end", Int(bitPattern: $0)) }, pthread_getspecific(key) == nil)
pthread_setspecific(key, UnsafeRawPointer(bitPattern: 1))
join(thread { print(pthread_getspecific(key) == nil, pthread_setspecific(key, UnsafeRawPointer(bitPattern: 5))) })
print(Int(bitPattern: pthread_getspecific(key)), pthread_key_delete(key), pthread_key_delete(key), pthread_setspecific(key, UnsafeRawPointer(bitPattern: 1)))

// How one is to be
var n = 0, x: Int32 = 0, priority = sched_param()
print(pthread_attr_init(&at), pthread_attr_getstacksize(&at, &n), n, pthread_attr_getguardsize(&at, &n), n)
print(pthread_attr_setstacksize(&at, 100), pthread_attr_setstacksize(&at, 1_000_000), pthread_attr_setstacksize(&at, 1 << 20))
print(pthread_attr_getdetachstate(&at, &x), x, pthread_attr_setdetachstate(&at, 0), pthread_attr_setdetachstate(&at, PTHREAD_CREATE_DETACHED))
print(pthread_attr_getinheritsched(&at, &x), x, pthread_attr_getschedpolicy(&at, &x), x, pthread_attr_getschedparam(&at, &priority), priority.sched_priority, pthread_attr_getscope(&at, &x), x)
var over = false
pthread_mutex_lock(&m)
let free = thread(&at) { pthread_mutex_lock(&m); print("size", pthread_get_stacksize_np(pthread_self()) >= 1 << 20); over = true; pthread_mutex_unlock(&m) }
print(pthread_join(free, nil), pthread_mutex_unlock(&m))
while true { pthread_mutex_lock(&m); let now = over; pthread_mutex_unlock(&m); if now { break }; usleep(1000) }
print(pthread_join(pthread_self(), nil), pthread_equal(pthread_self(), pthread_self()), pthread_main_np())
print(sched_get_priority_min(SCHED_OTHER), sched_get_priority_max(SCHED_OTHER), pthread_getschedparam(pthread_self(), &x, &priority), x, priority.sched_priority)
