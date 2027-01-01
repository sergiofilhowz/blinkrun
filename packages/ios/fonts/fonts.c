// The free fonts that stand in for the system's. THIRD_PARTY_NOTICES.md says where they come from.
#include "../c.h"

static const uint8_t sans[] = {
#embed "Inter.ttf"
};
static const uint8_t mono[] = {
#embed "GeistMono.ttf"
};

const uint8_t *ios_font(uint32_t which, size_t *length) {
  static const struct { const uint8_t *at; size_t length; } files[] = {{sans, sizeof sans}, {mono, sizeof mono}};
  if (which >= sizeof files / sizeof *files) return NULL;
  *length = files[which].length;
  return files[which].at;
}
