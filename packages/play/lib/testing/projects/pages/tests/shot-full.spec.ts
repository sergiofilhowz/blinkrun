import { test, expect } from '@playwright/test';
test.use({ screenshot: { mode: 'only-on-failure', fullPage: true } });
test('fails', async ({ page }) => { await page.setContent('<p style="height:900px">x</p>'); expect(1).toBe(2); });
test('closed page', async ({ page }) => { await page.setContent('<p>x</p>'); await page.close(); expect(1).toBe(2); });
test('no page', async () => { expect(1).toBe(2); });
