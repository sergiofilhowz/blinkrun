// Runs in the container: asks Chromium for the tree, the computed styles and the geometry of pages, in the form that
// `main.kova` reads. Usage: dump.mjs <root> <out> < list of paths under the root
//
// Script files are missing for the pages, so what a file shows is what its markup says. One line per fact, cells between tabs:
//   view w h quirks parts (dumps from before parts were written lack the word) | font family weight style stretch path ranges | style property value property value ...
//   < namespace name style display before after marker placeholder button letter   and the element's own lines:
//     @ name value | r x y w h | o offsetLeft.. clientLeft.. scrollWidth.. | c x y w h (each client rect) | i w h ratio-w ratio-h | b | f | z scrollLeft scrollTop (where not 0)
//     v text (that a field for a date shows)
//     p name x y w h (each shown part of a built-in control, by the name of its pseudo-element)
//   T text | # (a shadow root) | > (the end of the innermost of them)
import { createServer } from 'node:http'
import { createInterface } from 'node:readline'
import { createRequire } from 'node:module'
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs'
import { dirname, join, normalize } from 'node:path'
const { chromium } = createRequire('/pw/package.json')('playwright-core')

const [root, out] = process.argv.slice(2)
const wpt = process.env.WPT
const TYPES = {
  html: 'text/html', htm: 'text/html', xht: 'application/xhtml+xml', xhtml: 'application/xhtml+xml', svg: 'image/svg+xml', css: 'text/css', js: 'text/javascript',
  png: 'image/png', jpg: 'image/jpeg', gif: 'image/gif', webp: 'image/webp', ttf: 'font/ttf', otf: 'font/otf', woff: 'font/woff', woff2: 'font/woff2', xml: 'text/xml',
}
const server = createServer((request, response) => {
  const path = normalize(decodeURIComponent(new URL(request.url, 'http://x').pathname))
  for (const base of path.endsWith('.js') ? [] : [root, wpt]) {
    const file = join(base, path)
    if (existsSync(file) && statSync(file).isFile()) {
      response.writeHead(200, { 'content-type': TYPES[file.split('.').pop().toLowerCase()] ?? 'application/octet-stream' })
      return response.end(readFileSync(file))
    }
  }
  response.writeHead(404).end()
})
await new Promise((ready) => server.listen(8000, ready))

const describe = () => {
  // What `getComputedStyle` answers with the used value.
  const COMPUTED = `width height min-width min-height max-width max-height margin-top margin-right margin-bottom margin-left
    padding-top padding-right padding-bottom padding-left top right bottom left line-height grid-template-columns grid-template-rows
    transform-origin perspective-origin row-gap column-gap flex-basis text-indent`.split(/\s+/)
  const PLAIN = `align-content align-items align-self alignment-baseline aspect-ratio appearance backdrop-filter baseline-shift baseline-source border-bottom-left-radius
    border-bottom-right-radius border-top-left-radius border-top-right-radius
    border-bottom-style border-bottom-width border-left-style border-left-width border-right-style border-right-width border-top-style border-top-width
    border-collapse -webkit-border-horizontal-spacing -webkit-border-vertical-spacing box-sizing box-decoration-break caption-side clear clip clip-path column-count column-fill
    column-rule-style column-rule-width column-span column-width column-wrap column-height contain contain-intrinsic-height contain-intrinsic-width container-name container-type content
    break-after break-before break-inside content-visibility counter-increment counter-reset counter-set cx cy d dominant-baseline empty-cells field-sizing fill filter flex-direction flex-grow flex-shrink flex-wrap
    float font-family font-feature-settings font-kerning font-optical-sizing font-size-adjust font-stretch font-style font-variant-alternates font-variant-caps
    font-variant-east-asian font-variant-ligatures font-variant-numeric font-variant-position font-variation-settings font-weight grid-auto-columns grid-auto-flow
    grid-auto-rows grid-column-end grid-column-start grid-row-end grid-row-start grid-template-areas hyphenate-character hyphens image-orientation initial-letter
    justify-content justify-items justify-self letter-spacing line-break list-style-image list-style-position list-style-type marker-end marker-mid marker-start
    mix-blend-mode object-fit object-position offset-path opacity order orphans overflow-anchor overflow-clip-margin overflow-wrap overflow-x overflow-y perspective
    pointer-events position quotes r resize rotate rx ry scale scrollbar-gutter scrollbar-width shape-margin shape-outside stroke stroke-width tab-size table-layout
    text-align text-align-last text-anchor text-autospace text-box-edge text-box-trim text-combine-upright text-justify text-orientation text-overflow text-rendering
    text-spacing-trim text-transform text-wrap-mode text-wrap-style transform transform-box transform-style translate unicode-bidi vector-effect vertical-align visibility
    white-space-collapse widows will-change word-break word-spacing writing-mode x y z-index zoom -webkit-box-align -webkit-box-direction -webkit-box-flex
    -webkit-box-ordinal-group -webkit-box-orient -webkit-box-pack -webkit-line-clamp -webkit-locale -webkit-text-security -webkit-user-modify`.split(/\s+/)
  const FIRST = ['direction', 'color', 'font-size', 'display']
  const lines = []
  const escaped = (text) => text.replace(/[\\\t\n\r\0]/g, (c) => ({ '\\': '\\\\', '\t': '\\t', '\n': '\\n', '\r': '\\r', '\0': '\\0' })[c])
  const write = (...cells) => lines.push(cells.map((c) => escaped(String(c))).join('\t'))
  const styles = new Map()
  const HTML = 'http://www.w3.org/1999/xhtml'
  const read = (el, pseudo) => {
    const values = {}
    const computed = getComputedStyle(el, pseudo)
    const map = pseudo ? undefined : el.computedStyleMap()
    for (const p of FIRST) values[p] = computed.getPropertyValue(p)
    for (const p of PLAIN) values[p] = computed.getPropertyValue(p)
    for (const p of COMPUTED) values[p] = (map ? map.get(p)?.toString() : undefined) ?? computed.getPropertyValue(p)
    return values
  }
  let initial
  const styleOf = (values) => {
    const cells = []
    for (const p in values) if (FIRST.includes(p) || values[p] !== (initial[p] ?? '-1 -1')) cells.push(p, values[p])
    const key = cells.map(escaped).join('\t')
    let id = styles.get(key)
    if (id === undefined) { id = styles.size + 1; styles.set(key, id); lines.push('style\t' + key) }
    return id
  }
  const root = document.documentElement
  const elements = []
  const collect = (el) => {
    elements.push(el)
    if (el.shadowRoot) for (const c of el.shadowRoot.children) collect(c)
    for (const c of el.children) collect(c)
  }
  collect(root)
  const facts = new Map()
  for (const el of elements) {
    const r = el.getBoundingClientRect()
    const fact = { rect: [r.x, r.y, r.width, r.height], rects: [...el.getClientRects()].map((q) => [q.x, q.y, q.width, q.height]) }
    fact.box = [el.offsetLeft ?? 0, el.offsetTop ?? 0, el.offsetWidth ?? 0, el.offsetHeight ?? 0, el.clientLeft, el.clientTop, el.clientWidth, el.clientHeight, el.scrollWidth, el.scrollHeight]
    if (el.scrollLeft || el.scrollTop) fact.scrolled = [el.scrollLeft, el.scrollTop]
    if (el.localName === 'img' && el.complete) {
      if (el.naturalWidth || el.naturalHeight) fact.natural = /svg/.test(el.currentSrc) ? ['?', el.currentSrc] : [el.naturalWidth, el.naturalHeight]
      else if (el.getAttribute('src')) fact.broken = true
    }
    facts.set(el, fact)
  }
  const stand = document.createElementNS(HTML, 'kova-initial')
  stand.setAttribute('style', 'all: initial; direction: ltr; unicode-bidi: normal')
  root.append(stand)
  initial = read(stand)
  stand.remove()
  for (const el of elements) {
    const fact = facts.get(el)
    fact.values = read(el)
    fact.display = fact.values.display
    if (el.style && el !== root && (/absolute|fixed/.test(fact.values.position) || fact.values.float !== 'none')) {
      const before = el.getAttribute('style')
      el.style.setProperty('position', 'static', 'important')
      el.style.setProperty('float', 'none', 'important')
      fact.display = getComputedStyle(el).display
      if (before === null) el.removeAttribute('style')
      else el.setAttribute('style', before)
    }
  }
  // No computed style tells whether there is a rule for `::first-letter`.
  const letters = []
  let bars = false
  const find = (list) => {
    for (const rule of list) {
      if (rule.styleSheet) find(rule.styleSheet.cssRules)
      if (rule.cssRules) find(rule.cssRules)
      if (rule.selectorText?.includes('::-webkit-scrollbar')) bars = true
      for (const one of (rule.selectorText ?? '').match(/(?:\([^)]*\)|[^,(])+/g) ?? []) {
        const base = /^(.*?)::first-letter\s*$/s.exec(one)?.[1]
        if (base !== undefined) letters.push(/(^|[\s>+~])$/.test(base) ? base + '*' : base)
      }
    }
  }
  for (const sheet of document.styleSheets) try { find(sheet.cssRules) } catch {}
  const styled = root.getAttribute('style')
  root.style.setProperty('display', 'none', 'important')
  const parents = (el) => el.assignedSlot ?? el.parentElement ?? el.getRootNode().host
  const has = (el, which) => { const c = getComputedStyle(el, which); return c.content !== 'none' && c.content !== 'normal' && c.display !== 'none' }
  for (const el of elements) {
    const fact = facts.get(el)
    const up = el === root ? undefined : facts.get(parents(el))
    fact.hidden = fact.values.display === 'none' || up?.hidden
    if (fact.hidden) continue
    if (has(el, '::before')) fact.before = read(el, '::before')
    if (has(el, '::after')) fact.after = read(el, '::after')
    if (fact.values.display.includes('list-item')) fact.marker = read(el, '::marker')
    if (/^(input|textarea)$/.test(el.localName)) fact.placeholder = read(el, '::placeholder')
    if (el.type === 'file' && el.localName === 'input') fact.button = read(el, '::file-selector-button')
    if (bars && fact.values['scrollbar-width'] === 'auto') {
      const bar = getComputedStyle(el, '::-webkit-scrollbar')
      const px = (v) => bar.display === 'none' ? 0 : v.endsWith('px') ? Math.floor(parseFloat(v)) : v === 'auto' ? -1 : 0
      fact.values.bars = px(bar.width) + ' ' + px(bar.height)
    }
    if (letters.length && el.matches(letters.join())) fact.letter = read(el, '::first-letter')
  }
  if (styled === null) root.removeAttribute('style')
  else root.setAttribute('style', styled)
  write('view', innerWidth, innerHeight, document.compatMode === 'BackCompat' ? 1 : 0, 'parts')
  for (const one of globalThis.pictures ?? []) write('picture', ...one)
  const rules = (list) => {
    for (const rule of list) {
      if (rule instanceof CSSFontFaceRule) {
        const at = (p) => rule.style.getPropertyValue(p)
        const address = /url\("?([^")]*)"?\)/.exec(at('src'))?.[1]
        if (address) write('font', at('font-family').replace(/^["']|["']$/g, ''), at('font-weight') || 'normal', at('font-style') || 'normal', at('font-stretch') || 'normal',
          decodeURIComponent(new URL(address, rule.parentStyleSheet.href ?? document.baseURI).pathname), at('unicode-range'))
      } else if (rule.styleSheet) rules(rule.styleSheet.cssRules)
      else if (rule.cssRules && !(rule instanceof CSSStyleRule)) rules(rule.cssRules)
    }
  }
  for (const sheet of document.styleSheets) try { rules(sheet.cssRules) } catch {}
  // An `object` that shows what is in it: only as such an inline it has no width of its own to tell.
  for (const el of elements) {
    if (!/^(object|embed)$/.test(el.localName) || el.namespaceURI !== HTML || facts.get(el).hidden) continue
    const both = [el, el.parentElement].filter(Boolean)
    const before = both.map((one) => one.getAttribute('style'))
    for (const [p, v] of [['display', 'inline'], ['position', 'static'], ['float', 'none'], ['width', 'auto']]) el.style.setProperty(p, v, 'important')
    el.parentElement?.style.setProperty('display', 'block', 'important')
    if (getComputedStyle(el).width === 'auto') facts.get(el).fallback = true
    else if (el.shown) facts.get(el).natural = el.shown
    both.forEach((one, i) => before[i] === null ? one.removeAttribute('style') : one.setAttribute('style', before[i]))
  }
  const visit = (el) => {
    const fact = facts.get(el)
    const ids = [fact.hidden ? 0 : styleOf(fact.values), ...['before', 'after', 'marker', 'placeholder', 'button', 'letter'].map((k) => fact[k] ? styleOf(fact[k]) : 0)]
    const spaces = { [HTML]: 'h', 'http://www.w3.org/2000/svg': 's', 'http://www.w3.org/1998/Math/MathML': 'm' }
    write('<', spaces[el.namespaceURI] ?? 'o', el.localName, ids[0], fact.display, ...ids.slice(1))
    for (const a of el.attributes) write('@', a.name, a.value)
    write('r', ...fact.rect)
    write('o', ...fact.box)
    if (fact.rects.length !== 1) { if (fact.rects.length === 0) write('n'); for (const q of fact.rects) write('c', ...q) }
    if (fact.natural) write('i', ...fact.natural)
    if (fact.broken) write('b')
    if (fact.fallback) write('f')
    if (fact.scrolled) write('z', ...fact.scrolled)
    if (/^(input|progress|meter)$/.test(el.localName) && el.namespaceURI === HTML && !fact.hidden) write('parts', (globalThis.controls ??= []).push(el) - 1)
    const inside = (parent) => { for (const c of parent.childNodes) if (c.nodeType === 1) visit(c); else if (c.nodeType === 3 || c.nodeType === 4) write('T', c.data) }
    if (el.shadowRoot) { write('#'); inside(el.shadowRoot); write('>') }
    inside(el)
    write('>')
  }
  visit(root)
  return lines.join('\n') + '\n'
}

// The trees inside of controls are closed to the page, not to its debugger. By the number of the control in `controls`.
const partsOf = async (page) => {
  const all = new Map()
  if (!await page.evaluate(() => globalThis.controls?.length)) return all
  const cdp = await page.context().newCDPSession(page)
  const { root: top } = await cdp.send('DOM.getDocument', { depth: -1, pierce: true })
  const roots = []
  const walk = (node) => {
    for (const shadow of node.shadowRoots ?? []) if (shadow.shadowRootType === 'user-agent') roots.push(shadow.backendNodeId); else walk(shadow)
    for (const child of node.children ?? []) walk(child)
  }
  walk(top)
  for (const backendNodeId of roots) {
    const { object } = await cdp.send('DOM.resolveNode', { backendNodeId })
    const { result } = await cdp.send('Runtime.callFunctionOn', { objectId: object.objectId, returnByValue: true, functionDeclaration: `function () {
      const lines = []
      for (const el of this.querySelectorAll('*')) {
        const name = el.id === 'thumb' ? '-webkit-slider-thumb' : el.id === 'track' ? '-webkit-slider-runnable-track'
          : el.firstElementChild?.id === 'track' ? '-webkit-slider-container' : el.getAttribute('pseudo')
        if (name === '-webkit-datetime-edit-fields-wrapper') lines.push('v\\t' + el.textContent + '\\n')
        if (!name || /^-(internal|webkit-input-placeholder)/.test(name) || !el.getClientRects().length) continue
        const r = el.getBoundingClientRect()
        lines.push(['p', name, r.x, r.y, r.width, r.height].join('\\t') + '\\n')
      }
      return [globalThis.controls.indexOf(this.host), lines.join('')] }` })
    all.set(result.value[0], result.value[1])
  }
  await cdp.detach()
  return all
}

// The natural size of a drawing: the DOM tells only the size it falls back to. `-` stands for none.
const drawing = (address) => {
  let text = ''
  if (address.startsWith('data:')) {
    const [head, ...rest] = address.slice(5).split(',')
    text = /;base64/.test(head) ? Buffer.from(decodeURIComponent(rest.join(',')), 'base64').toString() : decodeURIComponent(rest.join(',').split('#')[0])
  } else {
    const path = normalize(decodeURIComponent(new URL(address).pathname))
    for (const base of [root, wpt]) if (!text && existsSync(join(base, path))) text = readFileSync(join(base, path), 'utf8')
  }
  const tag = /<svg[^>]*>/s.exec(text)?.[0] ?? ''
  const at = (name) => new RegExp(`\\s${name}\\s*=\\s*["']([^"']*)["']`).exec(tag)?.[1].trim()
  const px = { '': 1, px: 1, in: 96, cm: 96 / 2.54, mm: 96 / 25.4, pt: 96 / 72, pc: 16, em: 16 }
  const length = (value) => { const m = /^([-+\d.eE]+?)(px|in|cm|mm|pt|pc|em)?$/.exec(value ?? ''); return m ? Number(m[1]) * px[m[2] ?? ''] : '-' }
  const w = length(at('width')), h = length(at('height'))
  const box = at('viewBox')?.split(/[\s,]+/).map(Number)
  const ratio = w !== '-' && h !== '-' ? [w, h] : box?.length === 4 && at('preserveAspectRatio') !== 'none' ? [box[2], box[3]] : [0, 0]
  return ['', w, h, ...ratio].join('\t')
}

// The images of objects and of styles, which only a copy of them tells the size of.
const measureImages = async () => {
  for (const el of document.querySelectorAll('object, embed')) {
    const address = el.data ?? el.src
    if (!address) continue
    const image = new Image()
    image.src = address
    try { await image.decode() } catch {
      if (el.localName === 'embed' && /image\//.test(el.type || address)) el.shown = [0, 0]
      continue
    }
    el.shown = /svg/.test(address) ? ['?', address] : [image.naturalWidth, image.naturalHeight]
  }
  const addresses = new Set()
  for (const el of document.querySelectorAll('*')) {
    for (const which of [undefined, '::before', '::after', '::marker']) {
      const style = getComputedStyle(el, which)
      for (const text of [style.content, which ? '' : style.listStyleImage]) {
        for (const [, address] of text.matchAll(/url\("((?:[^"\\]|\\.)*)"\)/g)) addresses.add(address.replace(/\\(.)/g, '$1'))
      }
    }
  }
  globalThis.pictures = []
  for (const address of addresses) {
    const image = new Image()
    image.src = address
    try { await image.decode() } catch { continue }
    pictures.push([address, ...(/svg/.test(address) ? ['?', address] : [image.naturalWidth, image.naturalHeight])])
  }
}

const browser = await chromium.launch()
const list = createInterface({ input: process.stdin })[Symbol.asyncIterator]()
let done = 0
const within = (ms, promise) => Promise.race([promise, new Promise((_, fail) => setTimeout(() => fail(new Error('took too long')), ms).unref())])
const work = async () => {
  const fresh = async () => (await browser.newContext({ viewport: { width: 800, height: 600 } })).newPage()
  let page = await fresh()
  for (;;) {
    const { value: path, done: end } = await list.next()
    if (end) break
    if (!path) continue
    const target = join(out, path + '.dump')
    mkdirSync(dirname(target), { recursive: true })
    try {
      await page.goto('http://localhost:8000/' + path.split('/').map(encodeURIComponent).join('/'), { waitUntil: 'load', timeout: 15000 })
      await within(5000, page.evaluate(() => { document.fonts.load('16px Ahem'); return document.fonts.size }))
      for (let i = 0; i < 40 && await page.evaluate(() => document.fonts.status !== 'loaded'); i++) await page.waitForTimeout(10)
      await within(5000, page.evaluate(measureImages))
      const text = await within(20000, page.evaluate(describe))
      const parts = await within(10000, partsOf(page))
      writeFileSync(target, text.replace(/^parts\t(.*)\n/gm, (_, at) => parts.get(Number(at)) ?? '').replace(/^(i|picture\t[^\t]*)\t\?\t(.*)$/gm, (_, kind, address) => kind + drawing(address)))
    } catch (e) {
      writeFileSync(target, 'failed\t' + String(e).split('\n')[0] + '\n')
      await within(3000, page.context().close()).catch(() => {})
      page = await fresh()
    }
    if (++done % 200 === 0) process.stderr.write(`${done} pages\n`)
  }
}
await Promise.all(Array.from({ length: 4 }, work))
await within(3000, browser.close()).catch(() => {})
process.exit(0)
