// What the tables of `tools` are in the program: THIRD_PARTY_NOTICES.md says where they come from.
#include "../c.h"

static const uint8_t zones[] = {
#embed "zones.bin"
};

static const uint8_t locales[] = {
#embed "locales.bin"
};

static const uint8_t names[] = {
#embed "names.bin"
};

const uint8_t *text_table(uint32_t which, size_t *length) {
  static const struct { const uint8_t *at; size_t length; } all[] = {{zones, sizeof zones}, {locales, sizeof locales}, {names, sizeof names}};
  if (which >= sizeof all / sizeof *all) return 0;
  *length = all[which].length;
  return all[which].at;
}
