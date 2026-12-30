import { test } from '@playwright/test';
import { writeFileSync } from 'node:fs';
import net from 'node:net';

// What Chromium keeps of an answer's headers, and which of them a 304 renews: the page reads each answer's.
const NAMES = ['Connection: keep-alive, X-Named', 'X-Named: 1', 'Keep-Alive: timeout=5', 'Proxy-Connection: keep-alive', 'Trailer: X-Later', 'Upgrade: h2c', 'TE: trailers', 'Proxy-Authenticate: Basic', 'Proxy-Authorization: x',
  'WWW-Authenticate: Basic', 'Clear-Site-Data: "x"', 'Set-Cookie: q=1', 'Set-Cookie2: q=1', 'Strict-Transport-Security: max-age=1', 'Public-Key-Pins: x', 'Expect-CT: x', 'Content-Range: bytes 0-1/2', 'Accept-Ranges: bytes',
  'Age: 1', 'Warning: 199 - x', 'Pragma: x', 'Via: 1.1 x', 'Alt-Svc: clear', 'Server: s', 'Server-Timing: a;dur=1', 'Allow: GET', 'Vary: X-Other', 'X-Private: 1', 'X-Plain: 1', 'NEL: {}', 'Report-To: {}', 'Refresh: 9', 'Link: </a>; rel=x', 'Content-Security-Policy: x',
  'Content-MD5: x', 'Content-Language: x', 'Content-Disposition: inline', 'Content-Location: /old', 'X-Content-Type-Options: nosniff', 'X-Content-Other: 1', 'X-WebKit-Other: 1', 'X-Frame-Options: DENY', 'X-XSS-Protection: 0', 'X-Twice: a', 'X-Twice: b', 'Date: Mon, 01 Jan 2024 00:00:00 GMT', 'Last-Modified: Mon, 01 Jan 2024 00:00:00 GMT', 'Expires: 0'];
const asked: string[] = [];

const server = net.createServer(s => {
  s.on('error', () => {});
  // One answer for each connection.
  s.once('data', d => {
    const text = d.toString(); const path = text.split(' ')[1];
    const same = /if-none-match/i.test(text);
    if (path !== '/') asked.push(path + ' ' + text.split('\r\n').filter(l => /^if-/i.test(l)).join(' '));
    const own = path.startsWith('/fresh') ? 'Cache-Control: max-age=1000, private="X-Private"' : 'Cache-Control: no-cache="X-Private"\r\nETag: "1"';
    if (path === '/quoted') return s.end('HTTP/1.1 200 OK\r\nContent-Length: 1\r\nCache-Control: max-age=1000, no-cache="X-A, X-Private", foo="no-store, private"\r\nX-Private: 1\r\nX-Plain: 1\r\n\r\nq');
    if (path === '/') return s.end('HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nContent-Length: 4\r\n\r\n<p>x');
    if (path === '/named' && same) return s.end('HTTP/1.1 304 Not Modified\r\nX-New: 1\r\n\r\n');
    if (same) return s.end(`HTTP/1.1 304 Not Modified\r\nETag: "2"\r\n${NAMES.map(n => n.replace(/: .*/, ': new')).join('\r\n')}\r\nContent-Length: 77\r\nContent-Type: text/new\r\nContent-Encoding: new\r\nContent-Location: /new\r\nX-New: 1\r\nX-New: 2\r\n\r\n`);
    s.end(`HTTP/1.1 200 OK\r\n${own}\r\n${NAMES.join('\r\n')}\r\nContent-Type: text/plain\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n0\r\n\r\n`);
  });
});
test('kept', async ({ page }) => {
  await new Promise<void>(k => server.listen(Number(process.env.PORT), '127.0.0.1', k));
  await page.goto(`http://127.0.0.1:${process.env.PORT}/`);
  const out: string[] = [];
  for (const path of ['/fresh', '/fresh', '/again', '/again', '/again', '/named', '/named', '/quoted', '/quoted']) {
    out.push('-- ' + path, ...await page.evaluate(async p => { const r = await fetch(p); const t = await r.text(); return [`${r.status} ${r.statusText} ${t}`, ...[...r.headers].map(([k, v]) => `${k}: ${v}`)]; }, path));
  }
  writeFileSync(`${process.env.OUT}/kept.txt`, [...out, '-- asked', ...asked].join('\n') + '\n');
  server.close();
});
