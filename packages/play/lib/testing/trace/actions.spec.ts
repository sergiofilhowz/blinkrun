import { test, expect } from '@playwright/test';
const page1 = `<!doctype html><html><head><title>One</title><link rel="stylesheet" href="/style.css"><style>#red { color: red }</style></head><body>
<h1 id="red">Hello</h1><button onclick="console.log('clicked', { a: 1 }); document.querySelector('p').textContent = 'Changed'">Press me</button>
<input name="who" placeholder="Who"><input type="checkbox" checked><select><option>a</option><option selected>b</option></select><textarea>text</textarea>
<p>Text &amp; more</p><div style="height: 60px; overflow: auto" id="scroll"><div style="height: 400px; background: linear-gradient(red, blue)">tall</div></div>
<canvas width="40" height="40"></canvas><img src="/dot.svg" alt="dot"><iframe src="/frame.html" width="200" height="60"></iframe><div id="host"></div>
<script>const shadow = document.querySelector('#host').attachShadow({ mode: 'open' }); shadow.innerHTML = '<b>In the shadow</b><slot></slot>';
const sheet = new CSSStyleSheet(); sheet.replaceSync('b { color: green }'); shadow.adoptedStyleSheets = [sheet];
const c = document.querySelector('canvas').getContext('2d'); c.fillStyle = 'purple'; c.fillRect(5, 5, 30, 30);</script></body></html>`;
test.beforeEach(async ({ page }) => {
  await page.route('**/*', route => {
    const { pathname } = new URL(route.request().url());
    if (pathname === '/style.css') return route.fulfill({ contentType: 'text/css', body: 'body { font-family: sans-serif; background: #eef }' });
    if (pathname === '/dot.svg') return route.fulfill({ contentType: 'image/svg+xml', body: '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20"><circle cx="10" cy="10" r="8" fill="orange"/></svg>' });
    if (pathname === '/frame.html') return route.fulfill({ contentType: 'text/html', body: '<body>framed <button>inner</button></body>' });
    if (pathname === '/api') return route.fulfill({ json: { ok: true, got: route.request().postDataJSON() } });
    if (pathname === '/none') return route.abort();
    return route.fulfill({ contentType: 'text/html', body: page1 });
  });
});
test('passes', async ({ page }, info) => {
  await page.goto('/');
  await page.getByRole('button', { name: 'Press me' }).click();
  await expect(page.locator('p')).toHaveText('Changed');
  await page.getByPlaceholder('Who').fill('me');
  await page.getByPlaceholder('Who').press('End');
  await page.locator('input[type=checkbox]').uncheck();
  await page.locator('select').selectOption('a');
  await page.locator('#scroll').evaluate(element => { element.scrollTop = 50; });
  await test.step('a step', async () => {
    await page.frameLocator('iframe').getByRole('button').click();
    expect(1 + 1).toBe(2);
  });
  expect(await page.evaluate(async () => (await fetch('/api', { method: 'POST', body: '{"x":1}', headers: { 'content-type': 'application/json' } })).json())).toEqual({ ok: true, got: { x: 1 } });
  await page.evaluate(() => fetch('/none').catch(() => {}));
  await page.locator('p').textContent();
  await page.keyboard.press('Tab');
  await page.mouse.move(10, 10);
  await info.attach('picture', { body: await page.screenshot(), contentType: 'image/png' });
  await info.attach('note', { body: 'attached', contentType: 'text/plain' });
  console.log('to stdout');
});
test('fails', async ({ page }) => {
  await page.goto('/');
  await page.evaluate(() => { setTimeout(() => { throw new Error('in the page'); }, 0); });
  page.once('dialog', dialog => dialog.accept());
  await page.evaluate(() => alert('hello'));
  await expect(page.locator('h1')).toHaveText('Other', { timeout: 300 });
});
test('waits in vain', async ({ page }) => {
  await page.goto('/');
  await page.locator('#nowhere').click({ timeout: 300 });
});
