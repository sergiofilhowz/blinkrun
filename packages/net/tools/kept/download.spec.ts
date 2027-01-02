// What a click on a link with `download` saves. The attribute counts for what the page may read; a link to another origin is followed like any
// other, and its answer says whether it is a file to keep, and its name.
import { test } from '@playwright/test';
import { appendFileSync, readFileSync } from 'fs';
import { createServer } from 'http';

const port = +process.env.PORT!;
const NEAR = `http://localhost:${port}`;
const FAR = `http://127.0.0.1:${port}`;
const say = (line: string) => appendFileSync(`${process.env.OUT}/download.txt`, line.replaceAll(String(port), 'PORT') + '\n');
const answers = [['text/plain', 'words'], ['text/plain; charset=utf-8', 'words'], ['text/html', '<!doctype html><p>words'], ['application/json', '{"a":1}'], ['text/csv', 'a,b'], ['application/pdf', '%PDF-1.4 words'], ['application/zip', 'PK'],
  ['application/octet-stream', '{"a":1}'], ['image/png', 'png'], ['', '<html>']];

test('what a link with `download` saves', async ({ page }) => {
  test.setTimeout(120000);
  const heard: string[] = [];
  const server = createServer((q, r) => {
    const u = new URL(q.url!, 'http://x'), h = q.headers;
    if (u.pathname === '/') return void r.writeHead(200, { 'content-type': 'text/html' }).end('<!doctype html><body>');
    if (u.pathname === '/favicon.ico' || h['sec-fetch-dest'] === 'image') return void r.writeHead(404).end();
    heard.push(`${q.method} ${h.host}${q.url} ${['sec-fetch-mode', 'sec-fetch-dest', 'sec-fetch-site', 'sec-fetch-user', 'upgrade-insecure-requests', 'accept', 'referer', 'cookie'].map((n) => `${n}=${h[n] ?? ''}`).join(' ')}`);
    if (u.pathname === '/away') return void r.writeHead(302, { location: `${NEAR}/file?type=0` }).end();
    const [type, body] = answers[+u.searchParams.get('type')!], has = (n: string) => u.searchParams.has(n);
    r.writeHead(+(u.searchParams.get('status') ?? 200), { ...(type && { 'content-type': type }), ...(has('nosniff') && { 'x-content-type-options': 'nosniff' }), ...(has('named') && { 'content-disposition': 'attachment; filename="given.bin"' }), 'cache-control': has('kept') ? 'max-age=100' : 'no-store', 'set-cookie': 'seen=1; SameSite=Lax' }).end(body);
  });
  await new Promise<void>((done) => server.listen(port, () => done()));
  const save = async (name: string, address: string) => {
    await page.goto(NEAR + '/'); heard.length = 0;
    const coming = page.waitForEvent('download', { timeout: 800 }).catch(() => null);
    await page.evaluate((address) => { const a = document.createElement('a'); a.href = address; a.download = 'mine.txt'; a.textContent = 'Save'; document.body.replaceChildren(a); }, address);
    await page.getByText('Save').click();
    const file = await coming, failure = file && await file.failure();
    say(`${name}: ${file ? `${file.suggestedFilename()} ${failure ?? JSON.stringify(readFileSync(await file.path(), 'utf8'))}` : 'nothing'}, the page is at ${page.url()}`);
    for (const line of heard) say('  ' + line);
  };
  for (const [i, [type]] of answers.entries()) for (const n of ['', '&nosniff']) await save(`far ${type || 'no type'}${n}`, `${FAR}/file?type=${i}${n}`);
  await save('far, named by its server', `${FAR}/file?type=0&nosniff&named`);
  await save('far, refused', `${FAR}/file?type=2&nosniff&status=403`);
  for (const lap of ['kept', 'kept, again']) await save(`far, ${lap}`, `${FAR}/file?type=0&nosniff&kept`);
  // Not all of them: Chromium stops after ten in a row.
  for (const i of [0, 2, 5]) await save(`near ${answers[i][0]}`, `${NEAR}/file?type=${i}&nosniff`);
  await save('near, named by its server', `${NEAR}/file?type=0&named`);
  await save('near, led on', `${NEAR}/away`);
  await save('data', 'data:text/html,words');
  server.closeAllConnections(); server.close();
});
