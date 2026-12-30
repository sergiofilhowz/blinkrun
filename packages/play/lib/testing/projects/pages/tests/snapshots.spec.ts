import { test, expect } from '@playwright/test';
const html = '<style>body { margin: 0 } div { width: 60px; height: 40px; background: #36c }</style><div></div><ul><li>One</li><li>Two</li></ul><button>Go</button>';
test.beforeEach(async ({ page }) => { await page.setViewportSize({ width: 200, height: 120 }); await page.setContent(html); });
test('missing picture', async ({ page }) => { await expect(page).toHaveScreenshot(); });
test('same picture', async ({ page }) => { await expect(page.locator('div')).toHaveScreenshot('blue.png'); });
test('other picture', async ({ page }) => { await page.locator('div').evaluate(e => { e.style.background = '#c33'; }); await expect(page.locator('div')).toHaveScreenshot('blue-old.png'); });
test('other size', async ({ page }) => { await page.locator('div').evaluate(e => { e.style.width = '61px'; }); await expect(page.locator('div')).toHaveScreenshot(['sub', 'size.png'], { maxDiffPixels: 3 }); });
test('not a picture', async ({ page }) => { await expect(page.locator('div')).not.toHaveScreenshot('blue.png'); });
test('text', () => { expect('one\ntwo\n').toMatchSnapshot('text.txt'); expect('new').toMatchSnapshot('new.txt'); });
test('other text', () => { expect('one\nTWO\n').toMatchSnapshot('text.txt'); });
test('soft text', () => { expect.soft('one\nTWO\n').toMatchSnapshot({ name: 'text.txt' }); expect(Buffer.from([1, 2, 3])).toMatchSnapshot('data.bin'); });
test('aria', async ({ page }) => {
  await expect(page.locator('body')).toMatchAriaSnapshot(`
    - list:
      - listitem: One
      - listitem: Two
    - button "Go"
  `);
});
test('aria differs', async ({ page }) => {
  await expect(page.locator('body')).toMatchAriaSnapshot(`
    - list:
      - listitem: One
      - listitem: Three
  `, { timeout: 200 });
});
test('aria empty', async ({ page }) => { await expect(page.getByRole('list')).toMatchAriaSnapshot(''); });
test('aria file', async ({ page }) => { await expect(page.getByRole('list')).toMatchAriaSnapshot({ name: 'list.aria.yml' }); });
test('aria of the page', async ({ page }) => { console.log(await page.locator('body').ariaSnapshot()); });
