import { expect, test } from '@playwright/test';
import { say } from './say';

test('pictures', async ({ page }) => {
  await page.setContent('<body style="margin: 0"><div style="background: #336699; width: 60px; height: 40px"></div>');
  const kind = (bytes: Buffer) => [bytes.length > 100, bytes.subarray(0, 4).toString('hex')];
  await say('png', async () => kind(await page.screenshot()));
  await say('jpeg', async () => kind(await page.screenshot({ type: 'jpeg', quality: 50 })));
  await say('element', async () => kind(await page.locator('div').screenshot()));
  await say('zero', () => page.locator('div').evaluate(e => { e.style.height = '0'; }).then(() => page.locator('div').screenshot({ timeout: 500 })));
  await say('clip', () => page.screenshot({ clip: { x: 5000, y: 5000, width: 10, height: 10 } }));
  await say('stable', () => expect(page.locator('#none')).toHaveScreenshot('none.png', { timeout: 500 }));
});
