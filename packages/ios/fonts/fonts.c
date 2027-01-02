// The free fonts that stand in for the system's. THIRD_PARTY_NOTICES.md says where they come from.
#include "../c.h"

static const uint8_t sans[] = {
#embed "Inter.ttf"
};
static const uint8_t mono[] = {
#embed "GeistMono.ttf"
};
// Cut by tools/serifs.py out of Source Serif 4, Noto Serif (the slanted ones) and Liberation Serif.
static const uint8_t serif[] = {
#embed "Serif.woff"
};
static const uint8_t serif_italic[] = {
#embed "SerifItalic.woff"
};
static const uint8_t roman[] = {
#embed "Roman.woff"
};
static const uint8_t roman_bold[] = {
#embed "RomanBold.woff"
};
static const uint8_t roman_italic[] = {
#embed "RomanItalic.woff"
};
static const uint8_t roman_bold_italic[] = {
#embed "RomanBoldItalic.woff"
};

// Where the ink of an iPhone's own letters is: see Places.md. Without the file letters are where their own font has them.
#if __has_embed("Places.bin") == 1
static const uint8_t places[] = {
#embed "Places.bin"
};
#define PLACES places, sizeof places
#else
#define PLACES NULL, 0
#endif

const uint8_t *ios_font(uint32_t which, size_t *length) {
  static const struct { const uint8_t *at; size_t length; } files[] = {
      {sans, sizeof sans},   {mono, sizeof mono},
      {serif, sizeof serif}, {serif_italic, sizeof serif_italic},
      {roman, sizeof roman}, {roman_italic, sizeof roman_italic},
      {roman_bold, sizeof roman_bold}, {roman_bold_italic, sizeof roman_bold_italic},
      {PLACES}};
  if (which >= sizeof files / sizeof *files) return NULL;
  *length = files[which].length;
  return files[which].at;
}
