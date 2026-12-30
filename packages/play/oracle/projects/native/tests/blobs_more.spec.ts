import { test } from '@playwright/test'
import http from 'node:http'
for (const routed of ['plain', 'routed']) test(`blobs2 ${routed}`, async ({ page, context }) => {
  let told: string[] = []
  const server = http.createServer((q, r) => { r.setHeader('content-type', 'text/html'); r.end('<!doctype html><body><p></p>') })
  await new Promise<void>(k => server.listen(0, '127.0.0.1', k)); const base = `http://127.0.0.1:${(server.address() as any).port}`
  if (routed === 'routed') await context.route('**/nothing', r => r.abort())
  const short = (u: string) => u.startsWith('blob:') ? 'blob' : u.replace(/^http:\/\/[^/]*/, '')
  const hear = (of: any, who: string) => {
    of.on('request', (r: any) => told.push(`${who}ask ${short(r.url())} ${r.method()} ${r.resourceType()} nav=${r.isNavigationRequest()} [${Object.keys(r.headers()).sort().join()}]`))
    of.on('response', (r: any) => told.push(`${who}answer ${short(r.url())} ${r.status()} ${JSON.stringify(Object.entries(r.headers()).sort())}`))
    of.on('requestfinished', (r: any) => told.push(who + 'done ' + short(r.url()))); of.on('requestfailed', (r: any) => told.push(`${who}failed ${short(r.url())} ${r.failure()?.errorText}`))
  }
  hear(context, ''); page.on('download', d => told.push('download ' + d.suggestedFilename().replace(/^[0-9a-f-]{36}/, 'uuid'))); page.on('framenavigated', f => told.push('navigated ' + short(f.url())))
  const start = async () => { await page.goto(base); await page.evaluate(`window.url = (parts, type) => URL.createObjectURL(new Blob(parts, { type })); window.put = html => document.querySelector('p').insertAdjacentHTML('beforeend', html)`); await page.waitForTimeout(40) }
  const step = async (name: string, how: string) => { await start(); told = []; const said = await page.evaluate(`(async () => { ${how} })()`).catch(e => String(e).split('\n')[0].replace(/blob:\S+/g, 'blob')); await page.waitForTimeout(90); console.log(`@@ ${routed} | ${name}: ${said ?? ''} {${told.join('; ')}}`) }
  await step('XHR at once', `const x = new XMLHttpRequest(); x.open('GET', url(['hello'], 'text/plain'), false); x.send(); return x.responseText`)
  await step('XHR at once, revoked', `const u = url(['hello']); const x = new XMLHttpRequest(); x.open('GET', u, false); URL.revokeObjectURL(u); x.send(); return x.responseText`)
  await step('XHR HEAD', `const x = new XMLHttpRequest(); x.open('HEAD', url(['hello'], 'text/plain')); await new Promise(k => { x.onloadend = k; x.send() }); return x.status`)
  await step('shared worker', `const w = new SharedWorker(url(['onconnect = e => e.ports[0].postMessage(1)'], 'text/javascript')); return await new Promise(k => w.port.onmessage = e => k(e.data))`)
  await step('worker revoked', `const u = url(['1']); URL.revokeObjectURL(u); const w = new Worker(u); return await new Promise(k => w.onerror = e => k('error'))`)
  await step('download', `const a = document.createElement('a'); a.href = url(['hello'], 'text/plain'); a.download = 'x.txt'; a.click()`)
  await step('download without a name', `const a = document.createElement('a'); a.href = url(['hello'], 'application/zip'); document.body.append(a); a.click()`)
  await step('location', `location = url(['<p>in'], 'text/html')`)
  await step('location revoked', `const u = url(['<p>in'], 'text/html'); URL.revokeObjectURL(u); location = u`)
  await step('open', `window.open(url(['<p>in'], 'text/html'))`)
  await step('frame revoked', `const f = document.createElement('iframe'); const u = url(['<p>in'], 'text/html'); URL.revokeObjectURL(u); f.src = u; document.body.append(f)`)
  await step('object', `put('<object data="' + url(['<p>in'], 'text/html') + '"></object>')`)
  await step('embed', `put('<embed src="' + url(['<svg xmlns="http://www.w3.org/2000/svg"/>'], 'image/svg+xml') + '">')`)
  await step('range that is none', `await fetch(url(['a']), { headers: { range: 'bytes=5-9' } })`)
  await step('about', `return (await (await fetch('about:blank', { mode: 'no-cors' })).text()).length`)
  await step('sendBeacon and EventSource', `const e = new EventSource(url(['data: 1\\n\\n'], 'text/event-stream')); await new Promise(k => { e.onerror = k })`)
  await step('manifest and preload', `document.head.insertAdjacentHTML('beforeend', '<link rel=preload as=image href="' + url(['x'], 'image/png') + '">')`)
  await step('track', `put('<video><track default src="' + url(['WEBVTT'], 'text/vtt') + '"></video>')`)
  server.close()
})
