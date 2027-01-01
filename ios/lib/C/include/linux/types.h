#pragma once
typedef signed char __s8;
typedef unsigned char __u8;
typedef short __s16;
typedef unsigned short __u16;
typedef int __s32;
typedef unsigned int __u32;
typedef long long __s64;
typedef unsigned long long __u64;
typedef __u16 __be16;
typedef __u16 __le16;
typedef __u32 __be32;
typedef __u32 __le32;
typedef __u64 __be64;
typedef __u64 __le64;
typedef __u16 __sum16;
typedef unsigned short __kernel_sa_family_t;
typedef struct { int val[2]; } __kernel_fsid_t;
struct __kernel_timespec { long long tv_sec, tv_nsec; };
typedef int __kernel_rwf_t;
#define __aligned_u64 __u64 __attribute__((aligned(8)))
