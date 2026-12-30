/** `toMatchAriaSnapshot()` with `--update-snapshots`: new texts for the literals in the specs, as a patch or in place. (See NOTICE.) */
import { cyan, dim } from '../client/colors.ts';
import { library } from '../node/errors.ts';
import * as path from '../node/path.ts';
import type { Config } from '../test/config.ts';
import { exists, writeFile } from '../test/util.ts';
import type { Reporters } from './reporters/all.ts';

const N = globalThis.__blinkrun;
interface Change { start: number; end: number; text: string }

/** The first argument of the call whose name begins at `at`, when it is a string or a template. */
function literalOf(source: string, at: number): [number, number] | null {
  const open = /^[\w$]+\s*(?:<[^>]*>\s*)?\((?:\s|\/\/[^\n]*\n|\/\*[^]*?\*\/)*/.exec(source.slice(at, at + 2000));
  if (!open) return null;
  const start = at + open[0].length, mark = source[start];
  if (mark !== '"' && mark !== "'" && mark !== '`') return null;
  for (let i = start + 1; i < source.length; i++) { if (source[i] === '\\') i++; else if (source[i] === mark) return [start, i + 1]; }
  return null;
}
interface Hunk { from: number; to: number; gone: string[]; added: string[] }
/** Rows that go and what comes in their place; changes that touch the same rows are one. */
function hunksOf(before: string, changes: Change[]): Hunk[] {
  const old = before.split('\n'), rowAt = (at: number) => before.slice(0, at).split('\n').length - 1, groups: { from: number; to: number; start: number; end: number; text: string }[] = [];
  for (const { start, end, text } of changes) {
    const from = rowAt(start), to = rowAt(end), last = groups.at(-1);
    if (last && from - last.to <= 6) { last.text += before.slice(last.end, start) + text; last.end = end; last.to = to; } else groups.push({ from, to, start, end, text });
  }
  return groups.map(({ from, to, start, end, text }) => {
    const lineEnd = before.indexOf('\n', end);
    return { from, to, gone: old.slice(from, to + 1), added: (before.slice(before.lastIndexOf('\n', start - 1) + 1, start) + text + before.slice(end, lineEnd < 0 ? undefined : lineEnd)).split('\n') };
  });
}
function patch(name: string, before: string, hunks: Hunk[]): string {
  const old = before.split('\n'), lines = [`diff --git a/${name} b/${name}`, `--- a/${name}`, `+++ b/${name}`];
  let shift = 0;
  if (old.at(-1) === '') old.pop();
  for (const { from, to, gone, added } of hunks) {
    const above = old.slice(Math.max(0, from - 3), from), below = old.slice(to + 1, to + 4), row = from - above.length + 1, context = above.length + below.length;
    lines.push(`@@ -${row},${context + gone.length} +${row + shift},${context + added.length} @@`, ...above.map(l => ' ' + l), ...gone.map(l => '-' + l), ...added.map(l => '+' + l), ...below.map(l => ' ' + l));
    shift += added.length - gone.length;
  }
  return lines.join('\n') + '\n';
}
function replaced(before: string, hunks: Hunk[]): string {
  const rows = before.split('\n');
  for (const { from, gone, added } of [...hunks].reverse()) rows.splice(from, gone.length, ...added);
  return rows.join('\n');
}
/** Each run of rows that differs, both ways. (A run of new rows alone stands where the old ones would: so does Playwright.) */
function conflicts(before: string, after: string): string {
  const parts: [number, string[]][] = [], end = '>>>>>>> SNAPSHOT';
  for (const [kind, row] of library('expect/diff.ts').linesRaw(before.split('\n'), after.split('\n'))) if (parts.at(-1)?.[0] === kind) parts.at(-1)![1].push(row); else parts.push([kind, [row]]);
  const rows: string[] = [];
  let open = false;
  for (const [kind, lines] of parts) {
    if (kind === 0) { if (open) rows.push(end); open = false; rows.push(...lines); }
    else if (kind === 1 && open) { rows.push(...lines, end); open = false; }
    else { rows.push('<<<<<<< HEAD', ...lines, '======='); open = true; }
  }
  if (open) rows.push(end);
  return rows.join('\n');
}

export function applyRebaselines(config: Config, outputDir: string, reporters: Reporters) {
  const { updateSnapshots, updateSourceMethod: method } = config.config, files = new Map<string, any[]>();
  if (updateSnapshots === 'none' || !reporters.rebaselines.length) return;
  for (const each of reporters.rebaselines) { const of = files.get(each.location.file); if (of) of.push(each); else files.set(each.location.file, [each]); }
  const names: string[] = [], patches: string[] = [];
  for (const file of [...files.keys()].sort()) {
    const source = N.text.decode(N.fs.readFile(file), 'utf8'), rows = source.split('\n'), found = new Map<number, Change>();
    for (const { location, text } of files.get(file)!) {
      const literal = literalOf(source, rows.slice(0, location.line - 1).reduce((sum, row) => sum + row.length + 1, 0) + location.column - 1);
      if (literal && !found.has(literal[0])) found.set(literal[0], { start: literal[0], end: literal[1], text: text.replace(/\{indent\}/g, /^\s*/.exec(rows[location.line - 1])![0]) });
    }
    const changes = [...found.values()].sort((a, b) => a.start - b.start);
    if (!changes.length) continue;
    names.push(path.relative(N.process.cwd(), file));
    const hunks = hunksOf(source, changes);
    if (method !== 'patch') { const after = replaced(source, hunks); writeFile(file, method === '3way' ? conflicts(source, after) : after); continue; }
    let root = path.dirname(file);
    while (!exists(path.join(root, '.git'))) { const up = path.dirname(root); if (up === root) { root = N.process.cwd(); break; } root = up; }
    patches.push(patch(path.relative(root, file), source, hunks));
  }
  if (!names.length) return;
  reporters.onStdErr(`\nNew baselines created for:\n\n${names.map(name => '  ' + dim(name)).join('\n')}\n`);
  if (method !== 'patch') return;
  const file = path.join(outputDir, 'rebaselines.patch');
  writeFile(file, patches.join(''));
  reporters.onStdErr(`\n  ${cyan('git apply ' + path.relative(N.process.cwd(), file))}\n`);
}
