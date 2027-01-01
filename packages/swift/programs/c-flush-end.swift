import Darwin

let held = fdopen(dup(1), "w")!
fputs("held until the end\n", held)
putc(33, held)
print("first")
fflush(stdout)
