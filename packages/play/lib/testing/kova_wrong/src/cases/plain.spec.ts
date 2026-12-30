import { expect, test } from '@playwright/test';

test('a TypeScript spec goes on', async ({ page }) => {
  await page.setContent('<p>here</p>');
  await expect(page.locator('p')).toHaveText('here');
});
