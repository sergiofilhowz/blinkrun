import { test as base } from '@playwright/test';
import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';
import { say } from './say';

const answers: Record<string, [Record<string, string>, string]> = {
  '/': [{ 'content-type': 'text/html' }, `<a href="/plain">plain</a> <a href="/named" download>named</a> <a href="/typed.txt" download="mine.txt">mine</a> <a href="/header" download="mine.txt">header</a>
    <a href="data:text/plain,hello" download="data.txt">data</a> <a href="/binary">binary</a> <a href="/utf">utf</a> <a href="/a%20b/c%C3%A9.bin">coded</a> <a href="/none">none</a>
    <button onclick="const a = document.createElement('a'); a.href = window.URL.createObjectURL(new Blob(['blob!'], { type: 'text/plain' })); a.download = 'blob.txt'; a.click()">blob</button>
    <button onclick="const a = document.createElement('a'); a.href = window.URL.createObjectURL(new Blob(['blob!'], { type: 'text/plain' })); a.download = ''; a.click()">unnamed</button>`],
  '/plain': [{ 'content-type': 'text/plain', 'content-disposition': 'attachment; filename="report 1.txt"' }, 'plain'],
  '/named': [{ 'content-type': 'application/pdf' }, 'named'],
  '/typed.txt': [{ 'content-type': 'text/plain' }, 'typed'],
  '/header': [{ 'content-type': 'text/plain', 'content-disposition': 'attachment; filename=theirs.txt' }, 'header'],
  '/binary': [{ 'content-type': 'application/zip' }, 'binary'],
  '/utf': [{ 'content-type': 'application/zip', 'content-disposition': "attachment; filename=plain.zip; filename*=UTF-8''relat%C3%B3rio.zip" }, 'utf'],
  '/a%20b/c%C3%A9.bin': [{ 'content-type': 'application/octet-stream' }, 'coded'],
  '/none': [{ 'content-type': 'application/json', 'content-disposition': 'attachment' }, '{}'],
};
const test = base.extend<{}, { site: string }>({
  site: [async ({}, use) => {
    const server = createServer((request, response) => { const [headers, body] = answers[request.url!] ?? [{}, '']; response.writeHead(answers[request.url!] ? 200 : 404, headers); response.end(body); });
    await new Promise<void>(done => server.listen(8735, done));
    await use('http://localhost:8735');
    server.closeAllConnections(); server.close();
  }, { scope: 'worker' }],
});

test('names and contents', async ({ page, site }, info) => {
  await page.goto(site + '/');
  for (const name of ['plain', 'named', 'mine', 'header', 'data', 'binary', 'utf', 'coded', 'none', 'blob', 'unnamed']) {
    const [download] = await Promise.all([page.waitForEvent('download'), page.getByText(name, { exact: true }).click()]);
    await say(name, async () => {
      const to = info.outputPath('saved', name);
      await download.saveAs(to);
      return [download.suggestedFilename().replace(/^[0-9a-f-]{36}/, 'id'), download.url().replace(/[0-9a-f-]{36}$/, 'id'), await download.failure(), readFileSync(to, 'utf8'), readFileSync(await download.path(), 'utf8')];
    });
  }
  await say('page', () => page.url());
});

test('goto of a download', async ({ page, site }) => {
  const waits = page.waitForEvent('download');
  await say('goto', () => page.goto(site + '/plain'));
  await say('name', async () => (await waits).suggestedFilename());
  await say('delete', async () => (await waits).delete());
  await say('cancel', async () => (await waits).cancel());
});
