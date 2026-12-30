import { test } from '@playwright/test';
import { listen, say } from './say';

// `maxRetries`: only a connection that was reset is tried again, after 250 ms, then after 500 ms.
const steady = (what: () => Promise<any>) => async () => {
  try { return await what(); }
  catch (error: any) { error.message = error.message.replace(/127\.0\.0\.1:\d{4,}/g, 'server').replace(/(user-agent|date): .*/g, '$1'); throw error; }
};
test('requests that are sent again', async ({ request }) => {
  const seen: string[] = [];
  const server = await listen((q, s) => {
    let body = ''; q.on('data', chunk => body += chunk); q.on('end', () => {
      seen.push(`${q.method} ${q.url} ${body}`);
      const [, kind, times] = q.url!.split('/');
      if (kind === 'reset' && seen.filter(line => line.includes(q.url!)).length <= +times) return void q.socket.destroy();
      if (kind === 'away') { s.writeHead(302, { location: '/reset/1/after' }); return void s.end(); }
      s.statusCode = kind === 'bad' ? 500 : 200; s.end(`${q.url} ${body}`);
    });
  });
  const ask = async (name: string, path: string, options: object = {}) => {
    seen.length = 0; const began = Date.now();
    await say(name, steady(async () => { const a = await request.fetch(server.base + path, options); return [a.status(), await a.text(), a.url().replace(server.base, '')]; }));
    console.log(' ', seen.join('; '), Math.floor((Date.now() - began) / 250) * 250);
  };
  await ask('no retries', '/reset/1');
  await ask('one reset', '/reset/1', { maxRetries: 2 });
  await ask('two resets, with a body', '/reset/2', { maxRetries: 2, method: 'POST', data: 'the body' });
  await ask('more than allowed', '/reset/9', { maxRetries: 1 });
  await ask('a bad answer', '/bad', { maxRetries: 2 });
  await ask('a bad answer that fails', '/bad', { maxRetries: 2, failOnStatusCode: true });
  await ask('after a redirect', '/away', { maxRetries: 1 });
  await ask('redirects that are too many', '/away', { maxRetries: 1, maxRedirects: 0 });
  await ask('time runs out in between', '/reset/9', { maxRetries: 3, timeout: 400 });
  await ask('a negative number', '/reset/9', { maxRetries: -1 });
  server.close();
  await say('nobody there', steady(async () => (await request.get('http://127.0.0.1:9/', { maxRetries: 2 })).status()));
});
