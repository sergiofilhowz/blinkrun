import { test, expect, type BrowserContext, type Page } from '@playwright/test';

// Contexts that live longer than one test, or less.
const page1 = '<!doctype html><title>One</title><style>p { color: teal }</style><p>one</p><button>Add</button><script>document.querySelector("button").onclick = () => document.body.append("more")</script>';

test.describe('shared', () => {
  let context: BrowserContext, page: Page;
  test.beforeAll(async ({ browser }) => { context = await browser.newContext(); page = await context.newPage(); await page.setContent(page1); });
  test.beforeEach(async () => { await page.getByText('one').hover(); });
  test.afterAll(async () => { await page.getByText('one').hover(); await context.close(); });
  test('first of two', async () => { await page.getByRole('button').click(); });
  test('second of two', async () => { await page.getByRole('button').click(); await expect(page.getByText('more')).toHaveCount(0, { timeout: 300 }); });
  test('starts its own though it is recorded', async () => { await context.tracing.start(); });
});
test('leaves in the middle', async ({ page, context }) => {
  await page.setContent(page1);
  const click = page.getByText('nowhere').click().catch(error => error);
  await page.close();
  await click;
  await context.close();
});
