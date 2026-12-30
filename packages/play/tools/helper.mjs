// Writes src/browser/{helper,clock}_source.kova from helper.js and clock.js: a program of Kova carries them as texts.
// Run after every change of the two: node packages/play/tools/helper.mjs
import { readFileSync, writeFileSync } from 'node:fs';

const folder = new URL('../src/browser/', import.meta.url);
const text = line => `"${line.trim().replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('${', '\\${')}\\n"`;
for (const name of ['helper', 'clock']) {
  const lines = readFileSync(new URL(`${name}.js`, folder), 'utf8').trimEnd().split('\n').filter(line => line.trim() && !line.startsWith('//'));
  writeFileSync(new URL(`${name}_source.kova`, folder), `// Written by tools/helper.mjs from ${name}.js.

const ${name.toUpperCase()}_LINES: [${lines.length}]String = [
${lines.map(line => `    ${text(line)},`).join('\n')}
]
`);
}
