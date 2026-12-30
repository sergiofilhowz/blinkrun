import { test, expect } from '@playwright/test';
test.use({ viewport: { width: 400, height: 300 }, colorScheme: 'dark', extraHTTPHeaders: { 'x-test': '1' }, storageState: { cookies: [], origins: [{ origin: 'http://app.test', localStorage: [{ name: 'k', value: 'v' }] }] }, contextOptions: { reducedMotion: 'reduce' } });
test('options', async ({ page }) => {
  let headers: any;
  await page.route('**/*', route => { headers = route.request().headers(); return route.fulfill({ contentType: 'text/html', body: '<p>x</p>' }); });
  await page.goto('/');
  console.log(headers['x-test'], await page.evaluate(() => [innerWidth, matchMedia('(prefers-color-scheme: dark)').matches, matchMedia('(prefers-reduced-motion: reduce)').matches, localStorage.getItem('k')]));
});
test.describe('request', () => { test('fixture', async ({ request }) => { await expect(request.get('http://127.0.0.1:1/x')).rejects.toThrow('ECONNREFUSED'); }); });
test('own context', async ({ browser }) => {
  const context = await browser.newContext();
  const page = await context.newPage();
  await page.setContent('<p>x</p>');
  console.log(await page.evaluate(() => [navigator.language, innerWidth]));
  await expect(page.locator('p')).toHaveText('y');
});
test('slowMo', async ({ playwright }) => {
  const browser = await playwright.chromium.launch({ slowMo: 400 }), page = await browser.newPage(), rests: any = {};
  const time = async (name: string, run: () => Promise<any>) => { const start = Date.now(); await run().catch(() => {}); rests[name] = Date.now() - start >= 400; };
  await time('goto', () => page.goto('data:text/html,<input id=a><select><option>1<option>2</select><button>B</button>'));
  await time('evaluate', () => page.evaluate(() => 1));
  await time('fill', () => page.locator('#a').fill('x'));
  await time('inputValue', () => page.inputValue('#a'));
  await time('press', () => page.press('#a', 'b'));
  await time('selectOption', () => page.locator('select').selectOption('2'));
  await time('a click that fails', () => page.locator('i').click({ timeout: 1 }));
  await time('mouse', () => page.mouse.move(1, 2));
  await time('keyboard', () => page.keyboard.type('x'));
  await time('count', () => page.locator('input').count());
  console.log(JSON.stringify(rests));
  await browser.close();
});
