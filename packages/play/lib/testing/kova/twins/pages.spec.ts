import { expect, test } from '@playwright/test';
import { OrdersPage, Shop } from './orders.page';

const shop = new Shop();
test.beforeAll(() => shop.begin());
test.afterAll(() => shop.end());

test.describe('Pages', () => {
  test('a dialog that is refused keeps the order', async ({ page }) => {
    const screen = new OrdersPage(page);
    await screen.open(shop);
    let message = '';
    page.once('dialog', async dialog => { message = dialog.message(); await dialog.dismiss(); });
    await page.getByRole('button', { name: 'Remove Ada' }).click();
    expect(message).toBe('Remove the order of Ada?');
    await page.reload();
    await expect(screen.row('Ada')).toBeVisible();
  });

  test('an order has a page of its own', async ({ page }) => {
    const screen = new OrdersPage(page);
    await screen.open(shop);
    await page.getByRole('link', { name: 'Grace' }).click();
    await expect(page).toHaveURL(/\/orders\/\d+\?/);
    await expect(page.getByText('For Grace')).toBeVisible();
    await page.goBack();
    await expect(screen.row('Grace')).toBeVisible();
  });

  test('two people see the same list', async ({ page, browser }) => {
    const other = await browser.newContext();
    const screen = new OrdersPage(page), theirs = new OrdersPage(await other.newPage());
    await screen.open(shop);
    await theirs.open(shop);
    await theirs.order('Rosalind');
    await expect(screen.row('Rosalind')).toBeVisible();
    await other.close();
  });

  test('nobody stays at the list', async ({ page }) => {
    await expect.poll(() => shop.visitors()).toBe(0);
    await new OrdersPage(page).open(shop);
    expect(await shop.visitors()).toBe(1);
  });
});

test.describe('The cache', () => {
  test('the sign is asked for once', async ({ page }) => {
    const session = await page.context().newCDPSession(page);
    let cached = 0;
    session.on('Network.requestServedFromCache', () => { cached++; });
    session.on('Network.responseReceived', ({ response }) => { if (response.fromDiskCache) cached++; });
    await session.send('Network.enable');
    await page.goto('/sign');
    await expect(page.getByRole('img', { name: 'Open' })).toBeVisible();
    expect(cached).toBe(0);
    await page.goto('/sign?again');
    await expect(page.getByRole('img', { name: 'Open' })).toBeVisible();
    await expect.poll(() => cached).toBeGreaterThan(0);
  });
});

test.describe('On a phone', () => {
  test.use({ viewport: { width: 390, height: 844 } });

  test('the sections make room', async ({ page }) => {
    await new OrdersPage(page).open(shop);
    await expect(page.getByRole('navigation')).toBeHidden();
  });
});
