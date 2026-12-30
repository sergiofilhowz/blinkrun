import { test, expect } from '@playwright/test';
test('what waits while a navigation is under way', async ({ page }) => {
  await page.route('**/*', async route => {
    const path = new URL(route.request().url()).pathname;
    if (path === '/slow') await new Promise(done => setTimeout(done, 300));
    await route.fulfill({ contentType: 'text/html', body: `<title>${path}</title><b>${path}</b><button onclick="location.href='/slow'">go</button><iframe srcdoc="<i>in ${path}</i>"></iframe>` });
  });
  const does: Record<string, () => Promise<unknown>> = {
    evaluate: () => page.evaluate(() => location.pathname), title: () => page.title(), textContent: () => page.locator('b').textContent(), count: () => page.locator('b').count(), isVisible: () => page.locator('b').isVisible(),
    waitForFunction: () => page.waitForFunction(() => location.pathname).then(h => h.jsonValue()), content: () => page.content().then(c => c.match(/<b>.*<\/b>/)![0]), screenshot: () => page.screenshot().then(() => page.evaluate(() => location.pathname)),
    all: () => page.locator('b').all().then(a => a.length), 'in a frame': () => page.frameLocator('iframe').locator('i').textContent(), 'expect': async () => { await expect(page.locator('b')).toHaveText(/./); return page.locator('b').textContent(); }, 'keyboard': () => page.keyboard.press('a'), mouse: () => page.mouse.move(5, 5), bounding: () => page.locator('b').boundingBox().then(b => b!.x), 'click a': () => page.locator('b').click(),
  };
  for (const how of ['evaluate', 'click']) for (const [name, f] of Object.entries(does)) {
    await page.goto('http://site.test/first');
    if (how === 'click') await page.click('button', { noWaitAfter: true }); else await page.evaluate(() => { location.href = '/slow'; });
    const t = Date.now(); let r; try { r = await f(); } catch (e) { r = (e as Error).message.split('\n')[0]; }
    const waits = Date.now() - t > 200;
    console.log('@@', how, name + ':', r, waits ? 'waits' : 'at once');
    // Playwright's goto fails when it meets the end of a navigation that nobody waited for.
    await page.waitForTimeout(waits ? 30 : 400);
  }
});
