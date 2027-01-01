import Darwin
// A lock of four bytes, with many who want it at once
let l = os_unfair_lock_t.allocate(capacity: 1); l.initialize(to: os_unfair_lock())
var n = 0, all: [pthread_t?] = []
for _ in 0..<8 { var t: pthread_t?; pthread_create(&t, nil, { _ in for _ in 0..<50 { os_unfair_lock_lock(l); let was = n; usleep(10); n = was + 1; os_unfair_lock_unlock(l) }; return nil }, nil); all.append(t) }
for t in all { pthread_join(t!, nil) }
print(n, l.pointee._os_unfair_lock_opaque, os_unfair_lock_trylock(l), os_unfair_lock_trylock(l)); os_unfair_lock_assert_owner(l); os_unfair_lock_unlock(l)
print(os_unfair_lock_trylock(l), MemoryLayout<os_unfair_lock>.size)
