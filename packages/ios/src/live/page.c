#include "../../c.h"

static const uint8_t page[] = {
#embed "page.html"
};

const uint8_t *ios_page(size_t *length) {
  *length = sizeof page;
  return page;
}
