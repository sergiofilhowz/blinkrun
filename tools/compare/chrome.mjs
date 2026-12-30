import { createRequire } from 'node:module'; import fs from 'node:fs'; import path from 'node:path'
const { chromium } = createRequire('/pw/')('playwright-core')
const cpu = () => Number(/usage_usec (\d+)/.exec(fs.readFileSync('/sys/fs/cgroup/cpu.stat', 'utf8'))[1]) / 1000
const types = { js: 'text/javascript', css: 'text/css', html: 'text/html', svg: 'image/svg+xml', json: 'application/json', woff2: 'font/woff2', png: 'image/png', webmanifest: 'application/manifest+json' }
const out = {}; const c0 = cpu(), t0 = performance.now()
const b = await chromium.launch(); const t1 = performance.now(), c1 = cpu()
const server = (await import('node:http')).createServer((q, s) => { const p = new URL(q.url, 'http://x').pathname; let f = path.join('/dist', p); if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) f = '/dist/index.html'; s.setHeader('content-type', types[path.extname(f).slice(1)] ?? 'application/octet-stream'); s.end(fs.readFileSync(f)) }).listen(5200)
for (const round of [1, 2, 3]) {
  const t = performance.now(), c = cpu(); const x = await b.newContext({ viewport: { width: 1280, height: 720 } }); const p = await x.newPage(); const errs = []; p.on('pageerror', e => errs.push(String(e)))
  await p.goto('http://localhost:5200/', { waitUntil: 'load' }); await p.getByText(process.env.WAIT_FOR).first().waitFor()
  out['page' + round] = { ms: performance.now() - t, cpu: cpu() - c }
  if (round === 3) { await p.waitForTimeout(500); out.errors = errs; out.url = p.url(); out.text = await p.evaluate(() => document.body.innerText)
    fs.writeFileSync('/out/chrome.txt', await p.evaluate(() => [...document.querySelectorAll('*')].map(e => { const r = e.getBoundingClientRect(); return `${e.localName} ${r.x.toFixed(1)} ${r.y.toFixed(1)} ${r.width.toFixed(1)} ${r.height.toFixed(1)}` }).join('\n')))
    await p.screenshot({ path: '/out/chrome.png' }) }
  await x.close()
}
await b.close(); out.launch = { ms: t1 - t0, cpu: c1 - c0 }; out.all = { ms: performance.now() - t0, cpu: cpu() - c0 }; out.peak = fs.readFileSync('/sys/fs/cgroup/memory.peak', 'utf8').trim() / 1048576; console.log(JSON.stringify(out, null, 1)); process.exit(0)
