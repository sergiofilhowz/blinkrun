import { test } from '@playwright/test';
import { say } from './say';

test('paper', async ({ page }) => {
  await page.setContent(`<h1>Título (one)</h1><p>${'Many words here. '.repeat(600)}</p><p style="color: red">end</p>`);
  const count = async (options: any) => { const pdf = await page.pdf(options); return [pdf.subarray(0, 5).toString(), pdf.toString('latin1').match(/\/Type\s*\/Page\b/g)!.length]; };
  await say('letter', () => count({}));
  await say('a4', () => count({ format: 'A4', printBackground: true }));
  await say('wide', () => count({ format: 'A4', landscape: true, margin: { top: '1cm', bottom: 20 } }));
  await say('small', () => count({ width: '300px', height: '4in' }));
  await say('unknown', () => count({ format: 'B9' }));
  await say('wrong', () => count({ width: 'wide' }));
  await say('viewport', () => page.evaluate(() => [innerWidth, innerHeight, matchMedia('print').matches]));
});
