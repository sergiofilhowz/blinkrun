#ifndef BLINKRUN_IOS_C_H
#define BLINKRUN_IOS_C_H

#include <stddef.h>
#include <stdint.h>

// The font files that come with the program: 0 the one with proportions, 1 the one without. NULL past the last.
const uint8_t *ios_font(uint32_t which, size_t *length);

#endif
