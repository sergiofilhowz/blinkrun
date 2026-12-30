import { test } from '@playwright/test';
import { listen, say } from './say';

// Navigations of all kinds, history and frames: what each gives, and which events come of it, in their order.
async function site() {
  const server = await listen(async (request, response) => {
    const url = new URL(request.url!, 'http://x'), html = (body: string, status = 200) => { response.statusCode = status; response.setHeader('content-type', 'text/html'); response.end(`<!doctype html><title>${url.pathname}</title>${body}`); };
    if (url.pathname === '/away') { response.statusCode = 302; response.setHeader('location', '/landed?from=away'); response.end(); return; }
    if (url.pathname === '/twice') { response.statusCode = 301; response.setHeader('location', '/away'); response.end(); return; }
    if (url.pathname === '/loop') { response.statusCode = 302; response.setHeader('location', '/loop'); response.end(); return; }
    if (url.pathname === '/empty') { response.statusCode = 204; response.end(); return; }
    if (url.pathname === '/gone') return html('gone', 404);
    if (url.pathname === '/broken') { request.socket.destroy(); return; }
    if (url.pathname === '/slow.png') { setTimeout(() => { response.statusCode = 404; response.end(); }, 150); return; }
    if (url.pathname === '/file') { response.setHeader('content-type', 'application/octet-stream'); response.setHeader('content-disposition', 'attachment; filename=a.bin'); response.end('x'); return; }
    if (url.pathname === '/text') { response.setHeader('content-type', 'text/plain'); response.end('a <b> text'); return; }
    if (url.pathname === '/refresh') return html('<meta http-equiv=refresh content="0;url=/landed?refreshed">');
    if (url.pathname === '/jump') return html('<script>location.href = "/landed?jumped"</script>');
    if (url.pathname === '/frames') return html('<iframe name=left id=l src=/child?1></iframe><iframe srcdoc="<p>in place</p><iframe name=deep src=/child?2></iframe>"></iframe>');
    if (url.pathname === '/slow') return html('<img src=/slow.png>words');
    html(`<a id=away href=/away>away</a><a id=hash href=#part>hash</a><a id=blank href=/child target=_blank>blank</a><form action=/child><input name=q value="a b"><button>send</button></form><form method=post action=/child><button id=post name=p value=1>post</button></form><p id=part>${url.search || 'words'}</p>`);
  });
  return server;
}
const watch = (page: any, server: any) => {
  const heard: string[] = [], short = (text: string) => text.replaceAll(server.base, ''), of = (f: any) => `${f.name() || (f.parentFrame() ? 'frame' : 'main')} ${short(f.url())}`;
  for (const name of ['frameattached', 'framenavigated', 'framedetached']) page.on(name, (f: any) => heard.push(`${name} ${of(f)}`));
  for (const name of ['domcontentloaded', 'load', 'crash', 'close']) page.on(name, () => heard.push(name));
  page.on('request', (r: any) => heard.push(`request ${r.method()} ${short(r.url())} ${r.resourceType()}${r.isNavigationRequest() ? ' leads' : ''}${r.redirectedFrom() ? ` from ${short(r.redirectedFrom().url())}` : ''}`));
  page.on('response', (r: any) => heard.push(`response ${r.status()} ${short(r.url())}`));
  page.on('requestfinished', (r: any) => heard.push(`finished ${short(r.url())}`)); page.on('requestfailed', (r: any) => heard.push(`failed ${short(r.url())} ${r.failure()?.errorText}`));
  page.on('console', (m: any) => heard.push(`console ${m.type()} ${short(m.text())}`)); page.on('download', (d: any) => heard.push(`download ${d.suggestedFilename()}`)); page.on('popup', (p: any) => heard.push(`popup ${short(p.url())}`));
  // The answers of what a document loads come side by side: only their set counts.
  const tell = (what: string, how: () => any, settle = 60) => say(what, async () => { heard.length = 0; let got; try { got = await how(); } finally { await page.waitForTimeout?.(settle).catch(() => {}); console.log(what + ':' + heard.map(l => '\n    ' + l).join('')); } return got?.url ? [short(got.url()), got.status?.(), got.fromServiceWorker?.()] : got ?? null; });
  return { heard, short, tell };
};

test('goto', async ({ page }) => {
  const server = await site(), { short, tell } = watch(page, server), clean = (work: Promise<any>) => work.catch(e => { throw new Error(short(e.message)); });
  for (const [path, options] of [['/', {}], ['/#part', {}], ['/#part', {}], ['/?again', { referer: 'http://other.test/' }], ['/away', {}], ['/twice', {}], ['/loop', {}], ['/gone', {}], ['/empty', {}], ['/broken', {}], ['/file', {}], ['/text', {}], ['/jump', {}], ['/refresh', {}], ['/slow', { waitUntil: 'commit' }], ['/slow', { waitUntil: 'domcontentloaded' }], ['/slow', { waitUntil: 'networkidle' }], ['/slow', { timeout: 100 }]] as any)
    await tell(`goto ${path} ${JSON.stringify(options)}`, () => clean(page.goto(server.base + path, options)), path === '/slow' ? 250 : 80);
  for (const url of ['about:blank', 'data:text/html,<title>data</title>x', 'nonsense', 'http://127.0.0.1:1/', 'about:blank#x', 'javascript:1']) await tell(`goto ${url}`, () => clean(page.goto(url)));
  await tell('no referer twice', () => page.setExtraHTTPHeaders({ referer: 'http://a.test/' }).then(() => clean(page.goto(server.base + '/', { referer: 'http://b.test/' }))));
  server.close();
});

test('history', async ({ page }) => {
  const server = await site(), { tell, short } = watch(page, server), at = async () => [short(page.url()), await page.evaluate(() => [history.length, history.state, document.title, scrollY])];
  await tell('back from nowhere', () => page.goBack()); await page.goto(server.base + '/?1'); await page.goto(server.base + '/?2');
  await tell('back', () => page.goBack()); await say('at', at); await tell('forward', () => page.goForward()); await say('at', at); await tell('forward from the end', () => page.goForward());
  await tell('reload', () => page.reload()); await tell('pushState', () => page.evaluate(() => history.pushState({ a: 1 }, '', '/pushed'))); await say('at', at); await tell('replaceState', () => page.evaluate(() => history.replaceState({ a: 2 }, '', '?replaced'))); await say('at', at);
  await tell('back within', () => page.goBack()); await say('at', at); await tell('forward within', () => page.goForward()); await say('at', at);
  await tell('hash', () => page.evaluate(() => { location.hash = 'part'; })); await tell('the same hash', () => page.evaluate(() => { location.hash = 'part'; })); await tell('back over a hash', () => page.goBack()); await say('at', at);
  await tell('history.back()', async () => { await page.evaluate(() => history.back()); }); await say('at', at);
  await tell('replace', async () => { await Promise.all([page.waitForURL('**/child?by*'), page.evaluate(() => location.replace('/child?by=replace'))]); }); await say('at', at);
  await tell('reload by script', async () => { await Promise.all([page.waitForEvent('load'), page.evaluate(() => location.reload())]); });
  server.close();
});

test('waiting for one', async ({ page }) => {
  const server = await site(), { tell, short } = watch(page, server); await page.goto(server.base + '/');
  await tell('a link', async () => { const [response] = await Promise.all([page.waitForNavigation(), page.locator('#away').click()]); return response; }); await page.goto(server.base + '/');
  await tell('a click waits', async () => { await page.locator('#away').click(); return short(page.url()); }); await page.goto(server.base + '/');
  await tell('a hash', async () => { const [response] = await Promise.all([page.waitForNavigation(), page.locator('#hash').click()]); return [response, short(page.url())]; });
  await tell('a form', async () => { await Promise.all([page.waitForURL('**/child?q=*'), page.getByText('send').click()]); return short(page.url()); }); await page.goto(server.base + '/');
  await tell('Enter in a form', async () => { await page.locator('input').press('Enter'); await page.waitForURL(url => url.search === '?q=a+b'); return short(page.url()); }); await page.goto(server.base + '/');
  await tell('a post', async () => { const [request] = await Promise.all([page.waitForRequest(r => r.method() === 'POST'), page.locator('#post').click()]); return [request.postData(), request.postDataBuffer()!.length, request.headers()['content-type']]; }); await page.goto(server.base + '/');
  await tell('a popup', async () => { const [popup] = await Promise.all([page.waitForEvent('popup'), page.locator('#blank').click()]); await popup.waitForLoadState(); const url = short(popup.url()); await popup.close(); return url; });
  for (const [what, url] of [['a text', server.base + '/'], ['a glob', '**/'], ['a pattern', /127\.0\.0\.1:\d+\/$/], ['a function', (u: URL) => u.pathname === '/'], ['another', '**/none']] as any) await say(`waitForURL ${what}`, () => page.waitForURL(url, { timeout: 80 }).catch(e => { throw new Error(short(e.message)); }));
  await say('waitForNavigation in vain', () => page.waitForNavigation({ url: '**/none', timeout: 80 }).catch(e => { throw new Error(short(e.message)); }));
  await say('waitForLoadState', () => page.waitForLoadState('nothing' as any)); await say('waitUntil', () => page.goto(server.base, { waitUntil: 'nothing' as any }));
  server.close();
});

test('frames', async ({ page }) => {
  const server = await site(), { short, heard } = watch(page, server), tree = () => { const of = (f: any): any => [f.name(), short(f.url()), f.isDetached(), f.childFrames().map(of)]; return of(page.mainFrame()); };
  await page.goto(server.base + '/frames'); await say('tree', tree); await say('events', () => heard.filter(l => /^frame/.test(l)).sort());
  const left = page.frame('left')!, deep = page.frame({ url: /child\?2/ })!;
  await say('named', async () => [left.name(), await left.title(), left.parentFrame() === page.mainFrame(), left.page() === page, page.frame('none'), page.frames().length, await (await left.frameElement()).getAttribute('id'), await deep.evaluate(() => [parent !== top, frameElement?.getAttribute('name'), parent.location.href])]);
  await say('content', async () => [await left.locator('p').textContent(), await page.frameLocator('#l').locator('p').textContent(), await page.locator('#l').contentFrame().locator('p').textContent(), await (await (await page.$('#l'))!.contentFrame())!.innerText('p'), await (await left.$('p'))!.ownerFrame() === left]);
  heard.length = 0; await say('one goes elsewhere', async () => { const response = await left.goto(server.base + '/away'); return [short(response!.url()), short(left.url()), heard.filter(l => !/^(finished|console)/.test(l))]; });
  heard.length = 0; await say('its history', async () => { await page.goBack({ timeout: 1000 }).catch(e => console.log(e.message.split('\n')[0])); await left.waitForURL('**/child?1', { timeout: 1000 }); return [short(left.url()), short(page.url())]; });
  heard.length = 0; await say('one more', async () => { // A frame has its name once its document has come.
    const comes = page.waitForEvent('framenavigated'); await page.evaluate(() => { const f = document.createElement('iframe'); f.name = 'late'; f.src = '/child?3'; document.body.append(f); }); await comes; const late = page.frame('late')!; await late.waitForLoadState(); return [short(late.url()), heard.filter(l => /^frame/.test(l))]; });
  heard.length = 0; await say('one less', async () => { await page.evaluate(() => document.querySelector('#l')!.remove()); return [left.isDetached(), page.frames().length, heard.filter(l => /^frame/.test(l))]; });
  await say('asked afterwards', () => left.evaluate('1')); await say('its locator', () => left.locator('p').click({ timeout: 100 })); await say('its goto', () => left.goto(server.base + '/').catch(e => { throw new Error(short(e.message)); }));
  await say('setContent in one', async () => { await deep.setContent('<title>set</title><p>new</p>'); return [await deep.title(), await deep.content()]; });
  await say('while it waits', async () => { const waits = page.frame('late')!.waitForSelector('#never').catch(e => e.message); await page.evaluate(() => document.querySelector('iframe[name=late]')!.remove()); return waits; });
  await say('src of nothing', async () => { await page.setContent('<iframe></iframe><iframe src="about:blank"></iframe><iframe src="javascript:\'<b>x</b>\'"></iframe>'); return [tree(), await page.frames()[1].evaluate(() => [document.URL, document.compatMode, origin === parent.origin])]; });
  server.close();
});

test('its end', async ({ context }) => {
  const server = await site(), page = await context.newPage(), { heard } = watch(page, server); await page.goto(server.base + '/');
  await say('leaving asks', async () => { await page.locator('input').click(); await page.evaluate(() => addEventListener('beforeunload', e => e.preventDefault())); const asked: string[] = []; page.on('dialog', d => { asked.push(d.type(), d.message()); void d.dismiss(); }); await page.close({ runBeforeUnload: true }); await page.waitForTimeout(100); return [asked, page.isClosed()]; });
  const waits = [page.waitForEvent('popup'), page.waitForSelector('#never'), page.waitForURL('**/never'), page.evaluate(() => new Promise(() => {})), page.waitForRequest('**/never'), page.locator('#never').click()].map(p => p.catch((e: any) => e.message));
  await say('close', async () => { heard.length = 0; await page.close({ reason: 'enough' }); return [page.isClosed(), heard, await Promise.all(waits)]; });
  await say('afterwards', () => page.title()); await say('twice', () => page.close()); await say('goto', () => page.goto(server.base)); await say('url', () => page.url().replace(server.base, ''));
  server.close();
});
