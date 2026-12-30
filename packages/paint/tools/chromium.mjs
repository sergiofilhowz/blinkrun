// Runs in the container: Chromium's pictures of pages, as Playwright takes them.
//
// Usage: chromium.mjs < jobs, one JSON object a line: { file, png, width, height, scale, dark, fullPage, transparent, eval }
// Carets are shown: only cases that ask for one have one. The pages are served from the root of the file system and from WPT's, so that addresses like /fonts/ahem.css work.
import { createInterface } from 'node:readline'
import { createRequire } from 'node:module'
import { createServer } from 'node:http'
import { existsSync, mkdirSync, readFileSync, statSync } from 'node:fs'
import { dirname, join, normalize } from 'node:path'
const { chromium } = createRequire('/pw/package.json')('playwright-core')

const TYPES = {
  html: 'text/html', htm: 'text/html', xht: 'application/xhtml+xml', xhtml: 'application/xhtml+xml', svg: 'image/svg+xml', css: 'text/css', js: 'text/javascript',
  png: 'image/png', jpg: 'image/jpeg', gif: 'image/gif', webp: 'image/webp', ttf: 'font/ttf', otf: 'font/otf', woff: 'font/woff', woff2: 'font/woff2', xml: 'text/xml',
}
const server = createServer((request, response) => {
  const path = normalize(decodeURIComponent(new URL(request.url, 'http://x').pathname))
  for (const base of ['', process.env.WPT]) {
    const file = join(base, path)
    if (existsSync(file) && statSync(file).isFile()) {
      response.writeHead(200, { 'content-type': TYPES[file.split('.').pop().toLowerCase()] ?? 'application/octet-stream' })
      return response.end(readFileSync(file))
    }
  }
  response.writeHead(404).end()
})
await new Promise((ready) => server.listen(8000, ready))

// What a case says about its selection with attributes, since cases have no scripts: `data-from` and `data-to` count characters of
// an element's first text, or of a field's value, which then has the focus; `data-from` alone puts a caret there. `data-focus` gives the focus.
const select = () => {
  const from = document.querySelector('[data-from]')
  document.querySelector('[data-focus]')?.focus()
  if (!from) return
  const to = document.querySelector('[data-to]') ?? from
  const start = +from.dataset.from, end = +(to.dataset.to ?? start)
  if ('value' in from) {
    from.focus()
    return from.setSelectionRange(start, end)
  }
  from.focus()
  const text = (e) => { for (const n of e.childNodes) if (n.nodeType === 3) return n }
  getSelection().setBaseAndExtent(text(from), start, text(to), end)
}

// A page that never comes to rest doesn't hold up the others.
const limited = (work, ms) => {
  let timer
  const late = new Promise((_, no) => { timer = setTimeout(() => no(new Error('took too long')), ms) })
  return Promise.race([work, late]).finally(() => clearTimeout(timer))
}

const browser = await chromium.launch()
const list = createInterface({ input: process.stdin })[Symbol.asyncIterator]()
const work = async () => {
  for (;;) {
    const { value: line, done: end } = await list.next()
    if (end) break
    if (!line.trim()) continue
    const job = JSON.parse(line)
    mkdirSync(dirname(job.png), { recursive: true })
    const context = await browser.newContext({
      viewport: { width: job.width ?? 800, height: job.height ?? 600 }, deviceScaleFactor: job.scale ?? 1, colorScheme: job.dark ? 'dark' : 'light', locale: 'en-US', timezoneId: 'UTC',
    })
    const take = async () => {
      const page = await context.newPage()
      await page.goto('http://localhost:8000/' + job.file.split('/').filter(Boolean).map(encodeURIComponent).join('/'), { waitUntil: 'load', timeout: 15000 })
      await page.evaluate(() => document.fonts.ready.then(() => 0))
      await page.evaluate(select)
      if (job.eval) console.log(JSON.stringify({ file: job.file, eval: await page.evaluate(job.eval) }))
      await page.screenshot({ path: job.png, fullPage: !!job.fullPage, animations: 'disabled', caret: 'initial', omitBackground: !!job.transparent })
    }
    try {
      await limited(take(), 45000)
    } catch (e) { console.error(job.file, String(e).split('\n')[0]) }
    await limited(context.close(), 5000).catch(() => {})
  }
}
await Promise.all(Array.from({ length: 4 }, work))
await limited(browser.close(), 5000).catch(() => {})
process.exit(0)
