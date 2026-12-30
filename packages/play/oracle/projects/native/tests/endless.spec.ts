import { expect, test } from '@playwright/test';
import { say } from './say';

// Playwright gets no text of a page that hangs; blinkrun has one.
process.env.PLAYWRIGHT_NO_COPY_PROMPT = '1';

// Scripts of pages that never end: their test fails when its time is over, its hooks run, and the tests after it go on.
test.afterEach(async ({ page }, info) => {
  await say(`after "${info.title}"`, () => [info.status, info.errors.map(e => e.message), page.isClosed()]);
});

test('an evaluate', async ({ page }) => {
  test.setTimeout(1500);
  await page.setContent('<button>One</button>');
  await page.evaluate(() => { while (true); });
});

test('goes on after it', async ({ page }) => {
  await page.setContent('<button>Two</button>');
  await expect(page.getByRole('button')).toHaveText('Two');
});

test('a timer of the page', async ({ page }) => {
  test.setTimeout(1500);
  await page.setContent('<button onclick="document.title = 1">One</button><script>setTimeout(() => { for (;;) document.title += ""; }, 100)</script>');
  await page.waitForFunction(() => document.title === 'never');
});

test('microtasks', async ({ page }) => {
  test.setTimeout(1500);
  await page.evaluate(() => { const again = (): Promise<void> => Promise.resolve().then(again); return again(); });
});

test('a listener that a click calls', async ({ page }) => {
  test.setTimeout(1500);
  await page.setContent('<button onclick="while (true) [1, 2].map(x => x)">One</button>');
  await page.getByRole('button').click();
  await page.getByRole('button').click();
});

test('a frame', async ({ page }) => {
  test.setTimeout(1500);
  await page.setContent('<iframe srcdoc="<p>Text</p><script>setTimeout(() => { while (true); }, 100)</script>"></iframe>');
  await page.waitForFunction(() => document.title === 'never');
});

test('one with an end takes its time', async ({ page }) => {
  await page.setContent('<p>Text</p>');
  expect(await page.evaluate(() => { const begin = Date.now(); let n = 0; while (Date.now() - begin < 1300) n++; return n > 0; })).toBe(true);
  await expect(page.locator('p')).toHaveText('Text');
});
