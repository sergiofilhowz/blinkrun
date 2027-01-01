#include "keep.h"
void keep_n(void *object, uint32_t n) {
    extern void *swift_retain_n(void *object, uint32_t n);
    swift_retain_n(object, n);
}
void drop_n(void *object, uint32_t n) {
    extern void swift_release_n(void *object, uint32_t n);
    swift_release_n(object, n);
}
