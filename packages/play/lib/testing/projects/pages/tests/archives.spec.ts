import { expect, test } from '@playwright/test';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';

const pixel = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');
async function serve() {
  const server = http.createServer(async (q, s) => {
    let body = ''; for await (const chunk of q) body += chunk;
    s.setHeader('date', 'now');
    if (q.url === '/') { s.setHeader('content-type', 'text/html'); s.setHeader('set-cookie', 'a=1'); s.end('<!doctype html><title>x</title><h1>Live</h1><img src="/p.png"><script src="/s.js"></script>'); }
    else if (q.url === '/p.png') { s.setHeader('content-type', 'image/png'); s.end(pixel); }
    else if (q.url === '/s.js') { s.setHeader('content-type', 'text/javascript'); s.end('window.ran = true'); }
    else if (q.url === '/old') { s.statusCode = 302; s.setHeader('location', '/'); s.end(); }
    else { s.setHeader('content-type', 'application/json'); s.end(JSON.stringify({ said: body })); }
  });
  await new Promise<void>(done => server.listen(0, done));
  return { base: `http://127.0.0.1:${(server.address() as any).port}`, close: () => { server.closeAllConnections(); server.close(); } };
}
const post = (body: string) => fetch('/say', { method: 'POST', body }).then(a => a.json());
const visit = async (page: any, base: string) => { await page.goto(base + '/old'); return [await page.evaluate(() => (window as any).ran), await page.evaluate(() => document.images[0].naturalWidth), await page.evaluate(post, 'one'), await page.evaluate(post, 'two')]; };
/** What an archive says, without what is another each time. */
const shown = (har: string, base: string) => JSON.parse(har, (key, value) => {
  if (key === 'startedDateTime') return typeof value;
  if (key === 'headers') return value.map((h: any) => h.name.toLowerCase()).filter((name: string) => /^(content-type|location|set-cookie|cookie|referer)$/.test(name)).sort();
  if (['time', 'dns', 'connect', 'ssl', 'send', 'wait', 'receive', 'headersSize', '_transferSize', '_serverPort', 'compression'].includes(key)) return typeof value;
  if (key === 'pages' || key === 'pageref') return undefined; // Ours has none.
  return typeof value === 'string' ? value.replaceAll(base, '<base>') : value;
}).log.entries.map((entry: any) => JSON.stringify(entry)).sort().join('\n');

for (const [name, options] of Object.entries({ 'a.har': {}, 'b.zip': {}, 'c.har': { updateContent: 'embed', updateMode: 'full', url: /\/(old|say|p\.png|)$/ } } as Record<string, any>)) {
  test(`writes ${name} and answers from it`, async ({ browser }, info) => {
    const server = await serve(), file = info.outputPath('archives', name);
    const first = await browser.newContext(), page = await first.newPage();
    await page.routeFromHAR(file, { update: true, ...options });
    const live = await visit(page, server.base);
    await first.close();
    server.close();
    console.log(fs.readdirSync(path.dirname(file)).sort().join('\n'));
    if (name.endsWith('.har')) console.log(shown(fs.readFileSync(file, 'utf8'), server.base));
    const second = await browser.newContext(), again = await second.newPage();
    await second.routeFromHAR(file);
    expect(await visit(again, server.base)).toEqual(options.url ? [undefined, ...live.slice(1)] : live);
    expect(again.url()).toBe(server.base + '/');
    console.log(await again.evaluate(() => fetch('/none').catch(String)));
    await second.close();
  });
}
test('recordHar', async ({ browser }, info) => {
  const server = await serve();
  for (const [name, more] of Object.entries({ 'd.har': {}, 'e.har': { omitContent: true, urlFilter: '**/say' }, 'f.har': { content: 'attach', mode: 'minimal', urlFilter: '**/p.png' } } as Record<string, any>)) {
    const file = info.outputPath(name, name), context = await browser.newContext({ recordHar: { path: file, ...more } });
    await visit(await context.newPage(), server.base);
    await context.close();
    console.log(name, fs.readdirSync(path.dirname(file)).sort().join(' '), shown(fs.readFileSync(file, 'utf8'), server.base));
  }
  server.close();
});
