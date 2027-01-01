// `_Float16`: what C computes with it, and what Swift sees of it
#include <stdint.h>
#define HALF_PI 3.14159F16
struct pair { _Float16 x; uint8_t y; _Float16 z[3]; };
union both { _Float16 half; uint16_t bits; };
extern const _Float16 third;
extern _Float16 kept;
_Float16 add(_Float16 a, _Float16 b);
_Float16 from_double(double x);
_Float16 from_float(float x);
_Float16 from_long(long long x);
double to_double(_Float16 x);
unsigned char to_byte(_Float16 x);
_Float16 steps(_Float16 x);
struct pair make_pair(_Float16 x);
int decide(_Float16 x, _Float16 y);
uint64_t mix(uint32_t rounds);
int sizes(void);
static inline __attribute__((__always_inline__)) _Float16 times(_Float16 a, _Float16 b) { return a * b; }
