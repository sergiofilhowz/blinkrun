import Foundation

// What a file of C's still holds goes out when a program ends, whichever way.
let held = fdopen(dup(1), "w")!
fputs("held until the end\n", held)
print("first")
fflush(stdout)
atexit { fputs("from atexit\n", held) }
DispatchQueue.global().async {
    fputs("from a queue\n", held)
    exit(3)
}
sleep(5)
