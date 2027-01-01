// What `poll` says of files in each state
#include <stdio.h>
#include <poll.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
static void look(const char *what, int f) {
    int ev[] = {POLLIN, POLLOUT, POLLIN | POLLOUT, 0, POLLRDNORM, POLLWRNORM, 0, 0, POLLWRBAND, POLLHUP};
    printf("%-22s", what);
    for (int i = 0; i < 10; i++) { struct pollfd p = {f, ev[i], 0}; int n = poll(&p, 1, 0); printf(" %d:%x", n, p.revents); }
    puts("");
}
static void tcp(int e[2]) { int s = socket(AF_INET, SOCK_STREAM, 0); struct sockaddr_in a = {0}; a.sin_family = AF_INET; a.sin_addr.s_addr = htonl(INADDR_LOOPBACK); socklen_t n = sizeof a; bind(s, (void *)&a, n); listen(s, 1); getsockname(s, (void *)&a, &n); look("listening", s); e[0] = socket(AF_INET, SOCK_STREAM, 0); connect(e[0], (void *)&a, n); usleep(20000); look("called", s); e[1] = accept(s, 0, 0); close(s); }
int main(void) {
    int p[2]; char b[99];
    pipe(p); look("pipe r", p[0]); look("pipe w", p[1]); write(p[1], "a", 1); look("pipe r data", p[0]); close(p[1]); look("pipe r data closed", p[0]); read(p[0], b, 9); look("pipe r closed", p[0]);
    pipe(p); close(p[0]); look("pipe w closed", p[1]);
    for (int k = 0; k < 2; k++) {
        #define MAKE() (k ? tcp(p) : (void)socketpair(AF_UNIX, SOCK_STREAM, 0, p))
        printf("-- %d\n", k);
        MAKE(); look("idle", p[0]); write(p[1], "a", 1); usleep(20000); look("data", p[0]); close(p[1]); usleep(20000); look("data closed", p[0]); read(p[0], b, 9); look("closed", p[0]); close(p[0]);
        MAKE(); shutdown(p[1], SHUT_WR); usleep(20000); look("peer shut w", p[0]); shutdown(p[0], SHUT_WR); usleep(20000); look("both shut w", p[0]); close(p[0]); close(p[1]);
        MAKE(); shutdown(p[0], SHUT_RD); usleep(20000); look("own shut r", p[0]); close(p[0]); close(p[1]);
        MAKE(); write(p[0], "abc", 3); usleep(20000); close(p[1]); usleep(20000); look("reset", p[0]); close(p[0]);
    }
    int s = socket(AF_INET, SOCK_STREAM, 0); look("fresh tcp", s); close(s); look("closed file", s);
    s = socket(AF_INET, SOCK_DGRAM, 0); look("udp", s);
}
