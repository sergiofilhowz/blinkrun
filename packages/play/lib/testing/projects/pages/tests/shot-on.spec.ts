import { test, expect } from '@playwright/test';
test.use({ screenshot: 'on' });
test('passes', async ({ page }) => { await page.setContent('<p>x</p>'); expect(1).toBe(1); });
