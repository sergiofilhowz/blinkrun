// Makes the frames of the film: node render.mjs <folder of the frames> [--from 0] [--to the end] [--browsers 2] [--shots 64] [--at 1.5,7,24] [--every 1]
//   A frame that is already in the folder is not made again, unless --at asks for it.
//   THREE and OPENTYPE name the folders of the npm packages three and opentype.js; CHROME a program to start in place of Playwright's Chromium.
import { createReadStream } from 'node:fs'
import { mkdir, readdir, rename, stat, writeFile } from 'node:fs/promises'
import { createServer } from 'node:http'
import { extname, join, normalize, resolve } from 'node:path'
import { parseArgs } from 'node:util'
import { pathToFileURL } from 'node:url'

const { values: o, positionals: [out] } = parseArgs({ allowPositionals: true, options: { from: { type: 'string', default: '0' }, to: { type: 'string' }, browsers: { type: 'string', default: '2' }, shots: { type: 'string', default: '64' }, at: { type: 'string' }, every: { type: 'string', default: '1' } } })
const here = import.meta.dirname, core = process.env.PLAYWRIGHT_CORE ?? resolve(here, '../../.suites/playwright-core'), { chromium } = (await import(pathToFileURL(join(core, 'index.js')))).default
const FPS = 60, name = f => join(out, `${String(f).padStart(5, '0')}.jpg`), TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.ttf': 'font/ttf' }, ROOTS = { three: process.env.THREE, opentype: process.env.OPENTYPE }
await mkdir(out, { recursive: true })

// The fonts come from the network once, as TrueType, which is what an old browser gets.
const fonts = new Map(), css = await (await fetch('https://fonts.googleapis.com/css?family=Funnel+Display:700,800|Funnel+Sans:400,600|Geist+Mono:400,600', { headers: { 'user-agent': 'Mozilla/4.0' } })).text()
for (const [, family, weight, url] of css.matchAll(/font-family: '([^']+)';[^}]*?font-weight: (\d+);[^}]*?url\(([^)]+)\)/g)) fonts.set(`/fonts/${family.split(' ')[1].toLowerCase()}${weight}.ttf`, Buffer.from(await (await fetch(url)).arrayBuffer()))

const server = createServer(async (ask, say) => {
  try {
    const path = normalize(decodeURIComponent(new URL(ask.url, 'http://x').pathname)), frame = path.match(/^\/frame\/(\d+)$/), top = path.split('/')[1]
    if (ask.method === 'PUT' && frame) { const parts = []; for await (const p of ask) parts.push(p); await writeFile(name(+frame[1]) + '.part', Buffer.concat(parts)); await rename(name(+frame[1]) + '.part', name(+frame[1])); return say.end() }
    say.setHeader('content-type', TYPES[extname(path)] ?? 'application/octet-stream'); if (fonts.has(path)) return say.end(fonts.get(path))
    const file = ROOTS[top] ? join(ROOTS[top], path.slice(top.length + 1)) : join(here, path); await stat(file); createReadStream(file).pipe(say)
  } catch { say.statusCode = 404; say.end() }
})
await new Promise(r => server.listen(0, '127.0.0.1', r))

const open = async () => {
  const browser = await chromium.launch({ executablePath: process.env.CHROME || undefined, args: ['--use-gl=angle', '--use-angle=gl-egl', '--ignore-gpu-blocklist', '--enable-gpu'] }), page = await browser.newPage()
  page.on('console', m => { if (m.type() === 'error' && !m.text().includes('favicon')) console.error(m.text().slice(0, 1500)) }); page.on('pageerror', e => console.error(String(e.stack).slice(0, 1500)))
  await page.goto(`http://127.0.0.1:${server.address().port}/index.html`); await page.waitForFunction(() => window.film); return [page, await page.evaluate(() => window.film.ready)]
}
const [first, length] = await open(), from = Math.round(o.from * FPS), end = Math.round((o.to ?? length) * FPS), began = Date.now()
const made = new Set(await readdir(out)), frames = o.at ? o.at.split(',').map(s => Math.round(s * FPS)) : Array.from({ length: end - from }, (_, i) => from + i).filter(f => f % o.every === 0 && !made.has(`${String(f).padStart(5, '0')}.jpg`)), total = frames.length, work = []; while (frames.length) work.push(frames.splice(0, 20))
let done = 0
await Promise.all(Array.from({ length: Math.max(1, Math.min(+o.browsers, work.length)) }, async (_, i) => {
  const page = i ? (await open())[0] : first
  try { for (let part; part = work.shift();) { await page.evaluate(async ([part, shots]) => { for (const f of part) await window.film.send(f, shots, `/frame/${f}`) }, [part, +o.shots]); done += part.length } } finally { await page.context().browser().close() }
}))
server.close(); console.log(`${done} of ${total} frames in ${((Date.now() - began) / 1000).toFixed(1)} s`)
