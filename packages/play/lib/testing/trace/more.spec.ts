import { test, expect } from '@playwright/test';
import * as http from 'node:http';
import type { AddressInfo } from 'node:net';

// What a page of one's own server does: navigation, windows, files, waits, handles, requests without a page, groups.
const html = (title: string, body: string) => `<!doctype html><html><head><title>${title}</title><link rel="stylesheet" href="/style.css"></head><body>${body}</body></html>`;
const pages: Record<string, [string, string | Buffer, http.OutgoingHttpHeaders?]> = {
  '/': ['text/html', html('First', `<h1>First</h1><a href="/second?a=1&b=two">Second</a> <a href="/popup" target="_blank">Window</a> <a href="/file" download>File</a>
<button id="changes">Change rules</button><button id="later">Later</button><div class="box">box</div><ul></ul><dialog>A dialog <button>Close</button></dialog><div popover>A popover</div>
<div contenteditable>editable</div><input type="file"><div style="height: 900px; background: linear-gradient(white, teal)">tall</div><p id="end">The end</p>
<script src="/script.js"></script>`)],
  '/second': ['text/html', html('Second', '<h1>Second</h1><form action="/posted" method="post"><input name="q" value="1"><button>Send</button></form>'), { 'set-cookie': ['a=b; Path=/; HttpOnly', 'c=d; SameSite=Lax'] }],
  '/posted': ['text/html', html('Posted', '<h1>Posted</h1>')],
  '/popup': ['text/html', html('Window', '<h1>Window</h1>')],
  '/style.css': ['text/css', 'body { font-family: sans-serif } .box { width: 120px; height: 40px; background: gold }'],
  '/script.js': ['text/javascript', `document.querySelector('#changes').onclick = () => { document.styleSheets[0].insertRule('.box { background: tomato !important }', 0); };
document.querySelector('#later').onclick = async () => { await fetch('/slow'); document.querySelector('ul').innerHTML = '<li>one</li><li>two</li>'; };`],
  '/slow': ['application/json', '{"slow":true}'],
  '/file': ['application/octet-stream', Buffer.from([0, 1, 2, 255]), { 'content-disposition': 'attachment; filename="four.bin"' }],
  '/json': ['application/json', '{"ok":true}'],
};
let server: http.Server;
test.beforeAll(async () => {
  server = http.createServer((request, response) => {
    const { pathname } = new URL(request.url!, 'http://localhost'), page = pages[pathname];
    if (pathname === '/redirect') { response.writeHead(302, { location: '/second' }); response.end(); return; }
    setTimeout(() => { response.writeHead(page ? 200 : 404, { 'content-type': page?.[0] ?? 'text/plain', ...page?.[2] }); response.end(page?.[1] ?? 'not here'); }, pathname === '/slow' ? 60 : 0);
  });
  await new Promise<void>(resolve => { server.listen(0, '127.0.0.1', resolve); });
});
test.afterAll(() => { server.close(); });
const address = () => `http://127.0.0.1:${(server.address() as AddressInfo).port}`;

test('walks', async ({ page, context }, info) => {
  const picture = async () => { await info.attach('picture', { body: await page.screenshot(), contentType: 'image/png' }); };
  await context.addCookies([{ name: 'mine', value: '1', url: address() }]);
  await page.goto(address());
  await picture();
  await page.locator('#changes').click();
  await picture();
  const answered = page.waitForResponse('**/slow');
  await page.locator('#later').click();
  expect(await (await answered).json()).toEqual({ slow: true });
  await expect(page.locator('li')).toHaveCount(2);
  await page.locator('dialog').evaluate((dialog: any) => dialog.showModal());
  await picture();
  await page.getByRole('button', { name: 'Close' }).focus();
  await page.locator('dialog').evaluate((dialog: any) => dialog.close());
  await page.locator('[popover]').evaluate((popover: any) => popover.showPopover());
  await picture();
  await page.locator('[contenteditable]').fill('written');
  await page.locator('input[type=file]').setInputFiles({ name: 'a.txt', mimeType: 'text/plain', buffer: Buffer.from('a') });
  await page.evaluate(() => window.scrollTo(0, 500));
  await picture();
  const [popup] = await Promise.all([page.waitForEvent('popup'), page.getByText('Window').click()]);
  await expect(popup).toHaveTitle('Window');
  await popup.close();
  const [download] = await Promise.all([page.waitForEvent('download'), page.getByText('File').click()]);
  expect(download.suggestedFilename()).toBe('four.bin');
  await page.getByText('Second').click();
  await page.waitForURL('**/second?*');
  await page.waitForLoadState();
  const handle = await page.$('h1');
  expect(await handle!.textContent()).toBe('Second');
  const title = await page.evaluateHandle(() => document.title);
  expect(await title.jsonValue()).toBe('Second');
  await page.getByRole('button', { name: 'Send' }).click();
  await expect(page).toHaveURL(/posted/);
  await page.goBack();
  await page.waitForTimeout(20);
  expect.soft(await page.title()).toBe('Second');
  await picture();
});
test('asks without a page', async ({ request, context }) => {
  expect(await (await request.get(`${address()}/json`)).json()).toEqual({ ok: true });
  expect((await context.request.post(`${address()}/nowhere`, { data: { a: 1 } })).status()).toBe(404);
  await context.tracing.group('a group');
  await (await context.newPage()).goto(`${address()}/redirect`);
  await context.tracing.groupEnd();
  expect(2).toBe(3);
});
test('two contexts', async ({ browser }) => {
  for (const name of ['popup', 'second']) {
    const context = await browser.newContext(), page = await context.newPage();
    await page.goto(`${address()}/${name}`);
    if (name === 'popup') await context.close();
  }
});
