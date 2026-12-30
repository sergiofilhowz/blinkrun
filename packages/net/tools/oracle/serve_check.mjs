import { createRequire } from 'node:module'
const { chromium } = createRequire('/pw/package.json')('playwright-core')
const browser = await chromium.launch()
const page = await browser.newPage()
const failed = []
let count = 0
page.on('requestfinished', () => count++)
page.on('requestfailed', (r) => r.url().startsWith('http://127.') && failed.push(`${r.url()} ${r.failure()?.errorText}`))
page.on('pageerror', (e) => failed.push(String(e).slice(0, 200)))
let bad = 0
const check = (what, good, detail = '') => { console.log(`${good ? 'ok ' : 'BAD'} ${what} ${detail}`); if (!good) bad++ }
const at = process.argv[2] ?? 'http://127.0.0.1:7001'
const res = await page.goto(at + '/any/route?x=1', { waitUntil: 'load' })
await page.waitForTimeout(1500)
check('the app loads at a route of its own', res.status() === 200 && count > 1, `${count} requests, shows ${JSON.stringify((await page.evaluate('document.body.innerText.trim()')).slice(0, 120))}`)
check('no request failed', failed.length === 0, failed.slice(0, 3).join(' | '))
check('a range', await page.evaluate(`fetch('/index.html', { headers: { Range: 'bytes=0-4' } }).then(async (r) => r.status === 206 && (await r.text()).length === 5)`))
check('through the proxy', await page.evaluate(`fetch('/api/echo', { method: 'POST', body: 'é'.repeat(50000) }).then((r) => r.text()).then((t) => t === 'é'.repeat(50000))`))
check('a large body through the proxy', await page.evaluate(`fetch('/api/bytes/50000000').then((r) => r.arrayBuffer()).then((b) => b.byteLength === 50000000)`))
for (const [name, url] of [['straight', 'ws://127.0.0.1:7000/ws'], ['through the proxy', at.replace('http', 'ws') + '/api/ws']]) {
  const out = await page.evaluate(`new Promise((done) => { const w = new WebSocket('${url}'), n = 5000; let i = 0, good = true; w.binaryType = 'arraybuffer'
    const texts = (k) => k % 1000 === 7 ? 'x'.repeat(200000) : 'message ' + k
    const t = performance.now()
    w.onopen = () => { for (let k = 0; k < n; k++) w.send(k % 3 ? texts(k) : new Uint8Array([k & 255, 1, 2])) }
    w.onmessage = (e) => { good &&= i % 3 ? e.data === texts(i) : new Uint8Array(e.data)[0] === (i & 255); if (++i === n) w.close(4001, 'bye') }
    w.onclose = (e) => done({ i, good, code: e.code, reason: e.reason, clean: e.wasClean, extensions: w.extensions, ms: Math.round(performance.now() - t) }) })`)
  check(`a WebSocket ${name}`, out.i === 5000 && out.good && out.code === 4001 && out.clean, JSON.stringify(out))
}
check('a close from the server', await page.evaluate(`new Promise((done) => { const w = new WebSocket('ws://127.0.0.1:7000/ws/close/4002'); w.onclose = (e) => done(e.code === 4002 && e.reason === 'as asked') })`))
await browser.close()
process.exit(bad ? 1 : 0)
