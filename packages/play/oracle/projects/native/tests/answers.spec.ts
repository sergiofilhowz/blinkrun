import { test, type Page, type Response } from '@playwright/test';
import { listen, say } from './say';

// What a test sees of answers that Chromium shows otherwise than they came: broken off, stored, without a body.

function listenTo(page: Page, base: () => string, withSizes = true) {
  const lines: string[] = [], jobs: Promise<void>[] = [], short = (url: string) => url.replace(base(), '');
  page.on('requestfailed', q => lines.push(`${short(q.url())} ${q.resourceType()} failed ${q.failure()?.errorText}`));
  page.on('requestfinished', q => lines.push(`${short(q.url())} ${q.resourceType()} finished`));
  const look = async (r: Response) => {
    const body = await r.body().then(b => b.toString().slice(0, 24), e => e.message);
    const sizes = withSizes && r.status() < 400 && r.status() !== 204 ? await r.request().sizes() : { responseBodySize: 0 };
    lines.push(`${short(r.url())} ${r.request().resourceType()} ${r.status()} ${r.ok()} [${body}] ${sizes.responseBodySize}`);
  };
  page.on('response', r => { jobs.push(look(r)); });
  return async () => { await page.waitForTimeout(300); await Promise.all(jobs.splice(0)); return lines.splice(0).sort(); };
}

const kinds: Record<string, string> = { script: 'text/javascript', module: 'text/javascript', import: 'text/javascript', style: 'text/css', image: 'image/svg+xml' };

const ask = (page: Page) => page.evaluate(() => {
  const add = (tag: string, more: any) => document.head.append(Object.assign(document.createElement(tag), more));
  for (const s of [404, 500, 204, 200]) {
    add('script', { src: '/script?' + s }); add('script', { src: '/module?' + s, type: 'module' }); add('link', { rel: 'stylesheet', href: '/style?' + s }); add('img', { src: '/image?' + s });
    void import('/import?' + s).catch(() => {}); void fetch('/fetch?' + s);
  }
});

test('scripts, styles and fetches that are broken off', async ({ page }) => {
  const server = await listen((q, s) => {
    const [path, status] = q.url!.slice(1).split('?');
    s.statusCode = Number(status || 200); s.setHeader('content-type', kinds[path] ?? 'text/html'); s.end(status ? 'some text' : '<!doctype html><p>');
  });
  await page.goto(server.base + '/');
  const heard = listenTo(page, () => server.base);
  await ask(page);
  await say('from a server', heard);
  server.close();
});

test('the same from routes', async ({ page }) => {
  await page.route('**/*', route => {
    const [path, status] = route.request().url().slice('http://site.test/'.length).split('?');
    return route.fulfill({ status: Number(status || 200), contentType: kinds[path] ?? 'text/html', body: status ? 'some text' : '<!doctype html><p>' });
  });
  await page.goto('http://site.test/');
  // DevTools says of a body from a route that 3 bytes came, and of a picture that isn't one that there is no body.
  const heard = listenTo(page, () => 'http://site.test', false);
  await ask(page);
  await say('from routes', async () => (await heard()).filter(line => !line.startsWith('/image')));
});

test('stored answers that the server finds good', async ({ page }) => {
  const bodies: Record<string, [string, string]> = {
    '/': ['text/html', '<!doctype html><link rel=stylesheet href=/a.css><img src=/a.svg><script src=/a.js></script><script>fetch("/data?q=1")</script>'],
    '/a.js': ['text/javascript', 'var a = 1'], '/a.css': ['text/css', 'p { color: red }'], '/a.svg': ['image/svg+xml', '<svg xmlns="http://www.w3.org/2000/svg" width="5" height="5"/>'], '/data': ['application/json', '{"a":1}'],
  };
  const server = await listen((q, s) => {
    const it = bodies[q.url!.split('?')[0]];
    if (!it) { s.statusCode = 404; s.end(); return; }
    s.setHeader('etag', '"1"'); s.setHeader('content-type', it[0]); s.setHeader('cache-control', 'no-cache');
    if (q.headers['if-none-match'] === '"1"') { s.statusCode = 304; s.end(); } else s.end(it[1]);
  });
  const heard = listenTo(page, () => server.base);
  await page.goto(server.base + '/');
  await say('first', heard);
  await page.reload();
  await say('reloaded', heard);
  await page.goto(server.base + '/');
  await say('again', heard);
  server.close();
});

test('the size of a head', async ({ page }) => {
  const server = await listen((_, s) => s.end('here'));
  await page.goto(server.base + '/');
  await say('without the names that differ', async () => {
    const out: number[] = [];
    for (const path of ['/a', '/a?b=c', '/long/path?b=c&d=e']) {
      const asked = page.waitForRequest('**' + path.replace('?', '\\?'));
      await page.evaluate(p => fetch(p).then(r => r.text()), path);
      out.push((await (await asked).sizes()).requestHeadersSize - path.split('?')[0].length);
    }
    return out.map(n => n - out[0]);
  });
  server.close();
});

test('addresses that the cache answers by itself, behind redirects too', async ({ page }) => {
  const server = await listen((q, s) => {
    if (q.url === '/moved') { s.statusCode = 301; s.setHeader('location', '/kept'); s.setHeader('cache-control', 'max-age=1000'); s.end(); return; }
    if (q.url === '/found') { s.statusCode = 302; s.setHeader('location', '/kept'); s.end(); return; }
    if (q.url === '/kept') s.setHeader('cache-control', 'max-age=1000');
    s.end('here');
  });
  await page.goto(server.base + '/');
  const heard: string[] = [], short = (url?: string) => url?.replace(server.base, '');
  page.on('request', q => heard.push(`request ${short(q.url())} from ${short(q.redirectedFrom()?.url())}`));
  page.on('response', r => heard.push(`response ${short(r.url())} ${r.status()}`));
  page.on('requestfinished', q => heard.push(`finished ${short(q.url())}`));
  for (const path of ['/kept', '/kept', '/found', '/moved', '/moved']) {
    await page.evaluate(p => fetch(p).then(r => r.text()), path);
    await page.waitForTimeout(100);
    await say(path, () => heard.splice(0));
  }
  server.close();
});
