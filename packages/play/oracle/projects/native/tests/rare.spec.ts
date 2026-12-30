import { test, expect, selectors, chromium } from '@playwright/test';
import fs from 'node:fs';
import { listen, say } from './say';

// What few suites use, one call after the other.
const site = () => listen((q, s) => {
  const page = (body: string) => { s.setHeader('content-type', 'text/html'); s.end(`<!doctype html><title>x</title><body>${body}`); };
  switch (q.url) {
    case '/': return page('<p id="p">Some <b>bold</b> text</p><input id="i" value="value"><button id="b" disabled>Go</button><iframe src="/frame" name="f"></iframe>');
    case '/frame': return page('<h1>Inside</h1>');
    case '/worker': return page('<script>w = new Worker("/w.js")</script>');
    case '/w.js': s.setHeader('content-type', 'text/javascript'); return void s.end('self.answer = 42; onmessage = e => postMessage(e.data + 1); console.log("from the worker")');
    case '/module.js': s.setHeader('content-type', 'text/javascript'); return void s.end('window.fromModule = import.meta.url');
    case '/one.js': s.setHeader('content-type', 'text/javascript'); return void s.end('window.one = 1; function used() { return 1 } function never() { return 2 } used()');
    case '/one.css': s.setHeader('content-type', 'text/css'); return void s.end('p { color: rgb(1, 2, 3) } .never { color: red }');
    case '/twice': s.setHeader('set-cookie', ['a=1', 'b=2']); s.setHeader('x-two', ['1', '2']); return page('');
    case '/data': return void s.end(JSON.stringify({ method: q.method, from: 'server' }));
    default: s.statusCode = 404; s.end('no');
  }
});

test('tags, lists and handles', async ({ page, context, browser }) => {
  const server = await site();
  const short = (value: any) => JSON.parse(JSON.stringify(value ?? null).replaceAll(server.base, ''));
  page.on('console', () => {}); page.on('pageerror', () => {});
  await page.goto(server.base + '/');
  await say('script by content', async () => { const tag = await page.addScriptTag({ content: 'window.two = 2' }); return [await tag.evaluate(e => e.outerHTML), await page.evaluate('two')]; });
  await say('script by url', async () => { const tag = await page.addScriptTag({ url: server.base + '/one.js' }); return short([await tag.evaluate(e => e.outerHTML), await page.evaluate('one')]); });
  await say('module', async () => { await page.addScriptTag({ url: server.base + '/module.js', type: 'module' }); return short(await page.evaluate('fromModule')); });
  await say('script that is missing', async () => { try { await page.addScriptTag({ url: server.base + '/none.js' }); } catch (e: any) { throw new Error(e.message.replaceAll(server.base, '')); } });
  fs.writeFileSync('/tmp/kv-tag.js', 'window.three = 3'); fs.writeFileSync('/tmp/kv-tag.css', 'b { color: rgb(4, 5, 6) }');
  await say('script by path', async () => { const tag = await page.addScriptTag({ path: '/tmp/kv-tag.js' }); return [await tag.evaluate(e => e.textContent), await page.evaluate('three')]; });
  await say('style by path', async () => { const tag = await page.addStyleTag({ path: '/tmp/kv-tag.css' }); return [await tag.evaluate(e => e.outerHTML), await page.evaluate(() => getComputedStyle(document.querySelector('b')!).color)]; });
  await say('style by url', async () => { const tag = await page.addStyleTag({ url: server.base + '/one.css' }); return short([await tag.evaluate(e => e.outerHTML), await page.evaluate(() => getComputedStyle(document.querySelector('p')!).color)]); });
  await say('style by content', async () => (await page.addStyleTag({ content: 'p { margin: 0 }' })).evaluate(e => e.outerHTML));
  await say('no tag', () => page.addScriptTag({} as any));

  await page.evaluate(() => { console.log('one', 1); console.warn('two', { a: 1 }); setTimeout(() => { throw new TypeError('three'); }); });
  await page.waitForTimeout(100);
  await say('consoleMessages', async () => (await page.consoleMessages()).map(m => [m.type(), short(m.text())]));
  await say('pageErrors', async () => (await page.pageErrors()).map(e => [e.name, e.message]));
  await say('requests', async () => (await page.requests()).map(r => [r.method(), r.resourceType(), short(r.url())]));
  await say('past ones', async () => {
    const other = await page.context().newPage(); await other.goto(server.base + '/none.html').catch(() => {});
    await other.evaluate(() => { for (let i = 0; i < 205; i++) console.log('line', i, { i }); }); const lines = await other.consoleMessages();
    const out = [lines.length, short(lines[0].text()), lines.at(-1)!.text(), await lines.at(-1)!.args()[2].jsonValue(), lines.at(-1)!.page() === other];
    await other.evaluate(async () => { for (let i = 0; i < 103; i++) await fetch('/data?' + i); }); const requests = await other.requests();
    out.push(requests.length, short(requests[0].url()), short(requests.at(-1)!.url()), (await requests.at(-1)!.response())!.status()); await other.close(); return out;
  });

  const p = page.locator('#p'), frame = page.frame('f')!;
  await say('selectText', async () => { await p.selectText(); return page.evaluate(() => String(getSelection())); });
  await say('selectText of a field', async () => { await page.locator('#i').selectText(); return page.evaluate(() => { const i = document.querySelector('input')!; return [i.selectionStart, i.selectionEnd]; }); });
  await say('selectText of a handle', async () => { await (await page.$('b'))!.selectText(); return page.evaluate(() => String(getSelection())); });
  await say('describe', async () => [p.describe('The words').description(), p.description(), String(p.describe('The words')), String(p)]);
  await say('a described one fails', () => expect(page.locator('#none').describe('Nobody')).toBeVisible({ timeout: 100 }));
  await say('elementHandle', async () => [await (await p.elementHandle())!.getAttribute('id'), (await page.locator('p, b').elementHandles()).length]);
  await say('no handle', () => page.locator('#none').elementHandle({ timeout: 100 }));
  const button = (await page.$('#b'))!;
  await say('states', async () => { await button.waitForElementState('visible'); await button.waitForElementState('disabled'); await button.waitForElementState('stable'); });
  await say('a state that never comes', () => button.waitForElementState('enabled', { timeout: 200 }));
  await say('an unknown state', () => button.waitForElementState('happy' as any, { timeout: 200 }));
  await say('a state that comes', async () => { const wait = button.waitForElementState('enabled'); await page.evaluate(() => { document.querySelector('button')!.disabled = false; }); await wait; });
  await say('owner', async () => [await page.frameLocator('iframe').owner().getAttribute('name'), String(page.frameLocator('iframe').owner())]);
  await say('highlight', () => p.highlight());
  await say('detached', async () => { const before = frame.isDetached(); await page.evaluate(() => document.querySelector('iframe')!.remove()); await page.waitForTimeout(50); return [before, frame.isDetached(), page.frames().length]; });
  await say('evaluate in a frame that is gone', () => frame.evaluate('1'));
  await say('browser', async () => [context.browser() === browser, browser.browserType().name(), browser.version(), context.backgroundPages().length, context.serviceWorkers().length, browser.contexts().length > 0, browser.isConnected()]);
  await say('requestGC', () => page.requestGC());
  server.close();
});

test('workers, answers, clocks', async ({ page, context, request }) => {
  const server = await site();
  const short = (value: any) => JSON.parse(JSON.stringify(value ?? null).replaceAll(server.base, ''));
  const [worker] = await Promise.all([page.waitForEvent('worker'), page.goto(server.base + '/worker')]);
  await say('worker', async () => [short(worker.url()), page.workers().length, page.workers()[0] === worker]);
  await say('its answer', async () => [await worker.evaluate('answer'), await worker.evaluate((n: number) => (self as any).answer + n, 1), await worker.evaluate(async () => { await 0; return [typeof document, self.constructor.name]; })]);
  await say('its handle', async () => { const handle = await worker.evaluateHandle(() => ({ a: 1 })); return [await handle.jsonValue(), await worker.evaluate((h: any) => h.a, handle)]; });
  await say('its error', () => worker.evaluate(() => { throw new RangeError('no'); }));
  await say('its end', async () => { const closed = worker.waitForEvent('close'); await page.evaluate('w.terminate()'); await closed; return page.workers().length; });
  await say('after its end', () => worker.evaluate('1'));

  const answer = (await page.goto(server.base + '/twice'))!;
  await say('headerValues', async () => [await answer.headerValues('set-cookie'), await answer.headerValues('X-Two'), await answer.headerValue('x-two'), await answer.headerValues('none')]);
  await say('serverAddr', async () => { const a = await answer.serverAddr(); return [a?.ipAddress, typeof a?.port, await answer.securityDetails(), answer.request().serviceWorker()]; });
  await say('head', async () => { const a = await request.head(server.base + '/data'); return [a.status(), await a.text(), a.ok()]; });

  await page.clock.install({ time: new Date('2024-01-01T00:00:00Z') });
  await page.goto(server.base + '/frame');
  await page.evaluate(() => { (window as any).ticks = []; setInterval(() => (window as any).ticks.push(Date.now() % 1e7), 60_000); });
  await say('pauseAt', async () => { await page.clock.pauseAt(new Date('2024-01-01T00:05:30Z')); const now = await page.evaluate(() => Date.now()); await page.waitForTimeout(30); return [new Date(now).toISOString(), now === await page.evaluate(() => Date.now()), await page.evaluate('ticks.length')]; });
  await say('pauseAt in the past', () => page.clock.pauseAt(new Date('2023-01-01T00:00:00Z')));
  await say('setSystemTime', async () => { await page.clock.setSystemTime('2030-05-05T00:00:00Z'); return page.evaluate(() => [new Date().getUTCFullYear(), (window as any).ticks.length]); });
  server.close();
});

test('sockets, permissions, limits', async ({ page, context }) => {
  const server = await site();
  await page.routeWebSocket('**/ws', ws => { ws.onMessage(m => ws.send(`you said ${m}`)); ws.onClose((code, reason) => { console.log('onClose', code, reason); ws.close({ code, reason }); }); });
  await page.goto(server.base + '/frame');
  await say('a routed socket', () => page.evaluate(base => new Promise(done => {
    const said: any[] = [], ws = new WebSocket(base.replace('http', 'ws') + '/ws');
    ws.onopen = () => ws.send('hello'); ws.onmessage = e => { said.push(e.data); ws.close(3001, 'enough'); }; ws.onclose = e => done([...said, e.code, e.reason, e.wasClean]);
  }), server.base));
  const names = ['geolocation', 'notifications', 'clipboard-read', 'camera', 'gyroscope', 'storage-access'];
  const states = (page: any) => page.evaluate(async (names: string[]) => { const all: string[] = []; for (const name of names) all.push((await navigator.permissions.query({ name } as any)).state); return all.join(' '); }, names);
  await say('permissions', async () => {
    const out = [await states(page)], allow = async (list: string[], origin?: string) => { await context.grantPermissions(list, origin ? { origin } : undefined); out.push(await states(page)); };
    await allow(['geolocation', 'camera']); await allow(['accelerometer']); await allow(['notifications'], server.base + '/some/path'); await allow(['storage-access']);
    await context.clearPermissions(); out.push(await states(page)); return out;
  });
  await say('an unknown permission', () => context.grantPermissions(['flying']));
  for (const permissions of [[], ['camera'], ['flying']]) await say(`permissions of a context ${permissions}`, async () => {
    const other = await context.browser()!.newContext({ permissions }), its = await other.newPage(); await its.goto(server.base); const out = await states(its); await other.close(); return out;
  });
  context.setDefaultNavigationTimeout(150); await page.route('**/data', () => {});
  await say('setDefaultNavigationTimeout', async () => { try { await page.goto(server.base + '/data'); } catch (e: any) { throw new Error(e.message.replaceAll(server.base, '')); } });
  page.setDefaultNavigationTimeout(100);
  await say("the page's goes first", async () => { try { await page.goto(server.base + '/data'); } catch (e: any) { throw new Error(e.message.replaceAll(server.base, '')); } });
  server.close();
});

test('archives', async ({ page, context }) => {
  const server = await site();
  const entry = (method: string, url: string, status: number, text: string, more: object = {}) => ({ startedDateTime: '2024-01-01T00:00:00.000Z', time: 1, cache: {}, timings: { send: 0, wait: 0, receive: 0 },
    request: { method, url, httpVersion: 'HTTP/1.1', cookies: [], headers: [], queryString: [], headersSize: -1, bodySize: -1 },
    response: { status, statusText: 'From the archive', httpVersion: 'HTTP/1.1', cookies: [], headers: [{ name: 'content-type', value: 'text/html' }, ...(more as any).headers ?? []], content: { size: text.length, mimeType: 'text/html', text }, redirectURL: (more as any).to ?? '', headersSize: -1, bodySize: -1 } });
  const har = '/tmp/kv-archive.har';
  fs.writeFileSync(har, JSON.stringify({ log: { version: '1.2', creator: { name: 'x', version: '1' }, entries: [
    entry('GET', server.base + '/', 200, '<!doctype html><h1>Archived</h1>'), entry('GET', server.base + '/moved', 302, '', { to: server.base + '/', headers: [{ name: 'location', value: server.base + '/' }] }), entry('POST', server.base + '/data', 201, 'posted') ] } }));
  await say('routeFromHAR', () => page.routeFromHAR(har, { notFound: 'fallback' }));
  await say('from the archive', async () => { const a = (await page.goto(server.base + '/'))!; return [a.status(), a.statusText(), await page.locator('h1').textContent()]; });
  await say('its redirect', async () => { const a = (await page.goto(server.base + '/moved'))!; return [a.status(), page.url().replace(server.base, ''), await page.locator('h1').textContent()]; });
  await say('its post', () => page.evaluate(async () => { const a = await fetch('/data', { method: 'POST', body: 'x' }); return [a.status, await a.text()]; }));
  await say('not there', () => page.evaluate(async () => { const a = await fetch('/data'); return [a.status, await a.text()]; }));
  const other = await context.newPage(); await say('routeFromHAR for some', () => other.routeFromHAR(har, { url: '**/data' }));
  await say('only some', async () => { await other.goto(server.base + '/frame'); return [await other.locator('h1').textContent(), await other.evaluate(() => fetch('/data').then(a => a.status, e => String(e)))]; });
  await say('no archive', async () => page.routeFromHAR('/tmp/kv-none.har'));
  server.close();
});

test('engines, a browser of its own', async ({ page }) => {
  const server = await site();
  // Before there is a page: Playwright gives them to the documents that come.
  await selectors.register('broken', () => ({ query: () => null, queryAll: () => { throw new TypeError('no luck'); } }) as any);
  await selectors.register('odd', () => ({ query: () => null, queryAll: () => [{}] }) as any, { contentScript: true });
  await say('register', () => selectors.register('tag', () => ({ query: (root: any, s: string) => root.querySelector(s), queryAll: (root: any, s: string) => Array.from(root.querySelectorAll(s)) })));
  await page.goto(server.base + '/');
  await say('an engine', async () => [await page.locator('tag=b').textContent(), await page.locator('p >> tag=b').count(), await page.locator('tag=none').count()]);
  await say('its name twice', () => selectors.register('tag', () => ({}) as any));
  await say('in chains', async () => {
    await page.setContent('<ul><li>a <i>1</i></li><li>b <i>2</i><b>x</b></li><li>c <b>y</b></li></ul><iframe srcdoc="<b>inside</b>"></iframe>');
    const texts = (selector: string) => page.locator(selector).allTextContents();
    return [await texts('tag=b >> nth=1'), await texts('li >> tag=i'), await texts('tag=li >> tag=b >> visible=true'), await texts('li >> internal:has="tag=i"'), await texts('*tag=li >> tag=b'), await page.locator('tag=li').filter({ has: page.locator('tag=b'), hasText: 'c' }).textContent(),
      await page.locator('tag=i').or(page.locator('b')).allTextContents(), await page.frameLocator('tag=iframe').locator('tag=b').textContent(), await (await page.$('tag=li'))!.$$eval('tag=i', (list: any) => list.length)];
  });
  await say('strict', () => page.locator('tag=i').click());
  await say('expected', () => expect(page.locator('tag=u')).toBeVisible({ timeout: 50 }));
  const first = (error: any) => { throw new Error(error.message.split('\n')[0]); };
  await say('one that throws', () => page.locator('broken=x').count().catch(first));
  await say('one that finds no elements', () => page.locator('odd=x').count().catch(first));
  await say('a name that cannot be', () => selectors.register('a b', () => ({}) as any));
  await say('a name of its own', () => selectors.register('css', () => ({}) as any));
  await say('unknown within', () => page.locator('div >> internal:has="nobody=x"').count());
  await say('a profile of its own', async () => {
    fs.rmSync('/tmp/kv-profile', { recursive: true, force: true });
    const own = await chromium.launchPersistentContext('/tmp/kv-profile', { viewport: { width: 400, height: 300 } });
    const first = own.pages()[0]; await first.goto(server.base + '/twice'); await first.evaluate(() => localStorage.setItem('k', 'v'));
    const said = [own.pages().length, own.browser() === null, first.viewportSize(), (await own.cookies()).length]; await own.close(); return said;
  });
  await say('launch', async () => { const b = await chromium.launch(); const p = await b.newPage(); await p.setContent('<p>x'); const text = await p.locator('p').textContent(); const before = b.contexts().length; await b.close(); return [text, before, b.isConnected()]; });
  server.close();
});
