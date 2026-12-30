// Chromium as the judge. Reads one JSON job per line on stdin and answers one JSON line for each:
//   {"html": "...", "width": 800, "height": 600, "scale": 1, "dark": false, "png": "/out/a.png", "eval": "js expression", "rects": true, "styles": ["display"], "selector": "body *"}
// `origin` ("http://localhost:5200") gives the html a real address: storage and secure-context APIs need one.
// With `files`, a directory, the driver serves its files at that origin too.
// `url` or `file` may stand in for `html`. The answer: {"rects": [...], "eval": ..., "errors": [...]}
// `selectors`: ["text=Save", …] gives for each the elements that a locator finds, or its error; `aria`: true gives for every element
// what Playwright's injected script says of it; `templates` are held against the body. Elements are numbered in tree order, a shadow tree after the children of its host.
// `actions`: a list of steps of a user, done with Playwright's mouse, keyboard and touch before `eval`: ["move", x, y, steps?],
// ["down", options?], ["up", options?], ["click", x, y, options?], ["wheel", dx, dy], ["keydown", key], ["keyup", key], ["press", keys],
// ["type", text], ["insert", text], ["compose", text, start?, end?] as an input method that hasn't settled, ["tap", x, y], ["touch", "Start" | "Move" | "End" | "Cancel", [[x, y], ...]] with all fingers that are down, ["on", selector, method, ...arguments] for a locator, ["eval", expression], ["wait", ms],
// ["frame"] until two frames were drawn. With `log` ({types, prevent, selection}, see log.js) the events are written down from before
// the first step, and `answer.log` has them; `answer.steps` has the values of the "eval" steps. `touch` and `mobile` are the context's.
import { existsSync, readFileSync } from 'node:fs'
import { createInterface } from 'node:readline'
import { createRequire } from 'node:module'
const { chromium } = createRequire('/pw/package.json')('playwright-core')
const { source: injectedSource } = createRequire('/pw/package.json')('/pw/node_modules/playwright-core/lib/generated/injectedScriptSource.js')
const numberElements = () => {
  const numbers = globalThis.__numbers = new Map()
  const visit = (node) => {
    if (node.nodeType === 1) numbers.set(node, numbers.size)
    for (const child of node.children) visit(child)
    if (node.shadowRoot) visit(node.shadowRoot)
  }
  visit(document)
}
const describeElements = (source) => {
  const module = {}
  eval(source)
  const injected = new (module.exports.InjectedScript())(globalThis, {
    isUnderTest: false, sdkLanguage: 'javascript', testIdAttributeName: 'data-testid', stableRafCount: 1, browserName: 'chromium', customEngines: [],
  })
  const u = injected.utils
  const inQuotes = (content) => content.startsWith('"') ? JSON.parse(content.split('" / "').at(-1).replace(/^"?/, '"')) : ''
  const pseudo = (e, which) => {
    const style = getComputedStyle(e, which)
    if (style.content === 'none' || style.content === 'normal') return undefined
    return { text: inQuotes(style.content), display: style.display !== 'none', visible: style.visibility === 'visible', inline: style.display === 'inline' }
  }
  const look = (e) => {
    const style = getComputedStyle(e), box = e.getBoundingClientRect()
    return {
      box: e.checkVisibility(), texts: [...e.childNodes].filter((n) => n.nodeType === 3).map((n) => {
        const range = document.createRange(); range.selectNode(n); const r = range.getBoundingClientRect(); return [r.x, r.y, r.width, r.height]
      }),
      display: style.display, visibility: style.visibility, pointer: style.pointerEvents !== 'none', points: style.cursor === 'pointer', rect: [box.x, box.y, box.width, box.height], value: 'value' in e && typeof e.value === 'string' ? e.value : '',
      checked: !!e.checked, indeterminate: !!e.indeterminate, selected: !!e.selected, valid: !e.validity || e.validity.valid, editable: !!e.isContentEditable,
      before: pseudo(e, '::before'), after: pseudo(e, '::after'),
    }
  }
  const elements = [...globalThis.__numbers.keys()].map((e) => ({
    tag: e.localName, look: look(e), role: u.getAriaRole(e), name: u.getElementAccessibleName(e, false), hiddenName: u.getElementAccessibleName(e, true),
    description: u.getElementAccessibleDescription(e, false), visible: u.isElementVisible(e), preview: injected.previewNode(e),
    selector: injected.generateSelectorSimple(e),
  }))
  const html = document.documentElement.getHTML({ serializableShadowRoots: true, shadowRoots: [...globalThis.__numbers.keys()].flatMap((e) => e.shadowRoot ? [e.shadowRoot] : []) })
  return { html: `<!doctype html><html>${html}</html>`, elements, snapshot: injected.ariaSnapshot(document.body, { mode: 'expect' }), aiSnapshot: injected.ariaSnapshot(document.body, { mode: 'ai' }), codegenSnapshot: injected.ariaSnapshot(document.body, { mode: 'codegen' }) }
}
const logSource = readFileSync(new URL('./log.js', import.meta.url), 'utf8')
const sessions = new WeakMap()
const session = async (page) => {
  if (!sessions.has(page)) sessions.set(page, await page.context().newCDPSession(page))
  return sessions.get(page)
}
const compose = async (page, text, start = text.length, end = start) =>
  (await session(page)).send('Input.imeSetComposition', { text, selectionStart: start, selectionEnd: end })
const touch = async (page, kind, points = []) =>
  (await session(page)).send('Input.dispatchTouchEvent', { type: `touch${kind}`, touchPoints: points.map(([x, y], id) => ({ x, y, id })) })
const act = async (page, [verb, ...rest]) => {
  switch (verb) {
    case 'move': return page.mouse.move(rest[0], rest[1], { steps: rest[2] ?? 1 })
    case 'down': return page.mouse.down(rest[0])
    case 'up': return page.mouse.up(rest[0])
    case 'click': return page.mouse.click(rest[0], rest[1], rest[2])
    case 'wheel': return page.mouse.wheel(rest[0], rest[1])
    case 'keydown': return page.keyboard.down(rest[0])
    case 'keyup': return page.keyboard.up(rest[0])
    case 'press': return page.keyboard.press(rest[0])
    case 'type': return page.keyboard.type(rest[0])
    case 'insert': return page.keyboard.insertText(rest[0])
    case 'compose': return compose(page, ...rest)
    case 'touch': return touch(page, ...rest)
    case 'tap': return page.touchscreen.tap(rest[0], rest[1])
    case 'on': return page.locator(rest[0])[rest[1]](...rest.slice(2))
    case 'eval': return page.evaluate(rest[0])
    case 'wait': return page.waitForTimeout(rest[0])
    case 'frame': return page.evaluate(() => new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(() => done()))))
  }
  throw new Error(`no action ${verb}`)
}
const browser = await chromium.launch({ args: ['--allow-file-access-from-files'] })
for await (const line of createInterface({ input: process.stdin })) {
  if (!line.trim()) continue
  const job = JSON.parse(line)
  const errors = []
  const context = await browser.newContext({
    viewport: { width: job.width ?? 800, height: job.height ?? 600 }, deviceScaleFactor: job.scale ?? 1,
    colorScheme: job.dark ? 'dark' : 'light', locale: job.locale ?? 'en-US', timezoneId: job.timezone ?? 'UTC',
    hasTouch: !!job.touch, isMobile: !!job.mobile, permissions: job.permissions ?? [],
  })
  const answer = {}
  try {
    const page = await context.newPage()
    page.on('pageerror', (e) => errors.push(String(e)))
    page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()) })
    if (job.html !== undefined && job.origin) { // a real origin (a secure context on localhost), served by the driver
      await context.route('**/*', (r) => { // of the context: a service worker asks too, also for pages
        if (r.request().isNavigationRequest() || r.request().url() === job.origin + '/') return r.fulfill({ contentType: 'text/html; charset=utf-8', body: job.html })
        const path = job.files && job.files + new URL(r.request().url()).pathname
        if (path && r.request().url().startsWith(job.origin) && !path.includes('..') && existsSync(path)) {
          if (!r.request().headers().range) return r.fulfill({ path })
          const body = readFileSync(path) // parts of files, for media: always all of it
          return r.fulfill({ status: 206, path, headers: { 'accept-ranges': 'bytes', 'content-range': `bytes 0-${body.length - 1}/${body.length}` } })
        }
        return r.abort()
      })
      await page.goto(job.origin, { waitUntil: 'load' })
    } else if (job.html !== undefined) await page.setContent(job.html, { waitUntil: 'load' })
    else await page.goto(job.url ?? 'file://' + job.file, { waitUntil: 'load' })
    if (job.wait) await page.waitForTimeout(job.wait)
    if (job.rects) answer.rects = await page.evaluate(({ selector, styles }) => [...document.querySelectorAll(selector)].map((el) => {
      const r = el.getBoundingClientRect(); const cs = getComputedStyle(el); const s = {}
      for (const p of styles) s[p] = cs.getPropertyValue(p)
      return { tag: el.localName, id: el.id || undefined, x: r.x, y: r.y, w: r.width, h: r.height, ...(styles.length ? { style: s } : {}) }
    }), { selector: job.selector ?? 'body, body *', styles: job.styles ?? [] })
    if (job.selectors || job.aria) await page.evaluate(numberElements)
    if (job.selectors) {
      answer.selectors = []
      for (const selector of job.selectors)
        answer.selectors.push(await page.locator(selector).evaluateAll((list) => list.map((e) => globalThis.__numbers.get(e))).catch((e) => e.message))
    }
    if (job.templates) {
      answer.templates = []
      for (const template of job.templates)
        answer.templates.push(await page.locator('body')._expect('to.match.aria', { expectedValue: template, isNot: false, timeout: 1 }).then((r) => r.matches, (e) => e.message))
    }
    if (job.aria) answer.aria = await page.evaluate(describeElements, injectedSource)
    if (job.log) await page.evaluate(`globalThis.__log = ${logSource.slice(logSource.indexOf('(('))}(${JSON.stringify(job.log === true ? {} : job.log)})`)
    if (job.actions) {
      answer.steps = []
      for (const step of job.actions) {
        const value = await act(page, step).catch((e) => { errors.push(`${JSON.stringify(step)}: ${e}`) })
        if (step[0] === 'eval') answer.steps.push(value)
      }
      await act(page, ['frame'])
    }
    if (job.log) answer.log = await page.evaluate('__log')
    if (job.eval) answer.eval = await page.evaluate(job.eval)
    if (job.png) await page.screenshot({ path: job.png, fullPage: !!job.fullPage, animations: 'disabled', ...job.shot })
  } catch (e) { errors.push(String(e)) }
  answer.errors = errors
  await context.close()
  process.stdout.write(JSON.stringify(answer) + '\n')
}
await browser.close()
