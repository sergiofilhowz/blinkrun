// Goes through a tree of files.
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <fts.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef int (*order)(const FTSENT **, const FTSENT **);

static FTSENT *entry(FTS *t, FTSENT *parent, const char *folder, const char *name) {
    size_t a = strlen(folder), b = strlen(name);
    int slash = a && folder[a - 1] != '/';
    // The entry, then its path, then what `stat` says
    FTSENT *e = calloc(1, sizeof *e + b + a + b + 2 + sizeof(struct stat) + 16);
    if (!e) return 0;
    strcpy(e->fts_name, name);
    e->fts_namelen = (unsigned short)b;
    e->fts_path = e->fts_name + b + 1;
    memcpy(e->fts_path, folder, a);
    if (slash) e->fts_path[a] = '/';
    strcpy(e->fts_path + a + slash, name);
    e->fts_pathlen = (unsigned short)(a + slash + b);
    e->fts_accpath = e->fts_path;
    unsigned long after = (unsigned long)(e->fts_path + e->fts_pathlen + 1);
    e->fts_statp = (struct stat *)((after + 15) & ~15UL);
    e->fts_parent = parent;
    e->fts_level = (short)(parent->fts_level + 1);
    e->fts_instr = FTS_NOINSTR;
    return e;
}

static void look(FTS *t, FTSENT *e) {
    struct stat *s = e->fts_statp;
    int follow = (t->fts_options & FTS_LOGICAL) || (e->fts_flags & FTS_SYMFOLLOW) ||
                 (e->fts_level == 0 && (t->fts_options & FTS_COMFOLLOW));
    int failed = follow ? stat(e->fts_path, s) : lstat(e->fts_path, s);
    if (failed && follow && !lstat(e->fts_path, s)) {
        e->fts_info = FTS_SLNONE;
        return;
    }
    if (failed) {
        e->fts_errno = errno;
        e->fts_info = FTS_NS;
        return;
    }
    e->fts_ino = s->st_ino;
    e->fts_dev = s->st_dev;
    e->fts_nlink = s->st_nlink;
    if (S_ISDIR(s->st_mode)) {
        e->fts_info = FTS_D;
        for (FTSENT *p = e->fts_parent; p && p->fts_level >= 0; p = p->fts_parent) {
            if (p->fts_ino == e->fts_ino && p->fts_dev == e->fts_dev) {
                e->fts_cycle = p;
                e->fts_info = FTS_DC;
            }
        }
    } else {
        e->fts_info = S_ISLNK(s->st_mode) ? FTS_SL : S_ISREG(s->st_mode) ? FTS_F : FTS_DEFAULT;
    }
}

static FTSENT *in_order(FTS *t, FTSENT *first, int n) {
    if (!t->fts_compar || n < 2) return first;
    FTSENT **list = malloc(n * sizeof *list);
    if (!list) return first;
    int i = 0;
    for (FTSENT *e = first; e; e = e->fts_link) list[i++] = e;
    qsort(list, n, sizeof *list, t->fts_compar);
    for (i = 0; i < n; i++) list[i]->fts_link = i + 1 < n ? list[i + 1] : 0;
    first = list[0];
    free(list);
    return first;
}

FTS *fts_open(char *const *paths, int options, order compare) {
    if (!(options & (FTS_LOGICAL | FTS_PHYSICAL)) || (options & ~FTS_OPTIONMASK)) {
        errno = EINVAL;
        return 0;
    }
    FTS *t = calloc(1, sizeof *t);
    FTSENT *root = calloc(1, sizeof *root);
    if (!t || !root) return 0;
    root->fts_level = FTS_ROOTPARENTLEVEL;
    t->fts_options = options | FTS_NOCHDIR;
    t->fts_compar = (int (*)(const void *, const void *))compare;
    FTSENT *first = 0, **at = &first;
    int n = 0;
    for (; *paths; paths++, n++) {
        FTSENT *e = entry(t, root, "", *paths);
        if (!e) return 0;
        look(t, e);
        *at = e;
        at = &e->fts_link;
    }
    // The name of what was asked for is its last part.
    first = in_order(t, first, n);
    for (FTSENT *e = first; e; e = e->fts_link) {
        char *last = strrchr(e->fts_name, '/');
        if (last && last[1]) {
            memmove(e->fts_name, last + 1, strlen(last));
            e->fts_namelen = (unsigned short)strlen(e->fts_name);
        }
    }
    FTSENT *before = calloc(1, sizeof *before);
    if (!before) return 0;
    before->fts_link = first;
    before->fts_info = FTS_INIT;
    before->fts_parent = root;
    t->fts_cur = before;
    return t;
}

static FTSENT *list(FTS *t, FTSENT *in) {
    DIR *d = opendir(in->fts_path);
    if (!d) {
        in->fts_errno = errno;
        return 0;
    }
    FTSENT *first = 0, **at = &first;
    int n = 0;
    struct dirent *one;
    while ((one = readdir(d))) {
        if (!(t->fts_options & FTS_SEEDOT) &&
            (!strcmp(one->d_name, ".") || !strcmp(one->d_name, ".."))) {
            continue;
        }
        FTSENT *e = entry(t, in, in->fts_path, one->d_name);
        if (!e) break;
        if ((t->fts_options & FTS_NOSTAT) && one->d_type != DT_DIR && one->d_type != DT_UNKNOWN) {
            e->fts_info = one->d_type == DT_LNK ? FTS_SL : FTS_NSOK;
        } else {
            look(t, e);
        }
        if (!strcmp(e->fts_name, ".") || !strcmp(e->fts_name, "..")) e->fts_info = FTS_DOT;
        *at = e;
        at = &e->fts_link;
        n++;
    }
    closedir(d);
    return in_order(t, first, n);
}

static void drop(FTSENT *e) {
    while (e) {
        FTSENT *next = e->fts_link;
        free(e);
        e = next;
    }
}

FTSENT *fts_children(FTS *t, int options) {
    FTSENT *e = t->fts_cur;
    if (e->fts_info == FTS_INIT) return e->fts_link;
    if (e->fts_info != FTS_D) return 0;
    drop(t->fts_child);
    errno = 0;
    return t->fts_child = list(t, e);
}

FTSENT *fts_read(FTS *t) {
    FTSENT *e = t->fts_cur;
    if (!e || (t->fts_options & FTS_STOP)) return 0;
    int asked = e->fts_instr;
    e->fts_instr = FTS_NOINSTR;
    if (asked == FTS_AGAIN) {
        look(t, e);
        return e;
    }
    if (asked == FTS_FOLLOW && (e->fts_info == FTS_SL || e->fts_info == FTS_SLNONE)) {
        e->fts_flags |= FTS_SYMFOLLOW;
        look(t, e);
        return e;
    }
    if (e->fts_info == FTS_D) {
        int stays = asked == FTS_SKIP || ((t->fts_options & FTS_XDEV) && e->fts_level > 0 &&
                                          e->fts_dev != t->fts_dev);
        if (!stays) {
            if (e->fts_level == 0) t->fts_dev = e->fts_dev;
            FTSENT *first = t->fts_child;
            t->fts_child = 0;
            if (!first) first = list(t, e);
            if (first) return t->fts_cur = first;
            if (e->fts_errno) {
                e->fts_info = FTS_DNR;
                return e;
            }
        }
        e->fts_info = FTS_DP;
        return e;
    }
    for (;;) {
        FTSENT *next = e->fts_link, *parent = e->fts_parent;
        free(e);
        if (next) {
            if (next->fts_level == 0) t->fts_dev = next->fts_dev;
            if (next->fts_instr == FTS_SKIP) {
                e = next;
                continue;
            }
            return t->fts_cur = next;
        }
        if (parent->fts_level == FTS_ROOTPARENTLEVEL) {
            free(parent);
            t->fts_cur = 0;
            errno = 0;
            return 0;
        }
        parent->fts_info = parent->fts_errno ? FTS_ERR : FTS_DP;
        return t->fts_cur = parent;
    }
}

int fts_set(FTS *t, FTSENT *e, int how) {
    e->fts_instr = (unsigned short)how;
    return 0;
}

int fts_close(FTS *t) {
    drop(t->fts_child);
    for (FTSENT *e = t->fts_cur; e;) {
        FTSENT *next = e->fts_link ? e->fts_link : e->fts_parent;
        free(e);
        e = next;
    }
    free(t);
    return 0;
}
