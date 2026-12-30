// Everything that a test can see of the files of a page, context after context, against a server that answers questions with a
// 304. Writes it to OUT/seen.json, and what the server was asked to OUT/asked.json: `check_bodies.sh` compares the runs.
import { test, type Browser, type BrowserContextOptions, type Page } from '@playwright/test';
import { mkdirSync, writeFileSync } from 'node:fs';
import http from 'node:http';
import { gzipSync } from 'node:zlib';

const OUT = process.env.OUT!;
const PIXEL = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');
const long = (text: string) => text + '\n//' + 'padding '.repeat(400);

type File = { type: string; body: (q: http.IncomingMessage) => string | Buffer; headers?: Record<string, string>; gzip?: boolean; tag?: (q: http.IncomingMessage) => string | undefined };
let version = 1;
const script = 'text/javascript';
const files: Record<string, File> = {
  '/': { type: 'text/html', body: () => `<!doctype html><link rel=modulepreload href=/lib.js><link rel=stylesheet href=/style.css>
<script src=/classic.js></script><script src=/private.js></script><script src=/nostore.js></script><script src=/cookie.js></script>
<script src=/user.js></script><script src=/varied.js></script><script src=/untagged.js></script><script src=/dated.js></script>
<script src=/moved.js></script><script src=/missing.js></script><script src=/changing.js></script><script type=module src=/main.js></script>
<img src=/pixel.png><p style="font-family: Some">text</p>` },
  '/main.js': { type: script, gzip: true, body: () => long(`import { lib } from '/lib.js'; import('/lazy.js').then(async m => {
  await document.fonts.ready; const got = await (await fetch('/api.json')).json(); window.seen.push(lib, m.lazy, 'api ' + got.n); window.ready = true; })`) },
  '/lib.js': { type: script, gzip: true, body: () => long(`export const lib = 'lib'`), headers: { 'Cache-Control': 'no-cache' } },
  '/lazy.js': { type: script, gzip: true, body: () => long(`export const lazy = 'lazy'`) },
  '/style.css': { type: 'text/css', gzip: true, body: () => `@font-face { font-family: Some; src: url(/font.woff2) } p { color: rgb(1, 2, 3) }` },
  '/font.woff2': { type: 'font/woff2', body: () => Buffer.from('no font at all') },
  '/pixel.png': { type: 'image/png', body: () => PIXEL },
  '/classic.js': { type: script, body: () => `window.seen = ['classic']` },
  '/private.js': { type: script, body: () => `seen.push('private')`, headers: { 'Cache-Control': 'private, max-age=0' } },
  '/nostore.js': { type: script, body: () => `seen.push('nostore')`, headers: { 'Cache-Control': 'no-store' } },
  '/cookie.js': { type: script, body: () => `seen.push('cookie')`, headers: { 'Set-Cookie': 'from=file; Path=/' } },
  // Another file for each user, as the tag says; it doesn't say `Vary`.
  '/user.js': { type: script, body: q => `seen.push('user ${who(q)}')`, tag: q => `"${who(q)}"` },
  '/varied.js': { type: script, body: q => `seen.push('language ${q.headers['x-lang'] ?? 'none'}')`, headers: { Vary: 'X-Lang' }, tag: () => '"one for all"' },
  '/untagged.js': { type: script, body: () => `seen.push('untagged')`, tag: () => undefined },
  '/dated.js': { type: script, body: () => `seen.push('dated')`, headers: { 'Last-Modified': 'Sat, 26 Dec 2026 23:55:11 GMT' } },
  '/changing.js': { type: script, gzip: true, body: () => `seen.push('changing ${version}')`, tag: () => `W/"v${version}"` },
  '/api.json': { type: 'application/json', body: () => `{"n": ${version}}` },
};
const who = (q: http.IncomingMessage) => /who=(\w+)/.exec(q.headers.cookie ?? '')?.[1] ?? 'nobody';

const asked: string[] = [], times: Record<string, number> = {};
const server = http.createServer((q, r) => {
  const note = (status: number) => asked.push(`${status} ${q.method} ${q.url}${q.headers['if-none-match'] ? ' if-none-match ' + q.headers['if-none-match'] : ''}${q.headers['if-modified-since'] ? ' if-modified-since' : ''}`);
  if (q.url === '/moved.js') { note(302); r.writeHead(302, { Location: '/classic.js?moved', ETag: '"moved"' }); return r.end(); }
  const file = files[q.url!.replace(/\?.*/, '')];
  if (!file) { note(404); r.writeHead(404, { 'Content-Type': script, ETag: '"nothing"' }); return r.end('nothing'); }
  const body = Buffer.from(file.body(q) as any);
  const tag = file.tag ? file.tag(q) : `W/"${body.length}-${q.url}"`;
  r.setHeader('X-Answer', times[q.url!] = (times[q.url!] ?? 0) + 1);
  if (file.headers?.Vary) r.setHeader('Vary', file.headers.Vary);
  if (tag && q.headers['if-none-match'] === tag) { note(304); r.writeHead(304, { ETag: tag }); return r.end(); }
  note(200);
  r.setHeader('Content-Type', file.type);
  for (const [k, v] of Object.entries(file.headers ?? {})) r.setHeader(k, v);
  if (tag) r.setHeader('ETag', tag);
  if (file.gzip && /gzip/.test(q.headers['accept-encoding'] as string ?? '')) { r.setHeader('Content-Encoding', 'gzip'); r.writeHead(200); r.write(gzipSync(body)); return r.end(); }
  r.setHeader('Content-Length', body.length); r.writeHead(200); r.end(body);
});

const DATE = /\w{3}, \d\d \w{3} \d{4} [\d:]{8} GMT/;
const steady = (headers: { name: string; value: string }[]) => headers.map(h => h.name.toLowerCase() === 'date' ? 'date: ' + DATE.test(h.value) : `${h.name}: ${h.value}`);

// Everything of one page: what the test hears, in order for each file, and what the page itself knows.
async function look(page: Page, address: string, go = () => page.goto(address)) {
  const heard: Record<string, any[]> = {}, waits: Promise<any>[] = [];
  const tell = (url: string, what: any) => (heard[url.replace(address, '/')] ??= []).push(what);
  const on = {
    request: (q: any) => tell(q.url(), ['request', q.method(), q.resourceType(), q.headers()]),
    response: (r: any) => {
      const place: any = ['response', r.status(), r.statusText(), r.fromServiceWorker(), r.headers()]; tell(r.url(), place);
      waits.push((async () => {
        // Chromium never ends some that a reload takes from its memory.
        if (await Promise.race([r.finished().then(() => true), new Promise(k => setTimeout(k, 1500))]) !== true) { place.push('never finished'); return; }
        // Whether a connection was free is a matter of luck.
        const q = r.request(), t = q.timing();
        place.push(steady(await r.headersArray()), await q.headersArray(), await q.sizes(), Object.fromEntries(Object.entries(t).filter(([k]) => !/domain|connect/i.test(k)).map(([k, v]) => [k, (v as number) >= 0])),
          await r.body().then(b => b.toString('base64').slice(0, 200), e => String(e.message)), await r.serverAddr());
        delete place[4].date;
      })());
    },
    requestfinished: (q: any) => tell(q.url(), ['requestfinished']),
    requestfailed: (q: any) => tell(q.url(), ['requestfailed', q.failure()]),
    console: (m: any) => tell('console', m.text()),
  };
  for (const [name, f] of Object.entries(on)) page.on(name as any, f);
  await go();
  await page.waitForFunction(() => (window as any).ready);
  await Promise.all(waits);
  for (const [name, f] of Object.entries(on)) page.off(name as any, f);
  const page_ = await page.evaluate(() => ({
    seen: (window as any).seen, color: getComputedStyle(document.querySelector('p')!).color, width: document.images[0].naturalWidth, cookie: document.cookie,
    entries: (performance.getEntriesByType('resource') as any[]).map(e => [e.name.replace(location.origin, ''), e.initiatorType, e.transferSize, e.encodedBodySize, e.decodedBodySize, e.responseStatus, e.nextHopProtocol, e.contentType, e.deliveryType]).sort((a, b) => a[0] < b[0] ? -1 : 1),
  }));
  return { heard, page: page_ };
}

test('what a test sees', async ({ browser }) => {
  await new Promise<void>(k => server.listen(Number(process.env.PORT), '127.0.0.1', k));
  const address = `http://127.0.0.1:${process.env.PORT}/`, seen: Record<string, any> = {};
  const visit = async (name: string, options: BrowserContextOptions & { who?: string }, prepare?: (page: Page) => Promise<any>, after?: (page: Page) => Promise<any>) => {
    asked.push(`-- ${name}`);
    const { who, ...rest } = options, context = await (browser as Browser).newContext(rest);
    if (who) await context.addCookies([{ name: 'who', value: who, url: address }]);
    const page = await context.newPage();
    await prepare?.(page);
    seen[name] = await look(page, address);
    if (after) seen[name + ', then'] = await after(page);
    await context.close();
  };
  await visit('first', { who: 'ann' });
  await visit('second, another user', { who: 'bob' });
  await visit('the same user again, and a reload', { who: 'bob' }, undefined, page => look(page, address, () => page.reload()));
  version = 2;
  await visit('the file changed', { who: 'ann' }, undefined, async page => { version = 3; return look(page, address, () => page.reload()); });
  await visit('headers of the test', { extraHTTPHeaders: { 'X-Lang': 'pt' } });
  await visit('conditions of the test', { extraHTTPHeaders: { 'Cache-Control': 'no-cache' } });
  await visit('routes', {}, async page => {
    await page.route('**/lib.js', r => r.continue());
    await page.route('**/lazy.js', r => r.fulfill({ contentType: script, headers: { ETag: 'W/"faked"' }, body: `export const lazy = 'faked'` }));
    await page.route('**/classic.js', async r => { const got = await r.fetch(); await r.fulfill({ response: got }); });
  });
  await visit('after the routes', {});
  mkdirSync(OUT, { recursive: true });
  writeFileSync(`${OUT}/seen.json`, JSON.stringify(seen, null, 1));
  writeFileSync(`${OUT}/asked.json`, JSON.stringify(asked, null, 1));
  server.close();
});
