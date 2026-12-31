// Makes the frames of the film: node render.mjs <folder of the frames> <folder of the irises> [--film web|android] [--from 0] [--to the end] [--browsers 4] [--samples 1] [--at 1.5,7,24]
// Several browsers share the work, 30 frames at a time. --at makes only the frames of those seconds.
import { createReadStream } from 'node:fs'
import { mkdir, readFile, stat, writeFile } from 'node:fs/promises'
import { createServer } from 'node:http'
import { extname, join, normalize, resolve } from 'node:path'
import { parseArgs } from 'node:util'
import { pathToFileURL } from 'node:url'

const { values: o, positionals: [out, irises] } = parseArgs({ allowPositionals: true, options: { film: { type: 'string', default: 'web' }, from: { type: 'string', default: '0' }, to: { type: 'string' }, browsers: { type: 'string', default: '4' }, samples: { type: 'string', default: '1' }, at: { type: 'string' } } })
const root = resolve(import.meta.dirname, '..'), core = process.env.PLAYWRIGHT_CORE ?? join(root, '.suites/playwright-core'), { chromium } = (await import(pathToFileURL(join(core, 'index.js')))).default
const FPS = 60, name = f => join(out, `${String(f).padStart(5, '0')}.jpg`), TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.webp': 'image/webp' }
await mkdir(out, { recursive: true })

const server = createServer(async (ask, say) => {
  try {
    const path = normalize(decodeURIComponent(new URL(ask.url, 'http://x').pathname)), frame = path.match(/^\/frame\/(\d+)$/)
    if (ask.method === 'PUT' && frame) { const parts = []; for await (const p of ask) parts.push(p); await writeFile(name(+frame[1]), Buffer.concat(parts)); return say.end() }
    const file = path.startsWith('/irises/') ? join(resolve(irises), path.slice(8)) : join(root, path); await stat(file)
    say.setHeader('content-type', TYPES[extname(file)] ?? 'application/octet-stream'); createReadStream(file).pipe(say)
  } catch { say.statusCode = 404; say.end() }
})
await new Promise(r => server.listen(0, '127.0.0.1', r))

// The fonts come from the network once, for all the browsers and all the frames.
const sheet = (await readFile(join(import.meta.dirname, 'index.html'), 'utf8')).match(/https:\/\/fonts\.googleapis\.com\/[^"]+/)[0]
const get = async (url, tries = 4) => { try { const said = await fetch(url, { headers: { 'user-agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/145.0.0.0 Safari/537.36' } }); if (!said.ok) throw new Error(`${url}: ${said.status}`); return Buffer.from(await said.arrayBuffer()) } catch (e) { if (tries < 2) throw e; await new Promise(r => setTimeout(r, 1000)); return get(url, tries - 1) } }
const latin = (await get(sheet)).toString().match(/@font-face \{[^}]*\}/g).filter(f => f.includes('U+0000-00FF')), files = new Map()
for (const f of latin) { const url = f.match(/url\(([^)]+)\)/)[1]; if (!files.has(url)) files.set(url, `data:font/woff2;base64,${(await get(url)).toString('base64')}`) }
const fonts = latin.map(f => f.replace(/url\(([^)]+)\)/, (_, url) => `url(${files.get(url)})`)).join('\n')

const open = async () => {
  const browser = await chromium.launch(), page = await browser.newPage()
  await page.route('https://fonts.googleapis.com/**', r => r.fulfill({ contentType: 'text/css', body: fonts })); await page.goto(`http://127.0.0.1:${server.address().port}/launch-video/index.html?film=${o.film}&irises=/irises`); await page.waitForFunction(() => window.film); await page.evaluate(() => window.film.ready); return page
}
const began = Date.now(), first = await open(), end = Math.round((o.to ?? await first.evaluate(() => window.film.length)) * FPS), from = Math.round(o.from * FPS)
const frames = o.at ? o.at.split(',').map(s => Math.round(s * FPS)) : Array.from({ length: end - from }, (_, i) => from + i), total = frames.length
const work = []; while (frames.length) work.push(frames.splice(0, 30))
let done = 0
await Promise.all(Array.from({ length: Math.max(1, Math.min(+o.browsers, work.length)) }, async (_, i) => {
  const page = i ? await open() : first
  try {
    for (let part; part = work.shift();) { await page.evaluate(async ([part, samples]) => { for (const f of part) await window.film.send(f, samples, `/frame/${f}`) }, [part, +o.samples]); done += part.length }
  } finally { await page.context().browser().close() }
}))
server.close(); console.log(`${done} of ${total} frames in ${((Date.now() - began) / 1000).toFixed(1)} s`)
