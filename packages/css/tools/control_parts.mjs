// Writes tests/control_parts.tsv: how Chromium styles what the built-in controls of tests/control_parts.html are made of. Only what
// differs from the `div` that comes first is written. Scripts of a page can't ask this; the developer tools can.
//
//     docker run --rm --network none -v $PWD:/css:ro -v PLAYWRIGHT_CORE:/pw/node_modules/playwright-core:ro \
//         mcr.microsoft.com/playwright:v1.58.2-noble node /css/tools/control_parts.mjs > tests/control_parts.tsv
import { readFileSync } from 'node:fs'
import { createRequire } from 'node:module'

const { chromium } = createRequire('/pw/')('playwright-core')
const ASKED = `align-self appearance background-color background-image border-bottom-color border-bottom-left-radius
border-bottom-style border-bottom-width border-top-width box-sizing color color-scheme cursor direction display filter flex-basis
flex-grow flex-shrink font-family font-size font-weight grid-row-end grid-row-start line-height list-style-position
list-style-type margin-left margin-right margin-top min-height min-width opacity outline-style overflow-x padding-bottom padding-left padding-top
pointer-events position row-gap text-transform touch-action text-wrap-mode user-select visibility writing-mode -webkit-user-modify
white-space-collapse`.split(/\s+/)

const browser = await chromium.launch()
const page = await browser.newPage()
await page.setContent(readFileSync('/css/tests/control_parts.html', 'utf8'))
const client = await page.context().newCDPSession(page)
await client.send('DOM.enable')
await client.send('CSS.enable')
const { root } = await client.send('DOM.getDocument', { depth: -1, pierce: true })
const attribute = (node, name) => {
    const at = (node.attributes ?? []).findIndex((x, i) => i % 2 == 0 && x == name)
    return at < 0 ? '' : node.attributes[at + 1]
}
let plain
const written = new Set()
const visit = async (node, control, own = '') => {
    if (node.nodeType == 1) {
        const id = attribute(node, 'id')
        // The thumb and the container of a range have their names only for rules.
        const name = control && (attribute(node, 'pseudo') || (id == 'thumb' ? '-webkit-slider-thumb' : own))
        if (id == 'plain' || (name && /^(-webkit-|file-)/.test(name))) {
            const answer = await client.send('CSS.getComputedStyleForNode', { nodeId: node.nodeId })
            const all = Object.fromEntries(answer.computedStyle.map((x) => [x.name, x.value]))
            if (!name) plain = all
            else if (!written.has(control + name)) {
                written.add(control + name)
                const said = ASKED.filter((x) => all[x] != plain[x]).map((x) => `${x}: ${all[x].replace(/url\(.*\)/, 'url()')}`)
                console.log(`${control}\t${name}\t${said.join('\t')}`)
            }
        }
    }
    for (const shadow of node.shadowRoots ?? []) {
        if (shadow.shadowRootType != 'user-agent') continue
        const first = attribute(node, 'type') == 'range' ? '-webkit-slider-container' : ''
        for (const child of shadow.children ?? []) await visit(child, attribute(node, 'id'), first)
    }
    for (const child of node.children ?? []) await visit(child, control)
}
await visit(root, '')
await browser.close()
