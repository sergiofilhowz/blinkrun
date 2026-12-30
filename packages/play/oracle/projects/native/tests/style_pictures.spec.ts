// Which pictures that only styles name a page asks for, and that it asks soon.
import { test } from '@playwright/test';
import http from 'node:http';
test('images of styles', async ({ page }) => {
  const server = http.createServer((q, r) => { r.setHeader('content-type', q.url === '/' ? 'text/html' : 'image/svg+xml'); r.end(q.url === '/' ? '<!doctype html><body><p>text</p>' : '<svg xmlns="http://www.w3.org/2000/svg" width="9" height="9"/>'); });
  await new Promise<void>(k => server.listen(0, '127.0.0.1', k)); const base = `http://127.0.0.1:${(server.address() as any).port}`;
  let t = 0; const told: string[] = []; page.on('request', r => told.push(`${new URL(r.url()).pathname}+${performance.now() - t < 120 ? 'soon' : 'late'}`));
  await page.goto(base);
  for (const css of ['background:url(/a)', 'mask-image:url(/b)', 'border-image:url(/c) 1', 'list-style-image:url(/d);display:list-item', 'content:url(/e)', 'background:url(/f);display:none', 'position:absolute;top:9000px;background:url(/g)', 'cursor:url(/h),auto']) {
    told.length = 0; t = performance.now(); await page.evaluate(css => { document.body.insertAdjacentHTML('beforeend', `<div style="height:9px;${css}">x</div>`); }, css);
    await page.waitForTimeout(300); console.log('@@', css, told.join() || 'nothing');
  }
  server.close();
});
