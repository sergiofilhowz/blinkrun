import { test } from '@playwright/test';
import http from 'node:http';
// Which events tell of a page that a page opened, when, and what it shows then.
test('popups', async ({ page, context }) => {
  test.setTimeout(60000);
  const server = http.createServer((request, response) => {
    if (request.url === '/none') { response.statusCode = 204; return response.end(); }
    if (request.url === '/away') { response.writeHead(302, { location: '/two' }); return response.end(); }
    if (request.url === '/file') { response.writeHead(200, { 'content-disposition': 'attachment' }); return response.end('x'); }
    response.setHeader('content-type', 'text/html');
    setTimeout(() => response.end('<!doctype html><title>t</title>' + request.url), request.url === '/slow' ? 200 : 0);
  });
  await new Promise<void>(done => server.listen(0, done));
  const base = `http://127.0.0.1:${(server.address() as any).port}`, clean = (s: string) => s.replaceAll(base, '').replace(/[\da-f]{8}-[\da-f-]{27}/g, 'its id'), heard: string[] = [];
  context.on('page', p => {
    heard.push(`page ${clean(p.url())} ${p.isClosed()} ${context.pages().includes(p)}`);
    p.on('close', () => heard.push('close')).on('framenavigated', f => heard.push('navigated ' + clean(f.url()))).on('domcontentloaded', () => heard.push('dom')).on('load', () => heard.push('load')).on('request', r => heard.push('its request ' + clean(r.url()))).on('download', () => heard.push('its download'));
  });
  page.on('popup', p => heard.push('popup ' + clean(p.url()))).on('download', d => heard.push(`download ${clean(d.url())} ${d.page() === page}`));
  context.on('request', r => { let of: string; try { of = clean(r.frame().url()); } catch (e: any) { of = e.message; } heard.push(`request ${clean(r.url())} of [${of}] ${r.isNavigationRequest()}`); }).on('response', r => heard.push('response ' + clean(r.url())));
  await page.goto(base + '/');
  for (const script of [`window.open('/one')`, `window.open('/slow')`, `window.open('/away')`, `window.open('/none')`, `window.open('/file')`, `window.open('')`, `window.open()`, `window.open('about:blank')`, `window.open('http://127.0.0.1:1/')`, `window.open('')?.close()`,
    `{ const w = window.open(''); w.document.body.innerHTML = '<p>written</p>'; w.document.title = 'its title'; }`,
    `window.open('blob:' + location.origin + '/x')`, `window.open(URL.createObjectURL(new Blob(['<title>a blob</title>'], { type: 'text/html' })))`, `window.open('data:text/html,x')`, `window.open('javascript:1')`,
    `{ const a = document.createElement('a'); a.href = '/one'; a.target = '_blank'; document.body.append(a); a.click(); }`]) {
    heard.length = 0;
    const waiting = page.waitForEvent('popup', { timeout: 1500 }).then(p => 'waited ' + clean(p.url()), () => 'no popup');
    await page.evaluate(`{ ${script}; 0 }`);
    const got = await waiting;
    await page.waitForTimeout(400);
    console.log(script, '|', got, '|', heard.join(', '), '|', context.pages().length);
    for (const other of context.pages()) if (other !== page && !other.url().startsWith('chrome-error:') && other.url() !== ':') console.log('  it shows', JSON.stringify([await other.title(), await other.locator('body').innerHTML()]));
    for (const other of context.pages()) if (other !== page) await other.close();
  }
  server.closeAllConnections();
  server.close();
});
