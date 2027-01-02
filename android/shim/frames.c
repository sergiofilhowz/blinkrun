// The beat that the system's render thread asks SurfaceFlinger for. Nobody draws on that thread here, but it is started for what it does besides,
// as the web view does when it lets go of a page: it gets a beat that never comes.
#include <stdint.h>
#include <sys/eventfd.h>

#define ONE __attribute__((visibility("default")))
static int beat;

ONE void *AChoreographer_create(void) { return &beat; }
ONE int AChoreographer_getFd(const void *c) { static int fd = -1; if (fd < 0) fd = eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK); return fd; }
ONE void AChoreographer_handlePendingEvents(void *c, void *data) {}
ONE void AChoreographer_registerRefreshRateCallback(void *c, void (*f)(int64_t, void *), void *data) {}
ONE int64_t _ZN7android31AChoreographer_getFrameIntervalEPK14AChoreographer(const void *c) { return 1000000000 / 60; }
