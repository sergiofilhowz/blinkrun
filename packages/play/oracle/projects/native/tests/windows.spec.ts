// Windows that a script opens and uses in the same breath: where they go, and what the test hears of it.
import { test } from '@playwright/test';
import http from 'node:http';

const cases: Record<string, string> = {
  'location of a new window': `const w = window.open(''); w.location = '/one'`,
  'location, absolute': `const w = window.open(''); w.location = location.origin + '/one'`,
  'location of a written window': `const w = window.open(''); w.document.write('<p>x</p>'); w.location = '/one'`,
  'location.href': `const w = window.open(''); w.location.href = '/one'`,
  'location, later': `const w = window.open(''); setTimeout(() => { w.location = '/one' }, 100)`,
  'location of its document': `const w = window.open(''); w.document.location = '/one'`,
  'location of a new frame': `const f = document.createElement('iframe'); document.body.append(f); f.contentWindow.location = '/one'`,
  'two addresses': `const w = window.open(''); w.location = '/one'; w.location = '/two'`,
  'a message at once': `const w = window.open(''); w.onmessage = e => { w.document.title = e.data; w.location = '/' + e.data }; w.postMessage('one')`,
  'close at once': `window.open('/one').close()`,
  'close soon': `const w = window.open('/one'); setTimeout(() => w.close(), 0)`,
  'close an empty one': `window.open('').close()`,
};
for (const [name, script] of Object.entries(cases)) test(name, async ({ page, context }) => {
  const asked: string[] = [], told: string[] = [];
  const server = http.createServer((q, r) => { asked.push(q.url!); r.setHeader('content-type', 'text/html'); r.end(`<title>${q.url}</title><p>${q.url}`); });
  await new Promise<void>(done => server.listen(0, done));
  const base = `http://localhost:${(server.address() as any).port}`, short = (url: string) => url.replace(base, '');
  await page.goto(base + '/start');
  context.on('request', r => told.push('request ' + short(r.url())));
  // Of a window that is closed on its way Chromium says this now and then.
  if (!name.startsWith('close')) context.on('requestfailed', r => told.push(`failed ${short(r.url())} ${r.failure()?.errorText}`));
  context.on('page', p => {
    told.push('page ' + short(p.url()));
    p.on('close', () => told.push('close'));
    p.on('domcontentloaded', () => told.push('ready ' + short(p.url())));
    p.on('load', () => told.push('load ' + short(p.url())));
  });
  page.on('popup', p => told.push('popup ' + short(p.url())));
  await page.evaluate(script + ';0');
  await page.waitForTimeout(700);
  // An address left at once may have reached the server or not.
  if (/^(close|two)/.test(name) && asked[1] === '/one') asked.splice(1, 1);
  console.log(`${name}: ${told.join(', ')} | server ${asked.join(' ')} | now ${context.pages().map(p => short(p.url())).join(' ')}`);
  server.closeAllConnections(); server.close();
});
