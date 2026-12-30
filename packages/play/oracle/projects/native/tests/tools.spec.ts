import { expect, test } from '@playwright/test';
import { say } from './say';

test('requests held by a session', async ({ page }) => {
  const cdp = await page.context().newCDPSession(page);
  const seen: string[] = [];
  cdp.on('Fetch.requestPaused', ({ requestId, request, resourceType }: any) => {
    seen.push(`${request.method} ${request.url} ${resourceType} ${request.postData ?? ''}`);
    const url = new URL(request.url);
    if (url.pathname === '/fail') { cdp.send('Fetch.failRequest', { requestId, errorReason: 'ConnectionRefused' }).catch(() => {}); return; }
    const type = url.pathname === '/' ? 'text/html' : 'application/json';
    cdp.send('Fetch.fulfillRequest', { requestId, responseCode: url.pathname === '/created' ? 201 : 200, responseHeaders: [{ name: 'Content-Type', value: type }, { name: 'X-Mine', value: '1' }], body: Buffer.from(type === 'text/html' ? '<title>held</title>' : '{"a":"é"}').toString('base64') }).catch(() => {});
  });
  await cdp.send('Fetch.enable', { patterns: [{ urlPattern: 'http://site.test/*' }] });
  await page.goto('http://site.test/');
  await say('title', () => page.title());
  await say('fetch', () => page.evaluate(async () => { const r = await fetch('/created', { method: 'POST', body: 'hi' }); return [r.status, r.headers.get('x-mine'), await r.json()]; }));
  await say('failed', () => page.evaluate(() => fetch('/fail').then(() => 'came', e => String(e))));
  await say('seen', () => seen);
  await say('unknown', () => cdp.send('Fetch.fulfillRequest', { requestId: 'none', responseCode: 200 }));
  await say('no such method', () => (cdp as any).send('Nothing.here'));
  await cdp.detach();
  await say('detached', () => cdp.send('Network.enable'));
});

test('what a session hears of the network', async ({ page }) => {
  await page.route('http://site.test/**', route => route.fulfill({ status: route.request().url().endsWith('/lost') ? 404 : 200, contentType: route.request().url().endsWith('.js') ? 'text/javascript' : 'text/html', body: route.request().url().endsWith('.js') ? '1' : '<script src="/a.js"></script>' }));
  const cdp = await page.context().newCDPSession(page);
  const urls = new Map<string, string>(), heard: string[] = [];
  cdp.on('Network.requestWillBeSent', ({ requestId, request, type }: any) => { urls.set(requestId, request.url); heard.push(`sent ${request.method} ${request.url} ${type}`); });
  cdp.on('Network.responseReceived', ({ requestId, response, type }: any) => heard.push(`answer ${urls.get(requestId)} ${response.status} ${response.mimeType} ${type} ${!!response.fromDiskCache}`));
  cdp.on('Network.loadingFinished', ({ requestId }: any) => heard.push(`end ${urls.get(requestId)}`));
  await cdp.send('Network.enable');
  await page.goto('http://site.test/');
  await page.evaluate(() => fetch('/lost').then(r => r.text()));
  await expect.poll(() => heard.filter(line => line.startsWith('end')).length).toBe(3);
  await say('heard', () => heard.sort());
});

test('layers and frames', async ({ page }) => {
  await page.setContent('<div style="background: rgb(0, 128, 0); width: 100px; height: 100px"></div>');
  const cdp = await page.context().newCDPSession(page);
  let layers = 0;
  cdp.on('LayerTree.layerTreeDidChange', (event: any) => { if (event.layers) layers = event.layers.length; });
  await cdp.send('LayerTree.enable');
  // Chromium tells of layers when it makes a frame, and a busy one may have made the last before it was asked.
  await expect.poll(async () => { await page.evaluate(() => { document.body.style.outline = `${1 + Math.random()}px solid white`; }); return layers; }).toBeGreaterThan(0);
  const frame: any = await new Promise(done => { cdp.on('Page.screencastFrame', done); void cdp.send('Page.startScreencast', { format: 'png', everyNthFrame: 1 }); });
  await cdp.send('Page.screencastFrameAck', { sessionId: frame.sessionId });
  await cdp.send('Page.stopScreencast');
  await say('frame', () => page.evaluate(async data => {
    const image = new Image(); image.src = 'data:image/png;base64,' + data; await image.decode();
    const canvas = document.createElement('canvas'); canvas.width = image.naturalWidth; canvas.height = image.naturalHeight;
    const context = canvas.getContext('2d')!; context.drawImage(image, 0, 0);
    return [image.naturalWidth, image.naturalHeight, [...context.getImageData(50, 50, 1, 1).data], [...context.getImageData(300, 300, 1, 1).data]];
  }, frame.data));
});
