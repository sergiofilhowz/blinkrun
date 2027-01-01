// What holds for a whole process: an app has pages in web views alone, and the runner none.
#ifndef BLINKRUN_NET_C_H
#define BLINKRUN_NET_C_H

#include <stdbool.h>

void kv_net_schemes_have_origins(void);
bool kv_net_has_scheme_origins(void);

#endif
