import { expect, test } from '@playwright/test';
import { say } from './say';

test('a new page has loaded', async ({ context }) => {
  for (const state of ['domcontentloaded', 'load', 'networkidle'] as const) {
    const page = await context.newPage(), heard: string[] = [], began = Date.now();
    page.on('load', () => heard.push('load')); page.on('domcontentloaded', () => heard.push('domcontentloaded'));
    await say(state, () => page.waitForLoadState(state, { timeout: 3000 }));
    const took = Date.now() - began;
    await say('took', () => [took < 200 ? 'nothing' : took < 1200 ? 'half a second' : 'long', heard]);
  }
});

test('windows and their opener', async ({ page, context }) => {
  await context.route('http://site.test/**', route => route.fulfill({ contentType: 'text/html', body: '<!doctype html><title>' + new URL(route.request().url()).pathname + '</title><a href=/linked target=_blank>link</a>' }));
  await page.goto('http://site.test/first');
  const opened = page.waitForEvent('popup');
  await page.evaluate(() => { (window as any).w = window.open('/second', 'named'); });
  const popup = await opened;
  await popup.waitForLoadState();
  await say('the popup', async () => [popup.url(), await popup.title(), await popup.evaluate(() => [opener !== null, opener?.location.pathname, window.name]), (await popup.opener()) === page]);
  await page.evaluate(() => { (window as any).heard = new Promise(done => addEventListener('message', e => done(e.data))); });
  await popup.evaluate(() => opener.postMessage({ from: document.title }, '*'));
  await say('its message', () => page.evaluate(() => (window as any).heard));
  await popup.close();
  await say('closed', () => page.waitForFunction(() => (window as any).w.closed).then(() => true));
  const linked = context.waitForEvent('page');
  await page.getByText('link').click();
  await say('a link', async () => { const other = await linked; await other.waitForLoadState(); return [other.url(), await other.evaluate(() => opener === null), await other.evaluate(() => document.referrer)]; });
});

test('what a page asks on its socket is there when Playwright looks', async ({ page }) => {
  await page.routeWebSocket('ws://site.test/', ws => ws.onMessage(message => { setTimeout(() => ws.send(message === 'load' ? 'one,two,three' : 'heard'), 50); }));
  await page.route('http://site.test/', route => route.fulfill({ contentType: 'text/html', body: `<!doctype html><button onclick="setTimeout(open_it, 200)">open</button><div id=r></div><script>
    const ws = new WebSocket('ws://site.test/'); ws.onmessage = e => { for (const word of e.data.split(',')) document.querySelector('.box')?.insertAdjacentHTML('beforeend', '<i>' + word + '</i>'); };
    function open_it() { document.getElementById('r').innerHTML = '<div class=box>Loading</div>'; ws.send('load'); }
  </script>` }));
  await page.goto('http://site.test/');
  await page.waitForTimeout(100);
  await page.getByRole('button').click();
  await expect(page.locator('.box')).toBeVisible();
  await say('words', () => page.locator('.box i').count());
});

test('a click waits until the scripts and styles of a page have stopped moving its target', async ({ page }) => {
  for (const [name, move] of [
    ['frames', `const began = performance.now(); (function step() { const t = Math.min((performance.now() - began) / 400, 1), left = 20 * (1 - t); box.style.transform = 'translateX(' + left + 'px)'; if (t < 1) requestAnimationFrame(step); })()`],
    ['animation', `box.animate([{ transform: 'translateX(20px)' }, { transform: 'none' }], { duration: 400 })`],
    ['transition', `box.style.transform = 'translateX(20px)'; box.getBoundingClientRect(); box.style.transition = 'transform 400ms linear'; box.style.transform = ''`],
    ['timers', `const began = performance.now(), id = setInterval(() => { const t = Math.min((performance.now() - began) / 400, 1); box.style.transform = 'translateX(' + 20 * (1 - t) + 'px)'; if (t === 1) clearInterval(id); }, 5)`],
  ]) {
    await page.setContent(`<!doctype html><button id=open onclick="${move.replaceAll('"', '&quot;')}">open</button><div id=box style="width:28px"><button id=close style="width:28px;height:28px;padding:0">x</button></div><script>
      const end = box.getBoundingClientRect().x; window.heard = []; for (const kind of ['mousedown', 'mouseup', 'click']) box.addEventListener(kind, e => heard.push([kind, e.target.id, Math.abs(box.getBoundingClientRect().x - end) < 1]));</script>`);
    for (let i = 0; i < 3; i++) { await page.locator('#open').click(); await page.locator('#close').click(); }
    await say(name, () => page.evaluate(() => [(window as any).heard.length, (window as any).heard.filter((one: any) => one[1] !== 'close' || !one[2])]));
  }
});
