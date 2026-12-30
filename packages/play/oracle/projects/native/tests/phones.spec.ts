import { expect, test } from '@playwright/test';
import { say } from './say';

// Pages on a phone are laid out for another width than its window has, and shown at a scale.
test.use({ viewport: { width: 400, height: 800 }, isMobile: true, hasTouch: true, deviceScaleFactor: 2 });

const page_of = (meta: string) => `${meta}<style>body { margin: 0; height: 3000px } button { position: absolute; font: 16px monospace; border: 0; width: 100px; height: 40px }</style>
<button style="left: 20px; top: 30px">One</button><button style="left: 250px; top: 900px">Two</button><button style="left: 300px; top: 2500px">Three</button>
<script>document.title = ''; onclick = e => { document.title += [e.target.textContent, e.clientX, e.clientY, e.pageX, e.pageY].join() + ' '; }</script>`;
// Width and height of a PNG.
const size = (png: Buffer) => [png.readUInt32BE(16), png.readUInt32BE(20)].join('x');

for (const [name, meta] of Object.entries({
  'no meta': '', 'the device\'s width': '<meta name=viewport content="width=device-width, initial-scale=1">', 'a width of its own': '<meta name=viewport content="width=600">',
})) test(name, async ({ page }) => {
  await page.setContent(page_of(meta));
  await say('sizes', () => page.evaluate(() => [innerWidth, innerHeight, document.documentElement.clientWidth, visualViewport!.scale.toFixed(3)].join()));
  for (const button of ['One', 'Two', 'Three']) await page.getByRole('button', { name: button }).click();
  await say('clicks', () => page.title());
  await page.evaluate(() => scrollTo(0, 0));
  await say('window', async () => size(await page.screenshot()));
  await say('clip', async () => size(await page.screenshot({ clip: { x: 10, y: 20, width: 200, height: 100 } })));
  await say('clip beyond', async () => size(await page.screenshot({ clip: { x: 300, y: 700, width: 2000, height: 2000 } })));
  await say('full page', async () => size(await page.screenshot({ fullPage: true })));
  await say('element', async () => size(await page.getByRole('button', { name: 'Two' }).screenshot()));
  await say('in view', () => expect(page.getByRole('button', { name: 'Three' })).toBeInViewport({ timeout: 300 }));
});
