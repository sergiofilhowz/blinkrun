// The files of WPT's CSS folders that show their layout without script: `list.mjs <folder> ...` prints paths under
// `.suites/wpt`. References and support files are left out.
import { readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
const wpt = new URL('../../../../.suites/wpt/', import.meta.url).pathname
const visit = (folder) => {
  for (const entry of readdirSync(join(wpt, folder), { withFileTypes: true })) {
    const path = folder + '/' + entry.name
    if (entry.isDirectory()) {
      if (!/^(support|resources?|references?|tools|reftest|crashtests)$/.test(entry.name)) visit(path)
      continue
    }
    if (!/\.(html?|xht|xhtml)$/.test(entry.name) || /[-_.](not)?ref[-.0-9]|-manual\.|\.sub\.|\.tentative\./.test(entry.name)) continue
    const scripts = readFileSync(join(wpt, path), 'latin1').match(/<script[^>]*>/g) ?? []
    const known = scripts.every((s) => /testharness|check-layout/.test(s))
    if (known) console.log(path)
  }
}
for (const folder of process.argv.slice(2)) visit('css/' + folder)
