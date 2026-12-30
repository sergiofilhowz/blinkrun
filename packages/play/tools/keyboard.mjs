// Writes src/browser/layout_table.kova from Playwright's US keyboard layout.
// Run: node packages/play/tools/keyboard.mjs <playwright-core>/lib/server/usKeyboardLayout.js
import { createRequire } from 'node:module';
import { resolve } from 'node:path';
import { writeFileSync } from 'node:fs';

const { USKeyboardLayout: layout } = createRequire(import.meta.url)(resolve(process.argv[2]));
const text = value => String(value).replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('\r', '\\r');
const rows = Object.entries(layout).map(([code, k]) =>
  [code, k.key, k.keyCodeWithoutLocation ?? k.keyCode ?? 0, k.shiftKey ?? '', k.text ?? (k.key.length === 1 ? k.key : ''), k.location ?? 0].map(text).join('\\t'));
writeFileSync(new URL('../src/browser/layout_table.kova', import.meta.url), `// Written by tools/keyboard.mjs from Playwright's usKeyboardLayout.js.

// Each row, with tabs between: code, key, its number for the page, the key with shift, what it types, location.
const LAYOUT: [${rows.length}]String = [
${rows.map(row => `    "${row}",`).join('\n')}
]
`);
console.log(`${rows.length} keys`);
