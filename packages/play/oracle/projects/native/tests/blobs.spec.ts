import { test } from '@playwright/test'
import http from 'node:http'
const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64')
// Requests for `blob:`. Left out, as here they are otherwise: images of styles are asked for once somebody wants the styles, Playwright's
// `body()` of a broken image fails, and a worker's own requests have no `Referer`.
for (const routed of ['plain', 'routed']) test(`blobs ${routed}`, async ({ page }) => {
  let told: string[] = []
  const server = http.createServer((q, r) => { r.setHeader('content-type', 'text/html'); r.end('<!doctype html><body><p></p>') })
  await new Promise<void>(k => server.listen(0, '127.0.0.1', k)); const base = `http://127.0.0.1:${(server.address() as any).port}`
  if (routed === 'routed') await page.route('**/nothing', r => r.abort())
  if (routed === 'all') await page.route('**/*', r => r.continue())
  const short = (u: string) => u.startsWith('blob:') ? 'blob' : u.startsWith('data:') ? u.slice(0, 16) : u.replace(/^http:\/\/[^/]*/, '')
  page.on('request', r => told.push(`ask ${short(r.url())} ${r.method()} ${r.resourceType()} nav=${r.isNavigationRequest()} frame=${(() => { try { return r.frame() === page.mainFrame() } catch { return 'none' } })()} [${Object.keys(r.headers()).sort().join()}]`))
  page.on('response', async r => { const h = JSON.stringify(Object.entries(r.headers()).sort()); const what = `answer ${short(r.url())} ${r.status()} ${r.statusText()} ${h} worker=${r.fromServiceWorker()}`; told.push(what); if (r.url().startsWith('blob:') || r.url().startsWith('data:')) told.push('body ' + await r.body().then(b => b.length, e => String(e).split('\n')[0].slice(0, 90))) })
  page.on('requestfinished', r => told.push('done ' + short(r.url()))); page.on('requestfailed', r => told.push(`failed ${short(r.url())} ${r.failure()?.errorText}`))
  await page.goto(base); await page.waitForTimeout(200)
  await page.evaluate(`window.png = Uint8Array.from(atob('${png.toString('base64')}'), c => c.charCodeAt(0)); window.url = (parts, type) => URL.createObjectURL(new Blob(parts, { type })); window.put = html => document.querySelector('p').insertAdjacentHTML('beforeend', html)`)
  const step = async (name: string, how: string) => { told = []; const said = await page.evaluate(`(async () => { ${how} })()`).catch(e => String(e).split('\n')[0]); await page.waitForTimeout(80); console.log(`@@ ${routed} | ${name}: ${said ?? ''} {${told.join('; ')}}`) }
  await step('img', `put('<img src="' + url([png], 'image/png') + '">')`)
  await step('img twice', `const u = url([png], 'image/png'); put('<img src="' + u + '"><img src="' + u + '">')`)
  await step('img of the page only', `const i = new Image(); i.src = url([png], 'image/png'); await i.decode()`)
  await step('img with a fragment', `put('<img src="' + url([png], 'image/png') + '#x">')`)
  await step('svg image', `put('<svg><image width=9 height=9 href="' + url([png], 'image/png') + '" /></svg>')`)
  await step('fetch', `return (await (await fetch(url(['hello'], 'text/plain'))).text())`)
  await step('fetch without a type', `return (await (await fetch(url(['hello']))).text())`)
  await step('fetch a part', `const r = await fetch(url(['hello'], 'text/plain'), { headers: { range: 'bytes=1-2' } }); return r.status + await r.text()`)
  await step('fetch HEAD', `await fetch(url(['hello'], 'text/plain'), { method: 'HEAD' })`)
  await step('fetch, nobody reads it', `await fetch(url(['hello'], 'text/plain'))`)
  await step('fetch revoked', `const u = url(['hello']); URL.revokeObjectURL(u); await fetch(u)`)
  await step('XHR', `const x = new XMLHttpRequest(); x.open('GET', url(['hello'], 'text/plain')); await new Promise(k => { x.onload = k; x.send() }); return x.responseText`)
  await step('script', `const s = document.createElement('script'); s.src = url(['window.ran = 1'], 'text/javascript'); await new Promise(k => { s.onload = k; document.body.append(s) })`)
  await step('module', `await import(url(['export default 1'], 'text/javascript'))`)
  await step('sheet', `const l = document.createElement('link'); l.rel = 'stylesheet'; l.href = url(['p{color:red}'], 'text/css'); await new Promise(k => { l.onload = k; document.head.append(l) })`)
  await step('font', `const f = new FontFace('x', 'url(' + url(['no'], 'font/woff2') + ')'); await f.load().catch(() => 0)`)
  await step('worker', `const w = new Worker(url(['postMessage(1)'], 'text/javascript')); await new Promise(k => w.onmessage = k)`)
  await step('frame', `const f = document.createElement('iframe'); f.src = url(['<p>in'], 'text/html'); await new Promise(k => { f.onload = k; document.body.append(f) })`)
  await step('video', `const v = document.createElement('video'); v.src = url([png], 'video/mp4'); await new Promise(k => { v.onerror = k; document.body.append(v) })`)
  await step('img revoked', `const u = url([png], 'image/png'); URL.revokeObjectURL(u); put('<img src="' + u + '">')`)
  await step('data img', `put('<img src="data:image/png;base64,${png.toString('base64')}">')`)
  await step('data fetch', `return (await (await fetch('data:text/plain,hello')).text())`)
  await step('data XHR', `const x = new XMLHttpRequest(); x.open('GET', 'data:text/plain,hello'); await new Promise(k => { x.onload = k; x.send() }); return x.responseText`)
  await step('data script', `const s = document.createElement('script'); s.src = 'data:text/javascript,1'; await new Promise(k => { s.onload = k; document.body.append(s) })`)
  server.close()
})
