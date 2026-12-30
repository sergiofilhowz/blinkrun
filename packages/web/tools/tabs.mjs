// Writes down what Chromium answers to the steps of `pages/tabs/NAME.txt`, in the file itself: `tools/tabs.sh NAME …`.
// A line is `p CODE` for the page, `q CODE` for the first window it opened, or `wait`; `= ANSWER` follows each with a code.
import { createRequire } from 'node:module'
import { readFileSync, writeFileSync } from 'node:fs'

const { chromium } = createRequire('/pw/package.json')('playwright-core')
const texts = {
  '/page': '<!doctype html><title>page</title><script>var log = []</script>',
  '/other': '<!doctype html><title>other</title>',
  '/away': '<!doctype html><title>away</title><script>var log = []</script>',
}
const run = (code) => {
  try {
    return JSON.stringify(String((0, eval)(code)))
  } catch (e) {
    return JSON.stringify(`${e.name}: ${e.message}`)
  }
}
const browser = await chromium.launch()
for (const name of process.argv.slice(2)) {
  const context = await browser.newContext()
  await context.route('**/*', (route) => {
    route.fulfill({ contentType: 'text/html', body: texts[new URL(route.request().url()).pathname] ?? '' })
  })
  const p = await context.newPage()
  await p.goto('https://a.test/page')
  let q = null
  p.once('popup', (page) => (q = page))
  const out = []
  for (const line of readFileSync(`/tabs/${name}.txt`, 'utf8').split('\n')) {
    if (line === '' || line.startsWith('= ')) continue
    out.push(line)
    if (line === 'wait') {
      await p.waitForTimeout(150)
    } else {
      while (line[0] === 'q' && !q) await p.waitForTimeout(10)
      out.push('= ' + (await (line[0] === 'p' ? p : q).evaluate(run, line.slice(2))))
    }
  }
  writeFileSync(`/tabs/${name}.txt`, out.join('\n') + '\n')
  await context.close()
}
await browser.close()
