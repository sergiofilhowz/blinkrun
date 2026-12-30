import { test } from '@playwright/test';
import { listen, say } from './say';

// What `headers()`, `allHeaders()` and `headersArray()` show of each kind of request, alone and with routes on. Names are sorted where
// Chromium's order is that of a table of its own.
const kinds = {
  fetch: () => fetch('/one.json').then(r => r.text()),
  'fetch that says what it accepts': () => fetch('/two.json', { headers: { Accept: 'application/json', 'X-Own': 'yes' } }).then(r => r.text()),
  post: () => fetch('/three.json', { method: 'POST', body: '{}', headers: { 'content-type': 'application/json', authorization: 'q' } }).then(r => r.text()),
  xhr: () => new Promise<void>(done => { const x = new XMLHttpRequest(); x.open('GET', '/four.json'); x.onload = () => done(); x.send(); }),
  image: () => new Promise<void>(done => { const i = new Image(); i.onload = i.onerror = () => done(); i.src = '/five.png'; }),
  script: () => new Promise<void>(done => { const s = document.createElement('script'); s.onload = s.onerror = () => done(); s.src = '/six.js'; document.head.append(s); }),
  module: () => new Promise<void>(done => { const s = document.createElement('script'); s.type = 'module'; s.onload = s.onerror = () => done(); s.src = '/seven.js'; document.head.append(s); }),
  style: () => new Promise<void>(done => { const s = document.createElement('link'); s.rel = 'stylesheet'; s.onload = s.onerror = () => done(); s.href = '/eight.css'; document.head.append(s); }),
  'fetch without cache': () => fetch('/nine.json', { cache: 'no-store' }).then(r => r.text()),
};
for (const routed of [false, true]) test(routed ? 'with routes on' : 'alone', async ({ page }) => {
  const server = await listen((q, s) => {
    s.setHeader('content-type', q.url!.endsWith('.js') ? 'text/javascript' : q.url!.endsWith('.css') ? 'text/css' : q.url === '/' ? 'text/html' : 'application/json');
    s.setHeader('set-cookie', 'k=v'); s.setHeader('X-Names', q.rawHeaders.filter((_, i) => i % 2 === 0).join()); s.end(q.url === '/' ? '<!doctype html>' : '');
  });
  const names = (list: object) => Object.keys(list).join();
  if (routed) await page.route('**/none', route => route.abort());
  const answer = (await page.goto(server.base + '/'))!, first = answer.request();
  await say('document', async () => [names(first.headers()), names(await first.allHeaders()), (await first.headersArray()).map(h => h.name).join(), await first.headerValue('accept-language'), await first.headerValue('Host') !== null]);
  await say('its answer', async () => [names(answer.headers()).replace('date,', ''), (await answer.headersArray()).map(h => h.name).sort().join()]);
  for (const [name, act] of Object.entries(kinds)) {
    const asked = page.waitForRequest(q => /\.(json|png|js|css)$/.test(q.url()));
    await page.evaluate(act as any);
    const request = await asked, response = await request.response();
    await say(name, async () => [Object.keys(request.headers()).sort().join(), names(await request.allHeaders()), response?.headers()['x-names'].split(',').sort().join()]);
  }
  server.close();
});
