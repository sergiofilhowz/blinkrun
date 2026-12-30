// What the device brings along inside the program, and the socket Android's log goes to.
#ifndef BLINKRUN_ANDROID_C_H
#define BLINKRUN_ANDROID_C_H

#include <stddef.h>
#include <stdint.h>

// 0: device.jar, 1: libkovashim.so, 2: libkovanatives.so, 3 and 4: the app and the tests that `setup` tries.
const uint8_t *ba_part(uint32_t which, size_t *length);

// A socket at `path` as Android's logd has it; the descriptor or -errno.
int32_t ba_log_open(const char *path);
// Writes what comes there into the file `out`, a line each, until `ba_log_end`. Closes both.
void ba_log_write(int32_t log, int32_t out);
void ba_log_end(const char *path);
// Opens a file for `ba_log_write`; the descriptor or -errno.
int32_t ba_log_file(const char *path);

#endif
