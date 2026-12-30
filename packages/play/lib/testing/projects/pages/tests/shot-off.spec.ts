import { test, expect } from '@playwright/test';
test.use({ screenshot: 'off' });
test('fails', async ({ page }) => { await page.setContent('<p>x</p>'); expect(1).toBe(2); });
