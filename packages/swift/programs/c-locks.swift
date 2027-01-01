// Locks that C and Swift share, and what each call answers in C
import Darwin
import Locks

let both = common()!
setvbuf(stdout, nil, _IONBF, 0)
print(answers())
let one = others()
for i in 0..<3 {
    pthread_mutex_lock(&both.pointee.lock)
    while both.pointee.turn != 0 { pthread_cond_wait(&both.pointee.changed, &both.pointee.lock) }
    print("swift", i)
    both.pointee.turn = 1
    pthread_cond_signal(&both.pointee.changed)
    pthread_mutex_unlock(&both.pointee.lock)
}
while true {
    pthread_rwlock_rdlock(&both.pointee.both)
    let now = both.pointee.turn
    pthread_rwlock_unlock(&both.pointee.both)
    if now == 9 { break }
    usleep(500)
}
print("read", both.pointee.turn)
var mine = pthread_mutex_t()
pthread_mutex_init(&mine, nil)
print(lock_of(&mine), lock_of(&mine), pthread_mutex_unlock(&mine), pthread_mutex_lock(&mine), lock_of(&mine))
