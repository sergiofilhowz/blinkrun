import { test, expect } from '@playwright/test';
test('files, routes and proxies', async ({ request }) => {
  for (const [path, accept] of [['/', 'text/html'], ['/assets/app.js', '*/*'], ['/some/route', 'text/html'], ['/missing.js', 'text/javascript'], ['/api/hello?x=1', '*/*'], ['/api', '*/*'], ['/api/none', '*/*']]) {
    const response = await request.get(path, { headers: { accept } });
    console.log(path, response.status(), response.headers()['content-type'], JSON.stringify(response.headersArray().filter(each => each.name === 'set-cookie')), await response.text());
  }
  console.log(await (await request.post('/api/save', { data: { a: 1 } })).text());
});
test('a websocket through the proxy', async ({ baseURL }) => {
  const socket = new WebSocket(baseURL!.replace('http', 'ws') + '/ws/room?id=1');
  const text = await new Promise((resolve, reject) => { socket.onmessage = event => resolve(event.data); socket.onerror = () => reject(new Error('no socket')); });
  expect(text).toBe('hello from /room?id=1');
  const closed = new Promise(resolve => (socket.onclose = resolve));
  socket.close();
  await closed;
});
