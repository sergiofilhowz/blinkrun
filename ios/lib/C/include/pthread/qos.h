#pragma once
#include <sys/_threads.h>
#include <sys/qos.h>
int pthread_attr_set_qos_class_np(pthread_attr_t *, qos_class_t, int);
int pthread_attr_get_qos_class_np(pthread_attr_t *, qos_class_t *, int *);
int pthread_set_qos_class_self_np(qos_class_t, int);
int pthread_get_qos_class_np(pthread_t, qos_class_t *, int *);
