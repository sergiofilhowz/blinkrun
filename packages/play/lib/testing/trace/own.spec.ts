import { test, expect } from '@playwright/test';
import * as fs from 'node:fs';

// What a test records itself with `context.tracing`.
test.use({ trace: 'off' });
const page1 = '<!doctype html><title>One</title><style>p { color: teal }</style><p>one</p><button>Add</button><script>document.querySelector("button").onclick = () => document.body.append("more")</script>';
const said = async (run: () => Promise<any>) => { try { await run(); return 'nothing'; } catch (error: any) { return error.message; } };

test('starts and stops', async ({ context, page }, info) => {
  const { tracing } = context, told = [await said(() => tracing.stop()), await said(() => tracing.stop({ path: info.outputPath('never.zip') })), await said(() => tracing.stopChunk()), await said(() => tracing.startChunk()), await said(() => tracing.group('without a trace')), await said(() => tracing.groupEnd())];
  await tracing.start({ snapshots: true, screenshots: true, sources: true, title: 'a title' });
  told.push(await said(() => tracing.start({ sources: true })));
  await page.setContent(page1);
  await tracing.group('outer');
  await page.getByRole('button').click();
  await tracing.group('inner', { location: { file: info.file, line: 3, column: 2 } });
  await expect(page.getByText('more')).toBeVisible();
  await page.getByText('one').click();
  await tracing.groupEnd();
  await page.getByText('one').hover();
  await tracing.groupEnd();
  await tracing.groupEnd();
  await tracing.group('never ends');
  await page.title();
  await tracing.stop({ path: info.outputPath('whole.zip') });
  told.push(await said(() => tracing.stop({ path: info.outputPath('again.zip') })));
  fs.writeFileSync(info.outputPath('told.txt'), told.join('\n') + '\n');
});
test('chunks', async ({ context, page }, info) => {
  const { tracing } = context;
  await tracing.start({ snapshots: true });
  await page.route('**/*', route => route.fulfill({ contentType: 'text/html', body: page1 }));
  await page.goto('/first');
  await tracing.startChunk({ title: 'the first' });
  await page.getByRole('button').click();
  await tracing.stopChunk({ path: info.outputPath('first.zip') });
  await page.getByRole('button').click();
  await tracing.startChunk();
  await page.getByRole('button').click();
  await tracing.stopChunk();
  await tracing.startChunk({ title: 'the third' });
  const waiting = page.getByRole('button').click({ position: { x: 3, y: 4 } });
  await waiting;
  await page.close();
  await tracing.stopChunk({ path: info.outputPath('third.zip') });
  await tracing.stop();
});
