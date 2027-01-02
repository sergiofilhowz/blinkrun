// The colours of a film's frames, as red, green and blue and back: `_lit`, `_turned` and `_put` of
// ios/modules/CoreVideo/Colours.swift, which has the same sums for where the painter isn't in the
// program. A film has thirty frames a second, and each has a million px.
#include "c.h"

#include <stdbool.h>

static inline uint8_t ios_byte(float v) { return v <= 0 ? 0 : v >= 255 ? 255 : (uint8_t)v; }

static void ios_from_light(const uint64_t *n, float r, float g, bool full) {
    const float bl = 1 - r - g, up = full ? 1 : 255.0f / 219, low = full ? 0 : 16, far = full ? 1 : 255.0f / 224;
    const float red = 2 * (1 - r) * far, blue = 2 * (1 - bl) * far, green_v = -r * red / g, green_u = -bl * blue / g;
    const size_t w = n[7], h = n[8];
    for (size_t y = 0; y < h; y++) {
        const uint8_t *light = (const uint8_t *)n[1] + y * n[2], *colour = (const uint8_t *)n[3] + y / 2 * n[4];
        uint8_t *restrict to = (uint8_t *)n[5] + y * n[6];
        for (size_t x = 0; x < w; x++) {
            const float l = ((float)light[x] - low) * up + 0.5f, u = (float)colour[x & ~(size_t)1] - 128, v = (float)colour[x | 1] - 128;
            to[4 * x] = ios_byte(l + red * v);
            to[4 * x + 1] = ios_byte(l + green_v * v + green_u * u);
            to[4 * x + 2] = ios_byte(l + blue * u);
            to[4 * x + 3] = 255;
        }
    }
}

// `order`: where red, green and blue are in a px, a byte each
static inline __attribute__((always_inline)) void ios_into_light(const uint64_t *n, float r, float g, bool full, uint64_t order) {
    const size_t at = order & 3, ag = order >> 8 & 3, ab = order >> 16 & 3;
    const float bl = 1 - r - g, up = full ? 1 : 219.0f / 255, low = full ? 0 : 16, far = full ? 1 : 224.0f / 255;
    const float blues = far / (2 * (1 - bl)) / 4, reds = far / (2 * (1 - r)) / 4;
    const size_t w = n[7], h = n[8];
    for (size_t y = 0; y < h; y++) {
        const uint8_t *from = (const uint8_t *)n[5] + y * n[6];
        uint8_t *restrict light = (uint8_t *)n[1] + y * n[2];
        for (size_t x = 0; x < w; x++) {
            light[x] = ios_byte(low + 0.5f + (r * from[4 * x + at] + g * from[4 * x + ag] + bl * from[4 * x + ab]) * up);
        }
    }
    // Four px have one colour, or what there is of them at an edge.
    for (size_t y = 0; y < h; y += 2) {
        const uint8_t *a = (const uint8_t *)n[5] + y * n[6], *b = y + 1 < h ? a + n[6] : a;
        uint8_t *restrict colour = (uint8_t *)n[3] + y / 2 * n[4];
        for (size_t x = 0; x < w; x += 2) {
            const size_t i = 4 * x, j = x + 1 < w ? i + 4 : i;
            const float red = a[i + at] + a[j + at] + b[i + at] + b[j + at], green = a[i + ag] + a[j + ag] + b[i + ag] + b[j + ag];
            const float blue = a[i + ab] + a[j + ab] + b[i + ab] + b[j + ab], l = r * red + g * green + bl * blue;
            colour[x] = ios_byte(128.5f + (blue - l) * blues);
            colour[x + 1] = ios_byte(128.5f + (red - l) * reds);
        }
    }
}

// The two orders that there are mostly, each with a loop of its own
static void ios_to_light(const uint64_t *n, float r, float g, bool full, uint64_t order) {
    if ((order & 0xffffff) == 0x020100) ios_into_light(n, r, g, full, 0x020100);
    else if ((order & 0xffffff) == 0x000102) ios_into_light(n, r, g, full, 0x000102);
    else ios_into_light(n, r, g, full, order);
}

// Each byte of a px to another place: the place of each of the four, in `n[3]` and `n[4]`
static void ios_turned(const uint64_t *n) {
    const size_t w = n[7], h = n[8];
    uint32_t from[4], to[4];
    for (int i = 0; i < 4; i++) {
        from[i] = (uint32_t)(n[3] >> (8 * i) & 3) * 8;
        to[i] = (uint32_t)(n[4] >> (8 * i) & 3) * 8;
    }
    for (size_t y = 0; y < h; y++) {
        const uint8_t *restrict a = (const uint8_t *)n[1] + y * n[2];
        uint8_t *restrict b = (uint8_t *)n[5] + y * n[6];
        for (size_t x = 0; x < w; x++) {
            uint32_t px, out = 0;
            __builtin_memcpy(&px, a + 4 * x, 4);
            for (int i = 0; i < 4; i++) out |= (px >> from[i] & 255) << to[i];
            __builtin_memcpy(b + 4 * x, &out, 4);
        }
    }
}

// 0: what is done, and above its first byte the order of a px that goes to light; 1 to 6: the addresses of up to three planes, each with the bytes of a row, 7 and 8: how many px there are in a
// row and how many rows, 9 and 10: how much of the light is red and green, as the bits of a float
void ios_colours(const uint8_t *asked, size_t count) {
    uint64_t n[11];
    if (count != sizeof n) return;
    __builtin_memcpy(n, asked, sizeof n);
    uint32_t bits[2] = {(uint32_t)n[9], (uint32_t)n[10]};
    float part[2];
    __builtin_memcpy(part, bits, sizeof part);
    switch (n[0] & 255) {
    case 0: ios_turned(n); break;
    case 1: case 2: ios_from_light(n, part[0], part[1], (n[0] & 255) == 2); break;
    case 3: case 4: ios_to_light(n, part[0], part[1], (n[0] & 255) == 4, n[0] >> 8); break;
    }
}
