// A `FILE`
#pragma once
#include "native.h"
#include <stdio.h>

struct _IO_FILE {
    int file;
    // What was read and what isn't written yet: `at` is the next byte, up to `end`.
    unsigned char *buffer, *at, *end;
    size_t room;
    int writes, reads, ended, failed;
    // 0: written when the buffer is full, 1: with each line, 2: at once
    int how;
    // A function writes in pieces: only its end counts for `how`.
    int held;
    // Its buffer is ours.
    int own;
    // Memory that the program gets, with `open_memstream`
    char **text;
    size_t *size;
    FILE *next;
};

void __file_hold(FILE *);
void __file_let(FILE *);
// Set by whoever runs the program if others write to standard output too: nothing waits then.
extern int __output_is_shared;
