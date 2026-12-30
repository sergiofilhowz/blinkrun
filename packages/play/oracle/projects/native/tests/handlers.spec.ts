import { test, expect } from '@playwright/test';
import { say } from './say';

const cover = `<style>#cover { position: fixed; inset: 0; background: #fff }</style>
  <button id="go" onclick="document.title += 'go '">Go</button><p id="late"></p>
  <div id="cover" hidden><button id="close" onclick="this.parentNode.hidden = true; document.title += 'closed '">Close</button></div>`;

test('takes away what covers', async ({ page }) => {
  await page.setContent(cover);
  let calls = 0;
  await page.addLocatorHandler(page.locator('#cover'), async cover => { calls++; await cover.locator('button').click(); });
  await page.getByText('Go').click();
  await page.evaluate(() => document.getElementById('cover')!.hidden = false);
  await page.getByText('Go').click();
  await say('title', () => page.title());
  await page.evaluate(() => { document.getElementById('cover')!.hidden = false; setTimeout(() => document.getElementById('late')!.textContent = 'here', 50); });
  await expect(page.locator('#late')).toHaveText('here');
  await say('calls', () => calls);
  await page.removeLocatorHandler(page.locator('#cover'));
  await page.evaluate(() => document.getElementById('cover')!.hidden = false);
  await say('covered', () => page.getByText('Go').click({ timeout: 500 }));
  await say('calls', () => calls);
});

test('times and what stays', async ({ page }) => {
  await page.setContent(cover);
  await page.addLocatorHandler(page.locator('#cover'), async () => { await page.evaluate(() => document.title += 'seen '); }, { times: 1 });
  await page.evaluate(() => document.getElementById('cover')!.hidden = false);
  await say('stays', () => page.getByText('Go').click({ timeout: 500 }));
  await page.addLocatorHandler(page.locator('#go'), async () => { await page.evaluate(() => document.title += 'every '); }, { noWaitAfter: true, times: 2 });
  await say('close', () => page.getByText('Close').click());
  await say('title', () => page.title());
});

test('waits for a navigation', async ({ page }) => {
  await page.route('**/*', async route => {
    const path = new URL(route.request().url()).pathname;
    if (path === '/none') { await new Promise(done => setTimeout(done, 200)); return route.fulfill({ status: 204 }); }
    if (path === '/slow') await new Promise(done => setTimeout(done, 300));
    await route.fulfill({ contentType: 'text/html', body: `<title>${path}</title><h1>Title</h1><b>${path}</b><button onclick="location.href = '/slow'">Go</button><i onclick="location.href = '/none'">None</i>` });
  });
  await page.goto('http://site.test/first');
  await page.evaluate(() => { location.href = '/slow'; });
  await say('new', () => page.locator('b').textContent());
  await page.goto('http://site.test/first');
  await page.evaluate(() => { location.href = '/slow'; });
  await expect(page.locator('b')).toHaveText(/./);
  await say('after an assertion', () => page.locator('b').textContent());
  await page.goto('http://site.test/first');
  await page.evaluate(() => { location.href = '/slow'; });
  await say('missing', () => page.locator('u').click({ timeout: 800 }));
  await page.goto('http://site.test/first');
  await page.evaluate(() => { location.href = '/none'; });
  await say('missing', () => page.locator('u').click({ timeout: 800 }));
  await say('url', () => page.url());
});
