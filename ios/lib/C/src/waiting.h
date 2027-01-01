// Waiting for what another stack does
#pragma once
#include "native.h"

// Who waits for something, beginning with who has waited longest; each of them is on the stack that
// waits. `Darwin/Threads.swift` has the same, and the same locks: Swift may wait for one that C has.
struct waiting {
    struct waiting *next;
    long stack;
    long told;
};

static void wait_begin(struct waiting *w, struct waiting **line) {
    w->next = 0;
    w->stack = __native_current(0);
    w->told = 0;
    while (*line) line = &(*line)->next;
    *line = w;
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
    while (*line != w) line = &(*line)->next;
    *line = w->next;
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
        struct waiting *w = *line;
        if (!w) return;
        *line = w->next;
        w->told = 1;
        __native_stack(NATIVE_WAKE, w->stack, 0);
    } while (all);
}
