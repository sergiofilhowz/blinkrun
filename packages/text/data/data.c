// What the tables of `tools` are in the program: THIRD_PARTY_NOTICES.md says where they come from.
#include "../c.h"
#include <stdlib.h>
#include <string.h>

static const uint8_t zones[] = {
#embed "zones.bin"
};

static const uint8_t locales[] = {
#embed "locales.bin"
};

static const uint8_t trees[] = {
#embed "trees.bin"
};

static const uint8_t words[] = {
#embed "words.bin"
};

static const uint8_t names[] = {
#embed "names.bin"
};

static const uint8_t orders[] = {
#embed "orders.bin"
};

static const uint8_t kinds[] = {
#embed "kinds.bin"
};

static const uint8_t rules[] = {
#embed "rules.bin"
};

const uint8_t *text_table(uint32_t which, size_t *length) {
  static const struct { const uint8_t *at; size_t length; } all[] = {{zones, sizeof zones}, {locales, sizeof locales}, {trees, sizeof trees}, {words, sizeof words}, {names, sizeof names}, {orders, sizeof orders}, {kinds, sizeof kinds}, {rules, sizeof rules}};
  if (which >= sizeof all / sizeof *all) return 0;
  *length = all[which].length;
  return all[which].at;
}

uint8_t *text_kept_all[TEXT_KEPT];

const uint8_t *text_kept(uint32_t which) { return which < TEXT_KEPT ? __atomic_load_n(&text_kept_all[which], __ATOMIC_ACQUIRE) : 0; }

void text_keep(uint32_t which, const uint8_t *bytes, size_t length) {
  uint8_t *none = 0, *own = which < TEXT_KEPT ? malloc(length) : 0;
  if (!own) return;
  memcpy(own, bytes, length);
  if (!__atomic_compare_exchange_n(&text_kept_all[which], &none, own, 0, __ATOMIC_ACQ_REL, __ATOMIC_ACQUIRE)) free(own);
}
