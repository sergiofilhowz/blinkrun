// The same tests in real Chromium, with the same driver: `chromium.sh PLACES…` gives a line for each subtest,
// `status \t file \t name as JSON \t message`, and `never \t file` for files that don't end.
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs'
import { join, dirname } from 'node:path'
import { fileURLToPath } from 'node:url'
import { createRequire } from 'node:module'
const { chromium } = createRequire('/pw/')('playwright-core')

const [root, ...places] = process.argv.slice(2)
const ORIGIN = 'http://localhost:8000'
const driver = readFileSync(join(dirname(fileURLToPath(import.meta.url)), 'driver.js'), 'utf8')
const report = `setup({ output: false });
add_completion_callback((tests, status) => __told(JSON.stringify([tests.map((t) => [t.status, t.name, t.message]), status.status, status.message])))`
const types = { html: 'text/html', htm: 'text/html', js: 'text/javascript', mjs: 'text/javascript', css: 'text/css', svg: 'image/svg+xml',
  png: 'image/png', jpg: 'image/jpeg', gif: 'image/gif', json: 'application/json', xhtml: 'application/xhtml+xml', ttf: 'font/ttf', woff2: 'font/woff2' }

const files = []
const look = (place) => {
  const path = join(root, place)
  if (!existsSync(path)) return
  if (statSync(path).isDirectory()) {
    for (const name of readdirSync(path).sort()) if (!/^(resources|support|tools|\..*)$/.test(name) && !name.includes('-manual.')) look(join(place, name))
  } else if (/\.(any|window)\.js$/.test(place) || (/\.html?$/.test(place) && readFileSync(path, 'utf8').includes('testharness.js'))) files.push(place)
}
places.forEach((place) => look(place.replace(/\/$/, '')))
const runs = files.flatMap((file) => {
  const text = readFileSync(join(root, file), 'utf8')
  const variants = [...text.matchAll(/^\/\/ META: variant=(.*)$|<meta name="variant" content="([^"]*)"/gm)].map((m) => (m[1] ?? m[2]).trim())
  return (variants.length ? variants : ['']).map((variant) => [file, variant])
})

const pageOf = (name) => {
  const script = readFileSync(join(root, `${name}.js`), 'utf8')
  const more = [...script.matchAll(/^\/\/ META: script=(.*)$/gm)].map((m) => `<script src="${m[1].trim()}"></script>`).join('\n')
  // Tests without a name take that of the document.
  const title = script.match(/^\/\/ META: title=(.*)$/m)
  return `<!doctype html><meta charset=utf-8>${title ? `<title>${title[1]}</title>` : ''}<script>self.GLOBAL = { isWindow: () => true, isWorker: () => false, isShadowRealm: () => false }</script>
<script src="/resources/testharness.js"></script><script src="/resources/testharnessreport.js"></script>${more}<div id=log></div><script src="${name}.js"></script>`
}
const serve = (route) => {
  const url = new URL(route.request().url())
  if (url.origin !== ORIGIN) return route.abort()
  const path = decodeURIComponent(url.pathname)
  if (path === '/resources/testharnessreport.js') return route.fulfill({ contentType: 'text/javascript', body: report })
  if (path === '/resources/testdriver-vendor.js') return route.fulfill({ contentType: 'text/javascript', body: driver })
  const made = path.match(/^(.*\.(any|window))\.html$/)
  if (made && existsSync(join(root, `${made[1]}.js`))) return route.fulfill({ contentType: 'text/html', body: pageOf(made[1]) })
  const file = join(root, path)
  if (path.includes('..') || !existsSync(file) || statSync(file).isDirectory()) return route.fulfill({ status: 404, body: '' })
  let body = readFileSync(file)
  if (path.includes('.sub.')) body = body.toString().replaceAll('{{host}}', 'localhost').replaceAll('{{ports[http][0]}}', '8000')
  return route.fulfill({ contentType: types[path.split('.').pop()] ?? 'text/plain', body })
}

const BUTTONS = ['left', 'middle', 'right', 'back', 'forward']
const perform = async (page, cdp, step) => {
  switch (step.do) {
    case 'move': return page.mouse.move(step.x, step.y)
    case 'down': return page.mouse.down({ button: BUTTONS[step.button], clickCount: step.count })
    case 'up': return page.mouse.up({ button: BUTTONS[step.button], clickCount: step.count ?? 1 })
    case 'wheel': await page.mouse.move(step.x, step.y); return page.mouse.wheel(step.dx, step.dy)
    case 'key': {
      if (step.way === 'up') return page.keyboard.up(step.key).catch(() => {})
      return page.keyboard.down(step.key).catch(() => page.keyboard.insertText(step.key))
    }
    case 'touch': return cdp.send('Input.dispatchTouchEvent', {
      type: { start: 'touchStart', move: 'touchMove', end: 'touchEnd' }[step.kind], touchPoints: step.points.map(([x, y], id) => ({ x, y, id })) })
    case 'permit':
      if (step.state === 'granted') return page.context().grantPermissions([step.name]).catch(() => {})
      return page.context().clearPermissions()
  }
}

const browser = await chromium.launch()
let next = 0
const lines = new Map()
const work = async () => {
  while (next < runs.length) {
    const at = next++
    const [file, variant] = runs[at]
    const context = await browser.newContext({ viewport: { width: 800, height: 600 } })
    const page = await context.newPage()
    const cdp = await context.newCDPSession(page)
    let told
    const over = new Promise((done) => { told = done })
    await context.exposeBinding('__told', ({ frame }, text) => { if (frame === page.mainFrame()) told(text) })
    await context.exposeBinding('__perform', (_, step) => perform(page, cdp, step))
    await context.route('**/*', serve)
    page.goto(`${ORIGIN}/${file.replace(/\.js$/, '.html')}${variant}`).catch(() => {})
    const text = await Promise.race([over, new Promise((done) => setTimeout(done, 13000))])
    if (!text) lines.set(at, [`never\t${file}${variant}`])
    else lines.set(at, JSON.parse(text)[0].map(([status, name, message]) => `${status}\t${file}${variant}\t${JSON.stringify(name)}\t${(message ?? '').replace(/\s+/g, ' ')}`))
    await context.close()
  }
}
await Promise.all(Array.from({ length: Number(process.env.PAGES ?? 6) }, work))
for (let i = 0; i < runs.length; i++) for (const line of lines.get(i) ?? []) console.log(line)
await browser.close()
