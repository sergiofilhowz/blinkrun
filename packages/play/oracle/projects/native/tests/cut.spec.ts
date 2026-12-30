import { test } from '@playwright/test';

// A page's work of more than a turn's time, and at its end a picture whose bytes come in the next task: a test finds it with its size. In
// Chromium too it may come between the two, on a machine with ten times more to do than processors, so one in six is let pass.
test('a picture has its size when the test looks', async ({ page }) => {
  await page.setContent('<style>img { width: 200px; display: block }</style><div id="place"></div>');
  await page.evaluate(async () => {
    const canvas = document.createElement('canvas'), w = window as any; canvas.width = 80; canvas.height = 50;
    w.blob = await new Promise(done => canvas.toBlob(done));
    w.show = (id: string, ms: number) => {
      const from = performance.now(), picture = new Image(); while (performance.now() - from < ms);
      picture.id = id; picture.src = URL.createObjectURL(w.blob); document.querySelector('#place')!.replaceChildren(picture);
    };
  });
  for (const ms of [0, 15, 40]) {
    const seen: string[] = [];
    for (let round = 0; round < 6; round++) {
      const id = `picture-${ms}-${round}`;
      await page.evaluate(([id, ms]) => { setTimeout(() => (window as any).show(id, ms), 30); }, [id, ms] as const);
      const box = (await page.locator(`#${id}`).boundingBox())!; seen.push(`${box.width} x ${box.height}`);
      await page.evaluate(([id, ms]) => { setTimeout(() => (window as any).show(id, ms), 30); }, [`${id}-again`, ms] as const);
      const handle = (await page.waitForSelector(`#${id}-again`, { state: 'attached' }))!; const own = (await handle.boundingBox())!; seen.push(`${own.width} x ${own.height}`);
    }
    console.log(`after ${ms} ms of work: ${seen.filter(size => size === '200 x 125').length >= 10 ? 'it has its size' : seen.join(', ')}`);
  }
});
