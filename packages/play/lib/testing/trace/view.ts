// The viewer of Playwright, in Chromium, with traces of any program (in the container of Playwright): view.ts OUT trace.zip…
// For each trace: a picture of the viewer, every snapshot it can show, and, for each `page.screenshot()` whose picture the test
// attached as "picture", the snapshot after that call beside it, with the share of points that differ. In place of a trace the
// folder of our HTML report: its links are followed.
import * as fs from 'node:fs';
import * as http from 'node:http';
import { createRequire } from 'node:module';
import * as path from 'node:path';

const core = process.env.PLAYWRIGHT_CORE!, require = createRequire(core + '/package.json'), { chromium } = require(core), { getComparator } = require(core + '/lib/server/utils/comparators.js');
const { PNG } = require(core + '/lib/utilsBundle.js');
const [out, ...zips] = process.argv.slice(2), viewer = core + '/lib/vite/traceViewer';
const types: Record<string, string> = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.webmanifest': 'application/manifest+json', '.ttf': 'font/ttf', '.zip': 'application/zip' };
const server = http.createServer((request, response) => {
  const { pathname } = new URL(request.url!, 'http://localhost'), [, at] = /^\/report(\d+)\//.exec(pathname) ?? [], file = at ? path.join(zips[+at], pathname.slice(8 + at.length) || 'index.html') : pathname.startsWith('/trace/') ? viewer + pathname.slice(6) : zips[+pathname.slice(1).split('.')[0]];
  if (!file || !fs.existsSync(file)) { response.writeHead(404); response.end(); return; }
  response.writeHead(200, { 'content-type': types[path.extname(file)] ?? 'application/octet-stream' });
  response.end(fs.readFileSync(file));
});
await new Promise<void>(resolve => { server.listen(0, '127.0.0.1', resolve); });
const base = `http://localhost:${(server.address() as any).port}`, browser = await chromium.launch();
let failed = false;
for (const [i, zip] of zips.entries()) {
  if (fs.statSync(zip).isDirectory()) {
    const context = await browser.newContext(), page = await context.newPage();
    await page.goto(`${base}/report${i}/`);
    await page.getByRole('button', { name: /^All/ }).click();
    for (const test of await page.locator('details.test > summary').all()) await test.click();
    await page.waitForTimeout(200);
    const links = page.getByRole('link', { name: 'View trace' }), count = await links.count();
    for (const link of await links.all()) {
      const [opened] = await Promise.all([context.waitForEvent('page'), link.click()]);
      await opened.locator('.action-title').first().waitFor({ timeout: 20000 });
      await opened.close();
    }
    if (!count) failed = true;
    console.log(`${zip}: ${count} links to traces open`);
    await context.close();
    continue;
  }
  const folder = path.join(out, path.basename(path.dirname(zip)) || String(i));
  fs.mkdirSync(folder, { recursive: true });
  const context = await browser.newContext({ viewport: { width: 1280, height: 800 } }), page = await context.newPage(), errors: string[] = [], trace = `${base}/${i}.zip`;
  page.on('pageerror', (error: Error) => errors.push(error.message));
  page.on('console', (message: any) => { if (message.type() === 'error') errors.push(message.text()); });
  await page.goto(`${base}/trace/index.html?trace=${encodeURIComponent(trace)}`);
  await page.locator('.action-title').first().waitFor({ timeout: 20000 });
  const actions: string[] = await page.locator('.action-title').allInnerTexts();
  await page.locator('.action-title').last().click();
  await page.waitForTimeout(500);
  await page.screenshot({ path: path.join(folder, 'viewer.png') });
  // The model of the viewer itself, as its worker has it.
  const model = await page.evaluate(async (url: string) => (await fetch(`contexts?trace=${encodeURIComponent(url)}`)).json(), trace);
  const attached = model.flatMap((c: any) => c.actions).flatMap((a: any) => a.attachments ?? []).filter((a: any) => a.name === 'picture');
  const calls = model.flatMap((c: any) => c.actions.filter((a: any) => a.pageId).map((a: any) => ({ ...a, page: a.pageId }))), shots = calls.filter((a: any) => a.method === 'screenshot' && a.class === 'Page');
  let shown = 0, empty = 0, at = 0;
  const show = async (call: any, name: string) => {
    const info = await page.evaluate(async (url: string) => (await fetch(url)).json(), `${base}/trace/snapshotInfo/${call.page}?trace=${encodeURIComponent(trace)}&name=${encodeURIComponent(name)}`);
    if (info.error) { errors.push(`${name}: ${info.error}`); return; }
    const view = await context.newPage();
    await view.setViewportSize(info.viewport);
    await view.goto(`${base}/trace/snapshot/${call.page}?trace=${encodeURIComponent(trace)}&name=${encodeURIComponent(name)}`, { waitUntil: 'load' });
    await view.waitForTimeout(150);
    const picture = await view.screenshot({ path: path.join(folder, `${name}.png`) });
    if (!(await view.evaluate(() => document.body?.innerText.trim()))) empty++;
    shown++;
    await view.close();
    return picture;
  };
  for (const call of calls) for (const name of [call.beforeSnapshot, call.inputSnapshot, call.afterSnapshot]) if (name) {
    const picture = await show(call, name);
    if (!picture || !shots.includes(call) || name !== call.afterSnapshot || !attached[at]) continue;
    const own = Buffer.from(await page.evaluate(async (url: string) => btoa(String.fromCharCode(...new Uint8Array(await (await fetch(url)).arrayBuffer()))), `${base}/trace/sha1/${attached[at].sha1}?trace=${encodeURIComponent(trace)}`), 'base64');
    fs.writeFileSync(path.join(folder, `picture-${++at}.png`), own);
    const { width, height } = PNG.sync.read(own), result = getComparator('image/png')(picture, own, { threshold: 0.2 }), count = +(/^(\d+) pixels/.exec(result?.errorMessage ?? '')?.[1] ?? (result ? width * height : 0));
    if (result?.diff) fs.writeFileSync(path.join(folder, `picture-${at}-diff.png`), result.diff);
    console.log(`  picture ${at}: ${(100 * count / (width * height)).toFixed(2)} % differ`);
  }
  if (errors.length) failed = true;
  console.log(`${zip}: ${actions.length} actions in the list, ${shown} snapshots shown, ${empty} empty${errors.length ? `\n  ${[...new Set(errors)].join('\n  ')}` : ''}`);
  await context.close();
}
await browser.close();
server.close();
process.exitCode = failed ? 1 : 0;
