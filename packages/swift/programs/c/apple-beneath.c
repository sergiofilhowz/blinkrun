// Paths that may not leave a folder or go by a link, `confstr`, and what isn't a way of these calls
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

static int top, in;
static void said(const char *what, const char *path, long got) { printf("%s %s %s %s\n", what, path, got < 0 ? "no" : "yes", got < 0 ? strerror(errno) : ""); }
static void opened(const char *what, const char *path, int how) {
    int f = openat(in, path, how, 0600);
    said(what, path, f);
    if (f >= 0) close(f);
}
int main(void) {
    char folder[] = "/tmp/beneath.XXXXXX";
    if (!mkdtemp(folder)) return 1;
    top = open(folder, O_RDONLY);
    mkdirat(top, "in", 0700);
    mkdirat(top, "in/deep", 0700);
    in = openat(top, "in", O_RDONLY | O_DIRECTORY);
    close(openat(top, "out", O_CREAT | O_RDWR, 0600));
    close(openat(in, "a", O_CREAT | O_RDWR, 0600));
    symlinkat("a", in, "near");
    symlinkat("../out", in, "far");
    symlinkat("deep", in, "way");
    symlinkat("/usr", in, "whole");
    close(openat(in, "deep/b", O_CREAT | O_RDWR, 0600));
    const char *paths[] = {"a", "near", "far", "way/b", "whole", "../out", "deep/../a", "deep/../../out", "/usr", "none"};
    for (int i = 0; i < 10; i++) {
        struct stat s;
        opened("open", paths[i], O_RDONLY);
        opened("open beneath", paths[i], O_RDONLY | O_RESOLVE_BENEATH);
        opened("open without links", paths[i], O_RDONLY | O_NOFOLLOW_ANY);
        opened("open without a last link", paths[i], O_RDONLY | O_NOFOLLOW);
        said("look beneath", paths[i], fstatat(in, paths[i], &s, AT_RESOLVE_BENEATH));
        said("look beneath at a link", paths[i], fstatat(in, paths[i], &s, AT_RESOLVE_BENEATH | AT_SYMLINK_NOFOLLOW));
        said("look without links", paths[i], fstatat(in, paths[i], &s, AT_SYMLINK_NOFOLLOW_ANY));
        said("may read beneath", paths[i], faccessat(in, paths[i], R_OK, AT_RESOLVE_BENEATH));
    }
    opened("make beneath", "new", O_RDWR | O_CREAT | O_EXCL | O_RESOLVE_BENEATH);
    opened("make beneath", "../new", O_RDWR | O_CREAT | O_RESOLVE_BENEATH);
    opened("make without links", "way/new", O_RDWR | O_CREAT | O_NOFOLLOW_ANY);
    said("remove beneath", "../out", unlinkat(in, "../out", AT_RESOLVE_BENEATH));
    said("remove without links", "way/b", unlinkat(in, "way/b", AT_SYMLINK_NOFOLLOW_ANY));
    said("remove beneath", "way/b", unlinkat(in, "way/b", AT_RESOLVE_BENEATH));
    said("remove without links", "near", unlinkat(in, "near", AT_SYMLINK_NOFOLLOW_ANY));
    said("remove beneath", "far", unlinkat(in, "far", AT_RESOLVE_BENEATH));
    said("remove a folder beneath", "deep", unlinkat(in, "deep", AT_RESOLVE_BENEATH | AT_REMOVEDIR));
    struct stat s;
    said("remove with", "0x1000000", unlinkat(in, "a", 0x1000000));
    said("look with", "0x1000000", fstatat(in, "a", &s, 0x1000000));
    said("may read with", "0x1000000", faccessat(in, "a", R_OK, 0x1000000));
    said("link with", "0x1000000", linkat(in, "a", in, "a2", 0x1000000));
    const char *left[] = {"a", "way", "whole", "new", "a2"};
    for (int i = 0; i < 5; i++) said("remove", left[i], unlinkat(in, left[i], 0));
    said("remove", "in", unlinkat(top, "in", AT_REMOVEDIR));
    said("remove", "out", unlinkat(top, "out", 0));
    said("remove", "new", unlinkat(top, "new", 0));
    rmdir(folder);

    char text[200] = "##########";
    printf("%zu %s", confstr(_CS_PATH, text, 6), text);
    printf(" %zu %s", confstr(_CS_PATH, text, sizeof text), text);
    errno = 0;
    printf(" %zu %s\n", confstr(99, text, 6), strerror(errno));
    size_t n = confstr(_CS_DARWIN_USER_TEMP_DIR, text, sizeof text);
    printf("%d %d\n", n == strlen(text) + 1, text[n - 2] == '/');
    return 0;
}
