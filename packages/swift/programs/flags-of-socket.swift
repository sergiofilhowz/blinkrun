// What is told to a socket's descriptor and asked of it again
import Darwin
let s = socket(AF_INET, SOCK_STREAM, 0)
let f = fcntl(s, F_GETFL, 0); print(f & O_NONBLOCK, f)
print(fcntl(s, F_SETFL, f | O_ASYNC), fcntl(s, F_GETFL, 0))
print(fcntl(s, F_SETFL, fcntl(s, F_GETFL, 0) | O_NONBLOCK), fcntl(s, F_GETFL, 0))
