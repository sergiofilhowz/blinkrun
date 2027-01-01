#include "c.h"

#include <stdatomic.h>

static atomic_bool schemes_have_origins;

void kv_net_schemes_have_origins(void) { atomic_store_explicit(&schemes_have_origins, true, memory_order_relaxed); }
bool kv_net_has_scheme_origins(void) { return atomic_load_explicit(&schemes_have_origins, memory_order_relaxed); }
