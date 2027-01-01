#pragma once
#include <_types.h>
typedef unsigned long pthread_t;
typedef unsigned int pthread_key_t;
typedef int pthread_once_t;
typedef volatile int pthread_spinlock_t;
struct __pthread_mutex { int __held, __kind; pthread_t __owner; int __rest[6]; };
struct __pthread_cond { int __waiting; int __rest[11]; };
struct __pthread_rwlock { int __readers, __writer; int __rest[12]; };
typedef union { struct __pthread_mutex __data; char __size[40]; long __align; } pthread_mutex_t;
typedef union { struct __pthread_cond __data; char __size[48]; long __align; } pthread_cond_t;
typedef union { struct __pthread_rwlock __data; char __size[56]; long __align; } pthread_rwlock_t;
typedef union { char __size[4]; int __align; } pthread_mutexattr_t;
typedef union { char __size[4]; int __align; } pthread_condattr_t;
typedef union { char __size[8]; long __align; } pthread_rwlockattr_t;
typedef union pthread_attr_t { char __size[56]; long __align; } pthread_attr_t;
typedef union { char __size[32]; long __align; } pthread_barrier_t;
typedef union { char __size[4]; int __align; } pthread_barrierattr_t;
