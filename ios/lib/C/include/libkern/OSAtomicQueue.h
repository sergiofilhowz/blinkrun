#pragma once
#include <stddef.h>
// The last in is the first out.
typedef volatile struct {
    void *opaque1;
    long opaque2;
} __attribute__((aligned(16))) OSQueueHead;
#define OS_ATOMIC_QUEUE_INIT {0, 0}
typedef volatile struct {
    void *opaque1;
    void *opaque2;
    int opaque3;
} __attribute__((aligned(16))) OSFifoQueueHead;
#define OS_ATOMIC_FIFO_QUEUE_INIT {0, 0, 0}
void OSAtomicEnqueue(OSQueueHead *list, void *item, size_t offset);
void *OSAtomicDequeue(OSQueueHead *list, size_t offset);
void OSAtomicFifoEnqueue(OSFifoQueueHead *list, void *item, size_t offset);
void *OSAtomicFifoDequeue(OSFifoQueueHead *list, size_t offset);
