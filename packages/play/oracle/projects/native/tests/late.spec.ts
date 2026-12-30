import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { expect, test } from '@playwright/test';

// A document whose body comes long after its head, while a video is recorded: the page shows nothing for a while, as the one before it did at first.

test.use({ video: 'on', trace: 'on' });

let server: Server;
let address: string;

test.beforeAll(async () => {
  server = createServer((request, response) => {
    const late = Number(new URL(request.url!, 'http://localhost').searchParams.get('late'));
    response.writeHead(200, { 'content-type': 'text/html' });
    response.flushHeaders();
    setTimeout(() => response.end(`<!doctype html><title>late</title><p>${late} ms</p>`), late);
  });
  await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));
  address = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
});

test.afterAll(() => new Promise<void>(resolve => { server.close(() => resolve()); }));

test('a body may come long after its head', async ({ page }) => {
  await page.goto(`${address}/?late=0`);
  for (const late of [0, 30, 60, 120, 400, 60]) {
    await page.goto(`${address}/?late=${late}`, { timeout: 5000 });
    await expect(page.locator('p')).toHaveText(`${late} ms`);
    console.log(late, await page.title());
  }
});
