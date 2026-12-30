import { test, expect } from '@playwright/test';

test.beforeEach(async ({ page }) => {
  await page.route('**/*', route => route.fulfill({ contentType: 'text/html', body: `<title>App</title><h1>Hello</h1><button data-qa="go" onclick="this.textContent = 'Done'">Go</button><input aria-label="Name"><button disabled>Off</button><div hidden>Secret</div><ul><li>One</li><li>Two</li></ul>` }));
  await page.goto('start');
});
test('passes', async ({ page, browserName, viewport }) => {
  expect(page.url()).toBe('http://app.test/base/start');
  await page.getByTestId('go').click();
  await expect(page.getByTestId('go')).toHaveText('Done');
  await page.getByLabel('Name').fill('Ana');
  await expect(page.getByLabel('Name')).toHaveValue('Ana');
  await expect(page).toHaveTitle('App');
  await expect(page.getByRole('listitem')).toHaveCount(2);
  console.log(browserName, viewport, await page.evaluate(() => [navigator.language, innerWidth, devicePixelRatio]));
});
test('assertion fails', async ({ page }) => { await expect(page.getByRole('heading')).toHaveText('Bye'); });
test('action times out', async ({ page }) => { await page.getByRole('button', { name: 'Off' }).click(); });
test('strictness', async ({ page }) => { await page.getByRole('button').click(); });
test('not found', async ({ page }) => { await page.getByText('Nowhere').click({ timeout: 200 }); });
test('test times out', async ({ page }) => { test.setTimeout(800); await page.waitForSelector('#never', { timeout: 0 }); });
test('two pages', async ({ page, context }) => { const other = await context.newPage(); await other.setContent('<p>other</p>'); await expect(other.locator('p')).toHaveText('other'); expect(context.pages().length).toBe(2); void page; });
test('page closed', async ({ page }) => { await page.close(); await page.click('h1'); });
test('navigation fails', async ({ page }) => { await page.unrouteAll(); await page.goto('http://127.0.0.1:1/'); });
test('page.on and steps', async ({ page }) => {
  page.on('dialog', dialog => dialog.accept('answer'));
  await test.step('ask', async () => { expect(await page.evaluate(() => prompt('?'))).toBe('answer'); });
  const [message] = await Promise.all([page.waitForEvent('console'), page.evaluate(() => console.log('hi', { a: 1 }))]);
  console.log(message.text());
  await page.screenshot();
  await page.keyboard.press('Tab');
  await page.waitForTimeout(10);
  await page.locator('li').filter({ hasText: 'Two' }).hover();
});
test('waits that fail', async ({ page }) => { await page.waitForEvent('download', { timeout: 100 }); });
test('waitForURL', async ({ page }) => { await page.waitForURL('**/other', { timeout: 100 }); });
test('forgotten', async ({ page }) => { void page.getByRole('button', { name: 'Off' }).click().catch(() => {}); await page.waitForTimeout(150); });
