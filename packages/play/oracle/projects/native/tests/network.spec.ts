import { test, expect } from '@playwright/test';
import http from 'node:http';
import { say } from './say';
test('who listens after a request began hears of it', async ({ page }) => {
  const server = http.createServer((q, r) => { if (q.url === '/') { r.setHeader('content-type', 'text/html'); return r.end('<p>x') } setTimeout(() => r.end('late body'), 150); });
  await new Promise<void>(k => server.listen(0, '127.0.0.1', k));
  const base = `http://127.0.0.1:${(server.address() as any).port}/`;
  await page.goto(base);
  for (const what of ['response', 'requestfinished', 'requestfailed'] as const) {
    await page.evaluate(what => { const a = new AbortController(); fetch('/late?' + what, { signal: a.signal }).catch(() => {}); if (what === 'requestfailed') setTimeout(() => a.abort(), 60); }, what);
    const it: any = await page.waitForEvent(what as any);
    const request = what === 'response' ? it.request() : it;
    expect([request.url(), request.method(), request.redirectedFrom()]).toEqual([base + 'late?' + what, 'GET', null]);
    if (what === 'response') expect(await it.text()).toBe('late body');
  }
  server.close();
});

for (const how of ['closed', 'reloaded']) test(`a write reaches the server though its page is ${how} at once`, async ({ page }) => {
  let written = '';
  const server = http.createServer((q, r) => { if (q.method !== 'POST') { r.setHeader('content-type', 'text/html'); return r.end('<p>x') } q.on('data', d => written += d); q.on('end', () => setTimeout(() => r.end(), 100)); });
  await new Promise<void>(k => server.listen(0, '127.0.0.1', k));
  await page.goto(`http://127.0.0.1:${(server.address() as any).port}/`);
  await page.evaluate(() => { void fetch('/write', { method: 'POST', body: 'all of it' }); });
  await (how === 'closed' ? page.close() : page.reload());
  await expect.poll(() => written).toBe('all of it');
  server.closeAllConnections(); server.close();
});

// Applications whose buttons are there before their data are: Playwright looks in intervals and waits two frames before it clicks, and what comes
// meanwhile is there. A page whose request never ends is clicked all the same.
for (const endless of [false, true]) test(`a click after a button appeared ${endless ? 'beside an endless request' : 'finds what was asked for'}`, async ({ page }) => {
  const server = http.createServer((q, r) => {
    if (q.url === '/list') { if (!endless) setTimeout(() => r.end('list'), 75); return; }
    r.setHeader('content-type', 'text/html');
    r.end(`<script>let list = 'nothing'; fetch('/list').then(r => r.text()).then(t => list = t);
      setTimeout(() => { document.body.innerHTML = '<button onclick="document.title = list">go</button>' }, 60)</script>`);
  });
  await new Promise<void>(k => server.listen(0, '127.0.0.1', k));
  await page.goto(`http://127.0.0.1:${(server.address() as any).port}/`, { waitUntil: 'domcontentloaded' });
  const t = Date.now();
  await page.getByRole('button').click();
  expect(await page.title()).toBe(endless ? 'nothing' : 'list');
  expect(Date.now() - t).toBeLessThan(2000);
  server.closeAllConnections(); server.close();
});

test('requests are known though the context closes as they begin, and after it', async ({ browser }) => {
  const context = await browser.newContext(), page = await context.newPage();
  await context.route('http://site.test/**', route => route.fulfill({ body: 'here' }));
  await page.goto('http://site.test/');
  const wrong: string[] = [], held: any[] = [];
  page.on('request', request => { held.push(request); if (!request.url().startsWith('http://site.test/') || request.method() !== 'GET') wrong.push(request.url()); });
  const first = page.waitForRequest('**/first');
  await page.evaluate(() => { void fetch('/first'); });
  await first;
  await page.evaluate(() => { for (let n = 0; n < 5; n++) setTimeout(() => { void fetch('/x' + n).catch(() => {}); }, 0); });
  await context.close();
  await say('wrong', () => wrong);
  await say('the first', () => [held[0].url(), held[0].method(), held[0].resourceType(), held[0].postData()]);
});

test('a port is open once listen() returns and free once close() does', async ({ page }) => {
  let port = 0; const got: string[] = [];
  for (let i = 0; i < 40; i++) {
    const server = http.createServer((_, response) => { response.setHeader('connection', 'close'); response.end(`answer ${i}`); });
    server.on('error', error => got.push(String((error as any).code)));
    const listening = new Promise<void>(done => server.listen(port, '127.0.0.1', done));
    if (!port) { await listening; port = (server.address() as any).port; }
    const response = await page.goto(`http://127.0.0.1:${port}/`).catch(error => error.message.split('\n')[0]);
    if (typeof response === 'string' || await response!.text() !== `answer ${i}`) got.push(`${i} ${typeof response === 'string' ? response.replace(String(port), 'port') : 'another answer'}`);
    server.close();
  }
  await say('what went wrong', () => got);
});
