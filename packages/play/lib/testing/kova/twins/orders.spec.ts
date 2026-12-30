import { expect, test } from '@playwright/test';
import { OrdersPage, Shop } from './orders.page';

test.describe('Orders', () => {
  const shop = new Shop();
  test.beforeAll(() => shop.begin());
  test.afterAll(() => shop.end());

  test('a person saves an order', async ({ page }) => {
    const screen = new OrdersPage(page);
    await screen.open(shop);
    await test.step('fills in the form', async () => {
      await expect(screen.save).toBeDisabled();
      await screen.customer.fill('Edith');
      await page.getByLabel('Kind').selectOption('coffee');
      await page.getByLabel('A gift').check();
    });
    await test.step('saves it', async () => {
      const saved = page.waitForResponse(response => response.request().method() === 'POST' && response.url().endsWith('/orders'));
      await screen.save.click();
      const answer = await saved;
      expect(answer.status()).toBe(201);
      await expect(screen.status).toHaveText('Saved the order of Edith');
      await expect(screen.row('Edith')).toContainText('coffee, a gift');
    });
  });

  test('Enter saves too', async ({ page }) => {
    const screen = new OrdersPage(page);
    await screen.open(shop);
    await screen.customer.fill('Mary');
    await page.keyboard.press('Enter');
    await expect(screen.row('Mary')).toBeVisible();
    await expect(screen.customer).toHaveValue('');
  });

  test('a list that comes late is waited for', async ({ page }) => {
    const screen = new OrdersPage(page);
    await page.goto(shop.address());
    await expect(screen.row('Ada')).toHaveCount(1);
    await expect(screen.rows.first()).toContainText(/^Ada, tea/);
  });

  for (const name of ['Ada', 'Grace']) {
    test(`a search finds ${name}`, async ({ page }) => {
      const screen = new OrdersPage(page);
      await screen.open(shop);
      await page.getByLabel('Search').fill(name.toLowerCase());
      await expect(screen.rows).toHaveCount(1);
      await expect(screen.rows).toContainText(name);
    });
  }

  test('the server gets an order in time', async ({ page }) => {
    const screen = new OrdersPage(page);
    await screen.open(shop);
    const before = (await shop.orders()).length;
    await screen.order('Joan');
    await expect.poll(async () => (await shop.orders()).length).toBe(before + 1);
  });

  test("an order that isn't saved is told", async ({ page }) => {
    const screen = new OrdersPage(page);
    await page.route('**/orders', route => route.fulfill({ status: 500, body: '{}' }));
    await page.goto(shop.address());
    await screen.customer.fill('Nobody');
    await screen.save.click();
    await expect(screen.status).toHaveText('The order was not saved');
  });
});
