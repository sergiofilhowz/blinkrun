import { test } from '@playwright/test';
import { writeFileSync } from 'node:fs';
import net from 'node:net';

// A server that ends a connection without having said so, or says more than it was asked, and still reads what comes: a `POST` gets
// there once. (A `GET` may get there twice with us: the pool looks before it writes only when that matters.)
const seen: string[] = [];
const server = net.createServer(s => {
  s.on('error', () => {});
  s.on('data', d => {
    const path = d.toString().split(' ').slice(0, 2).join(' ');
    if (path.startsWith('POST')) seen.push(path);
    const r = 'HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nContent-Length: 2\r\n\r\nok';
    if (path.includes('extra')) s.write(r + 'more');           // Bytes that nobody asked for.
    else if (path.includes('late')) { s.write(r); setTimeout(() => s.end(), 50); }
    else if (path.includes('stay')) s.write(r);
    else s.end(r);
  });
});
test('once', async ({ page }) => {
  await new Promise<void>(k => server.listen(Number(process.env.PORT), '127.0.0.1', k));
  await page.goto(`http://127.0.0.1:${process.env.PORT}/`);
  await page.evaluate(async () => {
    for (const kind of ['once', 'late', 'extra', 'stay']) for (const method of ['GET', 'POST']) for (let i = 0; i < 3; i++) {
      const r = await fetch(`/${kind}?${method}${i}`, { method, body: method === 'POST' ? 'x' : undefined, cache: 'no-store' });
      await r.text(); await new Promise(k => setTimeout(k, 120));
    }
  });
  writeFileSync(`${process.env.OUT}/once.txt`, seen.join('\n') + '\n');
  server.close();
});
