// Writes lib/library.c, which builds the library's files into the program. Run it when a file of lib/ was added, renamed or removed:
// node packages/play/tools/embed.mjs
import { readdirSync, writeFileSync } from 'node:fs';

const root = new URL('../lib/', import.meta.url);
const files = [];
const walk = at => {
  for (const entry of readdirSync(new URL(at, root), { withFileTypes: true })) {
    if (entry.name === 'testing' || entry.name.startsWith('.')) continue;
    if (entry.isDirectory()) walk(`${at}${entry.name}/`);
    else if (/(?<!\.d)\.(ts|js|json)$/.test(entry.name)) files.push(at + entry.name);
  }
};
walk('');
files.sort();
writeFileSync(new URL('library.c', root), `// Written by tools/embed.mjs: the library in TypeScript.
#include <stddef.h>
#include <stdint.h>
#include <string.h>

${files.map((file, i) => `static const uint8_t f${i}[] = {\n#embed "${file}"\n};`).join('\n')}

static const struct {
  const char *path;
  const uint8_t *text;
  size_t length;
} files[] = {
${files.map((file, i) => `    {"${file}", f${i}, sizeof f${i}},`).join('\n')}
};

const uint8_t *kv_library_find(const char *path, size_t *length) {
  for (size_t i = 0; i < sizeof files / sizeof *files; i++)
    if (!strcmp(files[i].path, path)) {
      *length = files[i].length;
      return files[i].text;
    }
  return NULL;
}
`);
console.log(`${files.length} files`);
