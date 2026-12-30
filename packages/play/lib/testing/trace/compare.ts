// Two unpacked traces of the same test, as texts without times and with ids counted from 1, and their difference: compare.ts A B [part…]. Of one alone, the text.
// Parts: test (steps), calls (before, input, log, after, console, events), snapshots, network, stacks, files.
import { execFileSync } from 'node:child_process';
import * as crypto from 'node:crypto';
import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';

const [left, right, ...wanted] = process.argv.slice(2), alone = !right || !fs.existsSync(right);
type Text = Record<string, string[]>;
function read(folder: string): Text {
  const base = path.dirname(fs.realpathSync(folder)), lines = (name: string) => (fs.existsSync(path.join(folder, name)) ? fs.readFileSync(path.join(folder, name), 'utf8').split('\n').filter(Boolean).map(line => JSON.parse(line)) : []);
  const known = new Map<string, string>(), counts: Record<string, number> = {};
  const clean = (value: any): any => (value === undefined ? undefined : JSON.parse(JSON.stringify(value).replaceAll(base, '<work>').replace(/\b(call|page|frame|browser-context|request-context|hook|fixture|pw:api|expect|test\.step|test\.attach|attach)@([0-9a-f-]+)/g, (all, kind) => {
    let name = known.get(all);
    if (!name) known.set(all, (name = `${kind}#${(counts[kind] = (counts[kind] ?? 0) + 1)}`));
    return name;
  }).replace(/https?:\/\/(localhost|127\.0\.0\.1):\d+/g, 'http://<host>').replace(/ \(?\d+(\.\d+)?ms\)?/g, ' <ms>')));
  const sorted = (value: any): any => (Array.isArray(value) ? value.map(sorted) : value && typeof value === 'object' ? Object.fromEntries(Object.keys(value).filter(key => value[key] !== undefined && value[key] !== 'undefined').sort().map(key => [key, sorted(value[key])])) : value);
  const show = (value: any) => (value === undefined ? '' : JSON.stringify(sorted(value)));
  const point = (p: any) => (p ? ` at ${Math.round(p.x)},${Math.round(p.y)}` : '');
  const text: Text = { test: [], calls: [], snapshots: [], network: [], stacks: [], files: [] };
  for (const raw of lines('test.trace')) {
    const e = clean(raw), to = text.test;
    if (e.type === 'context-options') to.push(`options ${Object.keys(e).sort()}`);
    else if (e.type === 'before') to.push(`before ${e.callId} in ${e.parentId ?? '-'} ${e.method} "${e.title}" ${show(e.params)} ${show(e.stack)} ${e.group ?? ''}`);
    else if (e.type === 'after') to.push(`after ${e.callId} ${show(e.attachments?.map((a: any) => [a.name, a.contentType, a.sha1 && 'content']))} ${show(e.annotations)} ${show(e.error)}`);
    else to.push(`${e.type} ${show({ ...e, timestamp: undefined })}`);
  }
  for (const name of fs.readdirSync(folder).sort()) {
    if (name.endsWith('trace.trace')) for (const raw of lines(name)) {
      const e = clean(raw), to = text.calls;
      if (e.type === 'context-options') to.push(`${name} options ${show({ ...e, wallTime: undefined, monotonicTime: undefined })}`);
      else if (e.type === 'before') to.push(`before ${e.callId} of ${e.stepId} ${e.class}.${e.method} ${e.title ?? ''} ${e.pageId ?? ''} ${show(e.params)} ${e.beforeSnapshot ?? ''} ${e.parentId ?? ''}`);
      else if (e.type === 'after') to.push(`after ${e.callId} ${show(e.result)} ${show(e.error && { ...e.error, stack: undefined })}${point(e.point)} ${e.afterSnapshot ?? ''}`);
      else if (e.type === 'input') to.push(`input ${e.callId}${point(e.point)} ${e.inputSnapshot ?? ''}`);
      else if (e.type === 'log') to.push(`log ${e.callId} ${e.message}`);
      else if (e.type === 'frame-snapshot') { const s = e.snapshot; text.snapshots.push(`${s.snapshotName} of ${s.callId} ${s.pageId} ${s.frameId} ${s.isMainFrame} ${s.frameUrl} ${s.doctype} ${show(s.viewport)} ${show(s.resourceOverrides)} ${show(s.html)}`); }
      else if (e.type !== 'screencast-frame') to.push(`${e.type} ${show({ ...e, time: undefined, params: e.params?.error ? { error: { ...e.params.error.error, stack: undefined } } : e.params })}`);
    }
    if (name.endsWith('trace.network')) for (const raw of lines(name)) {
      const { request: q, response: a, pageref, _frameref, ...e } = clean(raw).snapshot, names = (list: any[]) => list.map(h => h.name.toLowerCase()).sort().join();
      text.network.push(`${name} ${pageref} ${_frameref} ${q.method} ${q.url} ${q.httpVersion} ${names(q.headers)} ${show(q.queryString)} ${show(q.cookies)} ${show(q.postData)} ${q.bodySize} -> ${a.status} ${a.statusText} ${a.httpVersion} ${names(a.headers)} ${show(a.cookies)} ${show({ ...a.content, compression: undefined })} ${a.redirectURL} ${a._failureText ?? ''} ${Object.keys(e).filter(k => e[k] !== undefined).sort()} ${Object.keys(e.timings)}`);
    }
    if (name.endsWith('trace.stacks')) {
      const { files, stacks } = clean(lines(name)[0]);
      for (const [call, frames] of stacks) text.stacks.push(`${known.get(`call@${call}`) ?? '?'} ${frames.filter(([file]: any[]) => !files[file].includes('/playwright-core/')).map(([file, line, column, fn]: any[]) => `${files[file]}:${line}:${column} ${fn}`).join(' < ')}`);
    }
  }
  const specs = new Map(fs.readdirSync(base).filter(name => name.endsWith('.ts')).map(name => [fs.readFileSync(path.join(base, name), 'utf8'), name]));
  for (const name of fs.readdirSync(path.join(folder, 'resources'))) {
    const source = name.startsWith('src@') && specs.get(fs.readFileSync(path.join(folder, 'resources', name), 'utf8'));
    if (source) text.files.push(`${name === `src@${crypto.createHash('sha1').update(path.join(base, source)).digest('hex')}.txt` ? 'source' : 'WRONG NAME'} ${source}`); else if (!/^(page|src)@/.test(name)) text.files.push(name);
  }
  text.files.sort();
  return text;
}
if (alone) { const text = read(left); for (const part of right ? [right, ...wanted] : Object.keys(text)) console.log([part + ':', ...text[part]].join('\n  ')); process.exit(); }
const [a, b] = [read(left), read(right)], temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'compare-'));
let different = false;
for (const part of wanted.length ? wanted : Object.keys(a)) {
  const files = [a, b].map((text, i) => { const file = path.join(temporary, `${part}.${i}`); fs.writeFileSync(file, text[part].join('\n') + '\n'); return file; });
  try { execFileSync('diff', ['-U0', ...files]); console.log(`ok ${part}: ${a[part].length}`); } catch (error: any) { different = true; console.log(`DIFFERENT ${part}`); console.log(String(error.stdout).split('\n').slice(2).filter(line => !line.startsWith('@@')).join('\n')); }
}
fs.rmSync(temporary, { recursive: true });
process.exitCode = different ? 1 : 0;
