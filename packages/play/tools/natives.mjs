// Writes src/native_table.kova: the native functions of lib/native.d.ts by number, and which function of `Host` each one is.
// Run: node packages/play/tools/natives.mjs
import { readFileSync, readdirSync, writeFileSync } from 'node:fs';

const here = new URL('..', import.meta.url);
const spec = readFileSync(new URL('lib/native.d.ts', here), 'utf8');

const body = name => {
  const start = spec.indexOf(`export interface ${name} {`);
  return spec.slice(start, spec.indexOf('\n}', start));
};
// The functions an interface declares; those that the library sets are properties with an arrow type.
const functions = text => {
  const found = [];
  for (const line of text.split('\n').slice(1)) {
    const match = /^ {2}(\w+)(<[^(]*>)?\((.*)$/.exec(line);
    if (match) found.push([match[1], count(match[3])]);
  }
  return found;
};
// How many parameters are not optional.
const count = rest => {
  let depth = 0, parameter = '', parameters = [];
  for (const c of rest.replaceAll('=>', '')) {
    if (c === ')' && depth === 0) break;
    if ('({[<'.includes(c)) depth++;
    if (')}]>'.includes(c)) depth--;
    if (c === ',' && depth === 0) { parameters.push(parameter); parameter = ''; } else parameter += c;
  }
  if (parameter.trim()) parameters.push(parameter);
  return parameters.filter(p => !/^\s*\w+\?:/.test(p)).length;
};
const snake = name => name.replace(/([a-z0-9])([A-Z])/g, '$1_$2').toLowerCase();

const groups = { '': body('Native'), fs: body('Fs'), text: body('Text'), crypto: body('Crypto'), zlib: body('Zlib'), net: body('Net'), process: body('Processes') };
const rows = [];
for (const [group, text] of Object.entries(groups)) for (const [name, length] of functions(text)) rows.push({ group, name, length });
for (const [name, length] of [['parse', 1], ['set', 3], ['domainToASCII', 1], ['domainToUnicode', 1]]) rows.push({ group: 'url', name, length });

const fn = row => snake(`${row.group ? row.group + '_' : ''}${row.name}`);
// How each function takes the host and the realm: `[-> or ., 'mut ' or nothing]`.
const written = new Map();
for (const file of readdirSync(new URL('src/', here)))
  if (file.endsWith('.kova'))
    for (const [, arrow, name, changes] of readFileSync(new URL(`src/${file}`, here), 'utf8').matchAll(/fn \(\w+: (?:mut )?Host\)(->|\.)n_(\w+)\(\s*\w+: (mut )?jsvm::Vm/g)) written.set(name, [arrow, changes ?? '']);
const call = (row, i) => {
  const [arrow, changes] = written.get(fn(row)) ?? [];
  return arrow ? `        ${i} => return try h${arrow}n_${fn(row)}(${changes}vm, args)\n` : '';
};
const missing = rows.filter(row => !written.has(fn(row)));

let out = `// Written by tools/natives.mjs from lib/native.d.ts.

import jsvm

// Each row: the group ("-" for none), the name and the number of parameters.
const ROWS: [${rows.length}]String = [
${rows.map(row => `    "${row.group || '-'} ${row.name} ${row.length}",`).join('\n')}
]

// Runs the native function in row \`which\`.
fn (h: mut Host)->run_native(vm: mut jsvm::Vm, which: u32, args: jsvm::Args) jsvm::Value!jsvm::Thrown {
    match which {
${rows.map((row, i) => call(row, i)).join('')}        _ => return throw_missing(mut vm, which)
    }
}
`;
writeFileSync(new URL('src/native_table.kova', here), out);
console.log(`${rows.length} natives, not written yet: ${missing.map(row => `${fn(row)}(${row.length})`).join(' ') || 'none'}`);
