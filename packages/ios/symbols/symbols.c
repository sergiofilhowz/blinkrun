// What is known of the system's symbols: tools/symbols.py says how it is packed.
#include "../c.h"

static const uint8_t table[] = {
#embed "table.bin"
};

const uint8_t *ios_symbols(size_t *length) {
  *length = sizeof table;
  return table;
}
