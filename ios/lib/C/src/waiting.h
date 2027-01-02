// Waiting for what another stack does
#pragma once
#include "native.h"

// Who waits for something, beginning with who has waited longest; each of them is on the stack that
// waits. `Darwin/Threads.swift` has the same, and the same locks: Swift may wait for one that C has.
struct waiting {
    struct waiting *next;
    long stack;
    long told;
    // In the first of a line that is for one thing only: the last of it, for whoever comes next
    struct waiting *last;
};

static void wait_shared(struct waiting *w, struct waiting **line) {
    w->next = w->last = 0;
    w->stack = __native_current(0);
    w->told = 0;
    struct waiting *first = *line;
    if (!first) {
        *line = w;
        return;
    }
    struct waiting *at = first->last ? first->last : first;
    while (at->next) at = at->next;
    at->next = w;
    if (first->last) first->last = w;
}
static void wait_begin(struct waiting *w, struct waiting **line) {
    wait_shared(w, line);
    if (*line == w) w->last = w;
}
// The first of a line goes, or the one in the middle of a line that is for many things.
static struct waiting *leave(struct waiting **line) {
    struct waiting *w = *line;
    *line = w->next;
    if (w->next && w->last) w->next->last = w->last;
    return w;
}
// Until somebody tells it, or until a time of `CLOCK_MONOTONIC` if that isn't 0: whether it was told
static int wait_end(struct waiting *w, struct waiting **line, unsigned long until) {
    if (until) __native_stack(NATIVE_WAKE_AT, w->stack, until);
    while (!w->told) {
        __native_stack(NATIVE_PARK, 0, 0);
        if (until && !w->told && __native_time() >= until) break;
    }
    if (until) __native_stack(NATIVE_WAKE_AT, w->stack, 0);
    if (w->told) return 1;
    if (*line == w) {
        leave(line);
        return 0;
    }
    struct waiting *first = *line, *at = first;
    while (at->next != w) at = at->next;
    at->next = w->next;
    if (first->last == w) first->last = at;
    return 0;
}
static void wait_in(struct waiting **line) {
    struct waiting w;
    wait_begin(&w, line);
    wait_end(&w, line, 0);
}
// Tells the first that waits, or all.
static void tell(struct waiting **line, int all) {
    do {
        if (!*line) return;
        struct waiting *w = leave(line);
        w->told = 1;
        __native_stack(NATIVE_WAKE, w->stack, 0);
    } while (all);
}
