#pragma once
#include <AvailabilityMacros.h>
#include <TargetConditionals.h>
#define PRAGMA_ONCE 1
#define PRAGMA_STRUCT_ALIGN 1
#define CALLBACK_API(type, name) type(*name)
#define EXTERN_API(type) extern type
#define EXTERN_API_C(type) extern type
