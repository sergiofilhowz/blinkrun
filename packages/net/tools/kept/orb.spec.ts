// Which answers of another origin Chromium keeps from a page (opaque response blocking), and what a test hears of them.
import { test, type Page } from '@playwright/test';
import { appendFileSync } from 'fs';
import { createServer, type RequestListener, type Server, type ServerResponse } from 'http';
import { gzipSync } from 'zlib';

const port = +process.env.PORT!;
const NEAR = `http://localhost:${port}`;
const FAR = `http://127.0.0.1:${port}`;
// Another origin of the same site: its cookies count.
const BESIDE = `http://localhost:${port + 1}`;
const say = (file: string, line: string) => appendFileSync(`${process.env.OUT}/${file}.txt`, line + '\n');
const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');

const types = ['', 'oops', '*/*', '/', 'text/', 'text/javascript', 'application/x-javascript', 'text/css', 'TEXT/CSS', 'text/html', 'TEXT/HTML; charset=utf-8', 'text/html,', 'text/plain', 'text/xml', 'application/xml', 'application/xhtml+xml', 'application/atom+xml', 'image/svg+xml', 'application/dash+xml',
  'application/json', 'text/json', 'application/ld+json', 'application/json+protobuf', 'application/manifest+json', 'application/octet-stream', 'application/pdf', 'application/zip', 'application/gzip', 'application/x-gzip', 'application/x-protobuf', 'application/protobuf', 'text/event-stream', 'text/csv', 'text/markdown', 'text/vtt',
  'application/msword', 'APPLICATION/MSWORD', 'application/vnd.ms-excel', 'application/vnd.ms-excel.sheet.macroEnabled.12', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'multipart/signed', 'multipart/byteranges', 'multipart/form-data', 'image/png', 'image/x-unknown', 'audio/mpeg', 'video/mp4', 'application/ogg', 'application/vnd.apple.mpegurl', 'application/x-mpegurl', 'font/woff2', 'application/wasm', 'application/x-www-form-urlencoded'];
const pad = (text: string, size: number) => ' '.repeat(size - text.length) + text;
const bodies: (string | Buffer)[] = ['', ' ', 'globalThis.ran = 1', '<!doctype html><p>gone', '<!DOCTYPE HTML', '<!doctype htm', '<!doctype svg>', '\n\t <html>', '\f<html>', '\ufeff<html>', '<', '<a', '<B', '<bogus>', '<h2>', '<h1', '<span>', '<svg/>', '<!-- x --><p>', '<!-- x -->\n<p>', '<!-- x --> y\n<p>', '<!-- x -->\u2028<p>', '<!-- x\n<p>', '<!-- a -->\n<!-- b -->\n<div>',
  '<!-- a -->\nx = 1', '<?xml version="1.0"?><a/>', ' <?xml', '<?XML', '<?xm', '{"a":1}', ' { "a" : 1 }', '{"a"', '{"a" 1}', '{a:1}', '{\'a\':1}', '{}', '[1]', '[{"a":1}]', '"a"', '{"a\\"b":1}', '{"a\\', ')]}\'\n{}', ')]}\',', ')]}', ' )]}\'', '{}&&x', '{} &&x', '{}  &&x', 'for(;;);x', 'for (;;);x', 'for(;;){}', 'while(1);x', 'while (1);x', 'while(1){}', 'for(',
  png, 'GIF89a', Buffer.from('<a>xftypisom'), Buffer.from('<p >moov'), 'BM<html>', '#define x', pad('<html>', 1023), pad('<html>', 1024), pad('<html>', 1025), pad('<html>', 1029), pad('<html>', 1030), pad('{"a":1}', 1024), pad('{"a":1}', 1029), Buffer.from('<\0h\0t\0m\0l\0>\0'), '%PDF-1.4 <html>'];
// Bodies at random from pieces that the sniffers know.
let seed = 11;
const next = (n: number) => { seed = (Math.imul(seed, 1103515245) + 12345) & 0x7fffffff; return (seed >> 8) % n; };
const pieces = ['<', '!--', '<!--', '-->', '--', '>', 'html', '<html', '<p', '<b', '<!doctype html', '<?xml', ' ', '\n', '\r', '\t', '\u2028', '\u2029', '\u20ac', '{', '}', '"', '"a"', ':', '\\', '\\"', ')]}\'', 'for(;;);', 'while(1);', '&&', 'x', '1', '<script', '<SCRIPT', 'ftyp', '\0'];
const chance: string[] = [];
for (let i = 0; i < 4000; i++) { let text = ''; for (let n = 1 + next(7); n > 0; n--) text += pieces[next(pieces.length)]; chance.push(text); }

type Answer = (r: ServerResponse, ask: { headers: Record<string, any>; url: URL; method: string }) => void;
const send = (type: string, body: string | Buffer, more: Record<string, string> = {}, status = 200): Answer => (r) => { r.writeHead(status, { ...(type && { 'content-type': type }), ...more }); r.end(body); };
const HTML = '<!doctype html><p>gone';
const listen = (at: number, handler: RequestListener) => new Promise<Server>((done) => { const server = createServer(handler).listen(at, () => done(server)); });

test('which answers are kept from the page', async ({ page }) => {
  test.setTimeout(300000);
  const server = await listen(port, (q, r) => {
    const u = new URL(q.url!, 'http://x'), g = (n: string) => u.searchParams.get(n);
    if (u.pathname === '/') return send('text/html', '<!doctype html><body>')(r, null as any);
    if (g('t')) { const type = types[+g('t')!]; if (type) r.setHeader('content-type', type); }
    if (g('n')) r.setHeader('x-content-type-options', g('n')!);
    r.setHeader('cache-control', 'no-store'); r.statusCode = +(g('s') ?? 200);
    r.end(g('c') ? chance[+g('c')!] : bodies[+g('b')!]);
  });
  const blocked = new Set<string>(), other = new Set<string>();
  page.on('requestfailed', (r) => (r.failure()!.errorText === 'net::ERR_BLOCKED_BY_ORB' ? blocked : other).add(new URL(r.url()).search));
  await page.goto(NEAR + '/');
  const ask = async (list: string[]) => {
    for (let at = 0; at < list.length; at += 200)
      await page.evaluate((list) => Promise.all(list.map((src) => new Promise((done) => { const it = new Image(); it.onload = it.onerror = done; it.src = src; }))), list.slice(at, at + 200).map((q) => `${FAR}/a${q}`));
    await page.waitForTimeout(50);
    const out = list.map((q) => (blocked.has(q) ? 'B' : other.has(q) ? '?' : '.')).join(''); blocked.clear(); other.clear(); return out;
  };
  for (const n of ['', 'nosniff']) for (let t = 0; t < types.length; t++) say('orb', `${JSON.stringify(types[t])} ${n}: ${await ask(bodies.map((_, b) => `?t=${t}&b=${b}${n && '&n=' + n}`))}`);
  for (const s of [201, 204, 206, 300, 304, 400, 404, 500]) for (const type of ['', 'text/html', 'text/javascript', 'text/csv', 'text/css']) say('orb', `${s} ${type}: ${await ask(bodies.map((_, b) => `?t=${types.indexOf(type)}&b=${b}&s=${s}`))}`);
  for (const n of ['NoSniff', ' nosniff ', 'nosniff, nosniff', 'sniff', 'nosniff;']) say('orb', `${n}: ${await ask(['text/plain', 'text/html', 'application/json', 'text/csv', 'text/css'].map((type) => `?t=${types.indexOf(type)}&b=2&n=${encodeURIComponent(n)}`))}`);
  for (let at = 0; at < chance.length; at += 100) {
    const out = await ask(chance.slice(at, at + 100).map((_, i) => `?t=${types.indexOf('text/plain')}&c=${at + i}`));
    say('orb', `chance ${at}: ${out}`);
  }
  server.closeAllConnections(); await new Promise((done) => server.close(done));
});

test('what a test hears of them', async ({ browser }) => {
  test.setTimeout(120000);
  let hits: string[] = [], cut: string[] = [];
  const answers: Record<string, Answer> = {
    '/': send('text/html', '<!doctype html><body>'),
    '/html': send('text/html', HTML, { 'x-more': '1' }), '/gone': send('text/html', HTML, {}, 404), '/csv': send('text/csv', 'a,b'), '/js': send('text/javascript', 'globalThis.ran = 1'), '/json': send('text/javascript', '{"a":1}'),
    '/kept': send('text/html', HTML, { 'cache-control': 'max-age=100', 'access-control-allow-origin': '*' }), '/kept2': send('text/html', HTML, { 'cache-control': 'max-age=100' }), '/kept3': send('text/html', HTML, { 'cache-control': 'max-age=100' }),
    '/etag': (r, q) => (q.headers['if-none-match'] ? send('', '', { etag: '"1"' }, 304) : send('text/html', HTML, { etag: '"1"', 'access-control-allow-origin': '*', 'cache-control': 'no-cache' }))(r, q),
    '/cookie': send('text/html', HTML, { 'set-cookie': 'seen=1' }), '/gzip': send('text/html', gzipSync(HTML), { 'content-encoding': 'gzip' }),
    '/login': (r, q) => (q.headers.authorization ? send(q.url.search.includes('img') ? 'image/png' : 'text/javascript', q.url.search.includes('img') ? png : 'globalThis.ran = 1') : send('text/html', HTML, { 'www-authenticate': 'Basic realm="x"' }, 401))(r, q),
    '/away': (r) => { r.writeHead(302, { location: FAR + '/html', 'content-type': 'text/html' }); r.end(HTML); }, '/back': (r) => { r.writeHead(302, { location: NEAR + '/html' }); r.end(); }, '/nowhere': (r) => { r.writeHead(302, { 'content-type': 'text/html' }); r.end(HTML); },
    '/range': (r, q) => (hits.filter((h) => h.startsWith('/range')).length > 1 ? send('application/octet-stream', 'rest', { 'content-range': 'bytes 5-8/9' }, 206) : send('application/octet-stream', 'ID3xxxxxxxxxxxxxxxxxx'))(r, q),
    '/middle': send('application/octet-stream', 'rest', { 'content-range': 'bytes 5-8/9' }, 206), '/middle-js': send('text/javascript', 'rest', { 'content-range': 'bytes 5-8/9' }, 206), '/middle-video': send('video/mp4', 'rest', { 'content-range': 'bytes 5-8/9' }, 206), '/first': send('application/octet-stream', 'rest', { 'content-range': 'bytes 0-3/9' }, 206), '/star': send('application/octet-stream', 'rest', { 'content-range': 'bytes 5-8/*' }, 206), '/empty': send('text/plain', '', { 'content-length': '0' }), '/odd': send('application/octet-stream', 'rest', { 'content-range': 'bytes 5-8/3' }, 206),
    '/slow': (r) => { r.writeHead(200, { 'content-type': 'text/html' }); r.write('<!-- x'); setTimeout(() => r.write(' -->\n<ht'), 60); setTimeout(() => r.end('ml>'), 120); },
    '/slow-js': (r) => { r.writeHead(200, { 'content-type': 'text/html' }); r.write('<'); setTimeout(() => r.end('x>'), 60); },
    '/broken': (r) => { r.writeHead(200, { 'content-type': 'text/html', 'content-length': '99' }); r.write('<'); setTimeout(() => r.socket!.destroy(), 60); },
    '/broken-js': (r) => { r.writeHead(200, { 'content-type': 'text/javascript', 'content-length': '99' }); r.write('globalThis.ran = 1'); setTimeout(() => r.socket!.destroy(), 60); },
    '/endless': (r) => { r.writeHead(200, { 'content-type': 'text/html' }); r.write(HTML); const t = setInterval(() => r.write('x'.repeat(100)), 20); const end = setTimeout(() => { clearInterval(t); r.end(); }, 1500); r.socket!.on('close', () => { if (!r.writableEnded) cut.push('/endless'); clearInterval(t); clearTimeout(end); }); },
  };
  const servers = await Promise.all([port, port + 1].map((at) => listen(at, (q, r) => {
    const url = new URL(q.url!, 'http://x'); hits.push(url.pathname + url.search);
    (answers[url.pathname] ?? send('text/plain', '', {}, 404))(r, { headers: q.headers, url, method: q.method! });
  })));
  const heard: string[] = [], lines: string[] = [];
  const short = (u: string) => u.replaceAll(FAR, 'far:').replaceAll(BESIDE, 'beside:').replaceAll(NEAR, 'near:');
  const open = async (more: any = {}) => {
    const context = await browser.newContext(more), page = await context.newPage();
    page.on('request', (r) => heard.push(`request ${short(r.url())}`)); page.on('requestfinished', (r) => heard.push(`finished ${short(r.url())}`));
    page.on('response', (r) => heard.push(`response ${r.status()} ${short(r.url())}`)); page.on('requestfailed', (r) => heard.push(`failed ${r.failure()?.errorText} ${short(r.url())}`));
    page.on('console', (m) => lines.push(short(m.text())));
    await page.goto(NEAR + '/'); heard.length = 0; return page;
  };
  const tell = async (name: string, page: Page, run: () => Promise<any>, wait = 60) => {
    heard.length = lines.length = hits.length = 0;
    const got = await run(); await page.waitForTimeout(wait);
    say('orb_heard', `${name} => ${JSON.stringify(got)} | ${heard.join(' ; ')} | console ${lines.join(' ; ')} | hits ${hits.join(' ')}`);
  };
  const load = (page: Page, tag: string, url: string, more: Record<string, string> = {}) => page.evaluate(({ tag, url, more }) => new Promise<string>((done) => {
    const it: any = document.createElement(tag); it.onload = () => done('load'); it.onerror = () => done('error'); it.onloadedmetadata = () => done('metadata'); setTimeout(() => done('nothing'), 700);
    for (const [k, v] of Object.entries(more)) it.setAttribute(k, v);
    if (tag === 'link') { it.rel ||= 'stylesheet'; it.href = url; } else if (tag === 'object') it.data = url; else if (tag === 'style') it.textContent = `@import url(${url});`; else it.src = url;
    document.body.append(it);
  }), { tag, url, more });
  let page = await open();
  for (const path of ['html', 'gone', 'csv', 'json', 'js', 'gzip', 'slow', 'slow-js', 'broken', 'broken-js', 'middle', 'middle-js', 'middle-video', 'first', 'odd', 'star', 'empty']) for (const tag of ['script', 'img']) await tell(`${tag} ${path}`, page, () => load(page, tag, `${FAR}/${path}?${tag}`));
  for (const tag of ['video', 'audio', 'iframe', 'object', 'embed']) await tell(`${tag} html`, page, () => load(page, tag, `${FAR}/html?${tag}`));
  await tell('input html', page, () => load(page, 'input', `${FAR}/html?input`, { type: 'image' }));
  for (const as of ['script', 'image']) await tell(`preload ${as}`, page, () => load(page, 'link', `${FAR}/html?${as}`, { rel: 'preload', as }));
  await tell('prefetch', page, () => load(page, 'link', `${FAR}/html?prefetch`, { rel: 'prefetch' }));
  await tell('import', page, () => load(page, 'style', `${FAR}/html?import`));
  await tell('background', page, () => page.evaluate((u) => { document.body.style.backgroundImage = `url(${u})`; }, `${FAR}/html?background`), 200);
  for (const path of ['html', 'csv', 'gone', 'js', 'slow', 'middle']) for (const method of ['GET', 'POST']) {
    const answer = page.waitForEvent('response', { timeout: 2000 }).catch(() => null);
    await tell(`fetch ${method} ${path}`, page, () => page.evaluate(({ u, method }) => fetch(u, { mode: 'no-cors', method }).then(async (r) => `${r.type} ${r.status} ${(await r.text()).length}`, (e) => e.message), { u: `${FAR}/${path}?no-cors`, method }));
    const r = await answer; if (!r) continue;
    const soon = (p: Promise<any>) => Promise.race([p.catch((e) => e.message.split('\n')[0]), new Promise((done) => setTimeout(() => done('never'), 300))]);
    const headers = await r.allHeaders(), body = await soon(r.body().then((b) => b.length));
    say('orb_heard', `  ${r.status()} ${r.statusText()} type=${headers['content-type']} more=${headers['x-more']} seen=${r.headers()['content-type']} body=${body}`);
  }
  await tell('beacon', page, () => page.evaluate((u) => navigator.sendBeacon(u, 'x'), `${FAR}/html?beacon`), 200);
  await tell('redirect away', page, () => load(page, 'img', `${NEAR}/away`)); await tell('redirect back', page, () => load(page, 'img', `${FAR}/back`)); await tell('redirect nowhere', page, () => load(page, 'img', `${FAR}/nowhere`));
  await tell('cookie', page, async () => [await load(page, 'img', `${BESIDE}/cookie`), (await page.context().cookies()).map((c) => `${c.name} ${c.domain}`)]);
  await page.context().clearCookies();
  await tell('cookie of a fetch', page, async () => [await page.evaluate((u) => fetch(u, { mode: 'no-cors', credentials: 'include' }).then((r) => r.type), `${BESIDE}/cookie`), (await page.context().cookies()).map((c) => `${c.name} ${c.domain}`)]);
  await tell('kept by a fetch', page, async () => [await page.evaluate((u) => fetch(u).then((r) => r.text()), FAR + '/kept'), await load(page, 'img', FAR + '/kept')]);
  await tell('kept, twice', page, async () => [await load(page, 'img', FAR + '/kept2'), await load(page, 'img', FAR + '/kept2')]);
  await tell('kept, no-cors twice', page, async () => [await page.evaluate((u) => fetch(u, { mode: 'no-cors' }).then((r) => r.type), FAR + '/kept3'), await page.evaluate((u) => fetch(u, { mode: 'no-cors' }).then((r) => r.type), FAR + '/kept3')]);
  await tell('checked', page, async () => [await page.evaluate((u) => fetch(u).then((r) => r.text()), FAR + '/etag'), await load(page, 'img', FAR + '/etag')]);
  await tell('range after media', page, async () => [await load(page, 'img', FAR + '/range'), await load(page, 'img', FAR + '/range?2'), await page.evaluate(() => 0)]);
  await tell('range after media, same address', page, async () => { hits.length = 0; return [await load(page, 'script', FAR + '/range'), await load(page, 'script', FAR + '/range')]; });
  await tell('endless', page, () => load(page, 'img', FAR + '/endless'), 300); say('orb_heard', `  cut ${cut.join(' ')}`);
  await page.context().close();
  for (const httpCredentials of [undefined, { username: 'a', password: 'b' }]) {
    const who = httpCredentials ? 'login' : 'no login';
    for (const [name, origin] of [['far', FAR], ['beside', BESIDE], ['near', NEAR]]) for (const tag of ['img', 'script', 'link', 'fetch']) {
      page = await open({ httpCredentials });
      await tell(`${who} ${name} ${tag}`, page, () => tag === 'fetch' ? page.evaluate((u) => fetch(u, { mode: 'no-cors', credentials: 'include' }).then((r) => r.type), `${origin}/login?fetch`) : load(page, tag, `${origin}/login?${tag}`));
      await page.context().close();
    }
  }
  page = await open();
  await page.route('**/*', (r) => r.continue()); await tell('route continue', page, () => load(page, 'script', `${FAR}/html?1`)); await page.unroute('**/*');
  await page.route('**/*', (r) => r.fulfill({ status: 200, contentType: 'text/html', body: HTML })); await tell('route fulfill', page, () => load(page, 'script', `${FAR}/html?2`)); await page.unroute('**/*');
  await page.route('**/*', async (r) => r.fulfill({ response: await r.fetch() })); await tell('route fetch', page, () => load(page, 'script', `${FAR}/html?3`)); await page.unroute('**/*');
  await page.context().close();
  for (const server of servers) { server.closeAllConnections(); server.close(); }
});
