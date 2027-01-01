// Files, for who reads and writes them
#pragma once
#include "native.h"
#include <stdio.h>

void __file_hold(FILE *);
void __file_let(FILE *);
// Set by whoever runs the program if others write to standard output too: nothing waits then.
extern int __output_is_shared;
