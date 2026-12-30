import { test } from '@playwright/test';
import { writeFileSync } from 'node:fs';
import http from 'node:http';
import { gzipSync } from 'node:zlib';

// The sizes that a page reads of its answers, from the network and from the cache.
const text = JSON.stringify(Array.from({ length: 4000 }, (_, i) => (i * 7919) % 10007));
// Nothing is pressed, or the size would be that of whoever runs the server.
const zipped = gzipSync(Buffer.from(text), { level: 0 });
const server = http.createServer((q, r) => {
  const keep = (extra: Record<string, string> = {}) => ({ 'Cache-Control': 'max-age=1000', 'Content-Type': 'application/json', ...extra });
  switch (q.url) {
    case '/': r.writeHead(200, { 'Content-Type': 'text/html' }); return r.end('<p>x');
    // Zipped, in many chunks.
    case '/pieces.json': case '/again.json': {
      const tag = '"1"';
      const own = q.url === '/again.json' ? { 'Cache-Control': 'no-cache', ETag: tag } : {};
      if (own.ETag && q.headers['if-none-match'] === tag) { r.writeHead(304, own); return r.end(); }
      r.writeHead(200, keep({ 'Content-Encoding': 'gzip', ...own }));
      for (let i = 0; i < zipped.length; i += 1000) r.write(zipped.subarray(i, i + 1000));
      return r.end();
    }
    case '/plain.json': r.writeHead(200, keep()); r.write('[1,'); r.write('2]'); return r.end();
    case '/length.json': r.writeHead(200, keep({ 'Content-Length': '5' })); return r.end('[1,2]');
    case '/moved.json': r.writeHead(301, keep({ Location: '/plain.json' })); return r.end('gone away');
    case '/close.json': r.socket!.end('HTTP/1.1 200 OK\r\nCache-Control: max-age=1000\r\nContent-Type: application/json\r\n\r\n[1,2,3]'); return;
    // A trailer.
    case '/trailer.json': r.socket!.end('HTTP/1.1 200 OK\r\nCache-Control: max-age=1000\r\nConnection: close\r\nTrailer: X-Sum\r\nTransfer-Encoding: chunked\r\n\r\n3;a=b\r\n[1]\r\n0\r\nX-Sum: 1\r\n\r\n'); return;
  }
  r.writeHead(404); r.end();
});
test('sizes', async ({ page }) => {
  await new Promise<void>(k => server.listen(Number(process.env.PORT), '127.0.0.1', k));
  await page.goto(`http://127.0.0.1:${process.env.PORT}/`);
  const out: string[] = [];
  for (const [method, path] of ['pieces', 'again', 'plain', 'length', 'moved', 'close', 'trailer'].flatMap(n => [['GET', `/${n}.json`], ['GET', `/${n}.json`], ['HEAD', `/${n}.json`], ['GET', `/${n}.json`]])) {
    out.push(`${method} ${path} ` + await page.evaluate(async ([method, path]) => {
      performance.clearResourceTimings();
      const got = (await (await fetch(path, { method })).text()).length;
      await new Promise(k => setTimeout(k, 60));
      const e = performance.getEntriesByType('resource')[0] as any;
      return [got, e?.transferSize, e?.encodedBodySize, e?.decodedBodySize, e?.responseStatus, e?.deliveryType].join(' | ');
    }, [method, path]));
  }
  writeFileSync(`${process.env.OUT}/sizes.txt`, out.join('\n') + '\n');
  server.close();
});
