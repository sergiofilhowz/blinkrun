import { expect, test } from '@playwright/test';
import type { Request } from '@playwright/test';
import { Shop } from './orders.page';

const shop = new Shop();
test.beforeAll(() => shop.begin());
test.afterAll(() => shop.end());
const address = () => `/counter?shop=${shop.id}`;

test.describe('Counter', () => {
  test('tea takes three minutes', async ({ page }) => {
    await page.clock.install();
    await page.goto(address());
    await page.getByRole('button', { name: 'Brew' }).click();
    await expect(page.getByRole('timer')).toHaveText('3 minutes');
    await page.clock.fastForward('02:00');
    await expect(page.getByRole('timer')).toHaveText('1 minutes');
    await page.clock.fastForward(60_000);
    await expect(page.getByRole('timer')).toHaveText('Ready');
  });

  test('says how long it is open', async ({ page }) => {
    await page.clock.setFixedTime(new Date('2026-10-08T12:00:00'));
    await page.goto(address());
    await expect(page.getByTestId('hours')).toHaveText('Open for 6 hours');
  });

  test('a jar has its own menu', async ({ page }) => {
    await page.goto(address());
    await page.getByRole('button', { name: 'Rose' }).click({ button: 'right', position: { x: 12, y: 8 } });
    const item = page.getByRole('menuitem', { name: 'Take down Rose' });
    await expect(item).toBeVisible();
    const jar = await page.getByRole('button', { name: 'Rose' }).boundingBox(), menu = await item.boundingBox();
    expect(menu!.x).toBeCloseTo(jar!.x + 12, 0);
    expect(menu!.y).toBeCloseTo(jar!.y + 8, 0);
  });

  test('jars are chosen one by one or together', async ({ page }) => {
    await page.goto(address());
    const mint = page.getByRole('button', { name: 'Mint' }), rose = page.getByRole('button', { name: 'Rose' });
    await mint.click();
    await rose.click();
    await expect(mint).toHaveAttribute('aria-pressed', 'false');
    await mint.click({ modifiers: ['ControlOrMeta'] });
    await expect(mint).toHaveAttribute('aria-pressed', 'true');
    await expect(rose).toHaveAttribute('aria-pressed', 'true');
    await mint.click({ delay: 400 });
    await expect(page.getByRole('status')).toHaveText('Mint was held');
  });

  test('a jar is carried along the shelf', async ({ page }) => {
    await page.goto(address());
    const mint = page.getByRole('button', { name: 'Mint' }), before = (await mint.boundingBox())!;
    expect(before.width).toBeCloseTo(40.4, 1);
    await page.mouse.move(before.x + 20, before.y + 15);
    await page.mouse.down();
    await page.mouse.move(before.x + 140, before.y + 15, { steps: 4 });
    await page.mouse.up();
    expect((await mint.boundingBox())!.x).toBeCloseTo(before.x + 120, 0);
  });

  test('closes once', async ({ page }) => {
    const asked: Request[] = [];
    page.on('request', request => { if (request.url().endsWith('/counter')) asked.push(request); });
    await page.goto(address());
    expect(await page.getByLabel('The sign is out').isChecked()).toBe(true);
    await page.getByLabel('Note').focus();
    await page.keyboard.type('tea', { delay: 60 });
    await expect(page.getByRole('status')).toHaveText('3 drafts');
    const answer = page.waitForResponse('**/counter');
    await page.getByRole('button', { name: 'Close' }).click();
    expect((await answer).ok()).toBe(true);
    await expect(page.getByRole('status')).toHaveText('Closed');
    expect(asked.map(request => `${request.method()} ${request.postData()}`)).toEqual(['POST closed']);
  });
});

test.describe('Counter in the evening', () => {
  test.beforeEach(({ page }) => page.clock.setFixedTime(new Date('2026-10-08T22:00:00')));

  test('is closed', async ({ page }) => {
    await page.goto(address());
    await expect(page.getByTestId('hours')).toHaveText('Closed for today');
  });
});

test.describe('Counter by touch', () => {
  test.use({ hasTouch: true });

  test('the shelf is marked with a finger', async ({ page }) => {
    await page.goto(address());
    const shelf = (await page.getByRole('region', { name: 'Shelf' }).boundingBox())!;
    await page.touchscreen.tap(shelf.x + 200, shelf.y + 90);
    await expect(page.getByRole('status')).toHaveText('Touched at 200, 90');
  });
});
