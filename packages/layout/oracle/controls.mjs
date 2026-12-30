// Prints the boxes inside the controls of a page as Chromium has them, for `cmd/controls`: a line for each,
// `<number of the control> <name> x y w h`. Run by `controls.sh`.
import { chromium } from 'playwright-core'
import { readFileSync } from 'node:fs'
const browser = await chromium.launch()
const page = await (await browser.newContext({ viewport: { width: 800, height: 600 } })).newPage()
const cdp = await page.context().newCDPSession(page)
await page.setContent(readFileSync(process.argv[2], 'utf8'))
const { root } = await cdp.send('DOM.getDocument', { depth: -1, pierce: true })
const names = {
  '-webkit-input-placeholder': 'placeholder', '-webkit-inner-spin-button': 'spin', '-webkit-search-cancel-button': 'clear',
  '-webkit-calendar-picker-indicator': 'picker', '-webkit-slider-runnable-track': 'track', '-internal-select-inner-element': 'label',
  '-webkit-file-upload-button': 'button', '-webkit-datetime-edit': 'editor',
}
let count = 0
const line = async (control, name, n) => {
  try {
    const { quads: [q] } = await cdp.send('DOM.getContentQuads', { backendNodeId: n.backendNodeId })
    console.log([control, name, q[0], q[1], q[4] - q[0], q[5] - q[1]].map((v) => typeof v === 'number' ? +v.toFixed(4) : v).join(' '))
  } catch {}
}
const inside = async (control, n, parent) => {
  const at = {}
  for (let i = 0; i < (n.attributes ?? []).length; i += 2) at[n.attributes[i]] = n.attributes[i + 1]
  if (n.nodeName === '#text') { if (n.nodeValue.trim()) await line(control, 'text', n) }
  else if (at.pseudo in names) await line(control, names[at.pseudo], n)
  else if (at.id === 'thumb') await line(control, 'thumb', n)
  else if (n.nodeName === 'DIV' && !at.pseudo && !at.id && (parent === 'root' || parent === 'editing-view-port')) await line(control, 'editor', n)
  if (at.pseudo === 'picker(select)') return
  for (const c of [...(n.children ?? []), ...(at.pseudo === '-webkit-file-upload-button' ? n.shadowRoots ?? [] : [])]) await inside(control, c, n.nodeName === '#document-fragment' ? 'root' : at.id)
}
const visit = async (n) => {
  if (/^(INPUT|TEXTAREA|SELECT)$/.test(n.nodeName)) {
    const control = ++count
    await line(control, 'control', n)
    // A range has a box around its track that shows nothing.
    for (const s of n.shadowRoots ?? []) await inside(control, s.children?.[0]?.children?.[0]?.children?.[0]?.attributes?.includes('thumb') ? s.children[0].children[0] : s, '')
    return
  }
  for (const c of n.children ?? []) await visit(c)
}
await visit(root)
await browser.close()
