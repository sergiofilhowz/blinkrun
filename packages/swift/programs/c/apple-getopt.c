#include <getopt.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int flag;
static const struct option names[] = {
    {"size", required_argument, 0, 's'}, {"verbose", no_argument, 0, 'v'}, {"maybe", optional_argument, 0, 'm'},
    {"flagged", no_argument, &flag, 7}, {"vector", no_argument, 0, 'e'}, {"si", no_argument, 0, 'i'}, {0},
};
static void run(int how, const char *shorts, const char *line) {
    char text[200], *all[20] = {"tool"}, *at;
    int n = 1, c, which = -1;
    strcpy(text, line);
    for (char *w = strtok_r(text, " ", &at); w; w = strtok_r(0, " ", &at)) all[n++] = strcmp(w, "''") ? w : "";
    all[n] = 0;
    flag = 0, optind = 1, optreset = 1, optopt = 0, optarg = 0;
    printf("%d [%s] %s:", how, shorts, line);
    for (int i = 0; i < 20; i++) {
        which = -1;
        c = how == 0 ? getopt(n, all, shorts) : how == 1 ? getopt_long(n, all, shorts, names, &which) : getopt_long_only(n, all, shorts, names, &which);
        if (c == -1) break;
        printf(" %c", c ? c : '0');
        if (c == '?' || c == ':') printf("(%d)", optopt);
        if (optarg) printf("=%s", optarg);
        if (which >= 0) printf("#%d", which);
        printf("@%d", optind);
        optarg = 0;
    }
    printf(" | %d flag %d |", optind, flag);
    for (int i = optind; i < n; i++) printf(" %s", all[i]);
    printf("\n");
    fflush(stdout);
}
int main(void) {
    dup2(1, 2);
    setprogname("tool");
    for (int how = 0; how < 3; how++) {
        run(how, "ab:c", "-a -b x -c rest");
        run(how, "ab:c", "-acbx rest -a");
        run(how, "ab:c", "first -a second -c");
        run(how, "ab:c", "-a -- -c");
        run(how, "ab:c", "-a - -c");
        run(how, "ab:c", "-z -a");
        run(how, "ab:c", "-b");
        run(how, ":ab:c", "-b");
        run(how, ":ab:c", "-z -a");
        run(how, "ab::c", "-b -bx -a");
        run(how, "+ab:c", "first -a");
        run(how, "-ab:c", "first -a second");
        run(how, "a", "");
        run(how, "a", "-a ''");
        opterr = 0;
        run(how, "ab:c", "-z -b");
        opterr = 1;
    }
    for (int how = 1; how < 3; how++) {
        run(how, "vs:", "--size=3 --verbose name");
        run(how, "vs:", "--size 3 x --verbose");
        run(how, "vs:", "--size");
        run(how, ":vs:", "--size");
        run(how, "vs:", "--verbose=1");
        run(how, "vs:", "--verb");
        run(how, "vs:", "--ve");
        run(how, "vs:", "--si");
        run(how, "vs:", "--nothing -v");
        run(how, "vs:", "--maybe --maybe=x x");
        run(how, "vs:", "--flagged");
        run(how, "vs:", "-size 4 -v");
        run(how, "vs:", "-verbose -s5");
        run(how, "vs:", "-nothing");
        run(how, "vs:", "a b -v c -s 1 d -- e -v");
        run(how, "vW;", "-W size=3 -W verbose -W no");
    }
}
