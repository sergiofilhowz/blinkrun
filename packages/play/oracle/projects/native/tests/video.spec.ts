import { test } from '@playwright/test';
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { say } from './say';

// Not in `runs`: Playwright's recorder hangs in the container of the comparisons, so there is nothing to hold this against.
test.use({ video: { mode: 'on', size: { width: 320, height: 240 } }, viewport: { width: 640, height: 480 } });

test.describe.serial('recorded', () => {
  let folder = '';

  test('a page', async ({ page }, info) => {
    folder = info.outputDir;
    await page.setContent('<h1>One</h1><div style="height: 100px; background: teal"></div>');
    await page.waitForTimeout(300);
    await page.setContent('<h1>Two</h1>');
    await page.waitForTimeout(300);
    await say('path', async () => (await page.video()!.path()).endsWith('.webm'));
  });

  test('its film', async () => {
    await say('files', async () => readdirSync(folder));
    const film = readFileSync(`${folder}/video.webm`);
    await say('film', async () => [film.subarray(0, 4).toString('hex'), statSync(`${folder}/video.webm`).size > 500]);
    // Track entries of WebM: the width and height of the picture.
    await say('size', async () => ['b0820140', 'ba81f0'].map(it => film.includes(Buffer.from(it, 'hex'))));
  });
});
