// Writes lib/library.c, which builds the library's files into the program, and lib/test/kova_files.ts, the names of those for specs in Kova.
// Run it when a file of lib/ or of packages/blinkrun was added, renamed or removed:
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
const forKova = readdirSync(new URL('../../blinkrun/src/', root)).filter(name => /(?<!\.test)\.kova$/.test(name)).sort();
writeFileSync(new URL('test/kova_files.ts', root), `/** Written by tools/embed.mjs: the files of packages/blinkrun/src, the library for specs in Kova. */
export const kovaFiles = [${forKova.map(name => `'${name}'`).join(', ')}];
`);
walk('');
files.sort();
// By the same path that leads to them from lib/, for BLINKRUN_LIBRARY.
files.push(...forKova.map(name => `../../blinkrun/src/${name}`));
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
