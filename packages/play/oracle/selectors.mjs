// Makes the cases of `cmd/selectors`: pages, selectors, and what Playwright 1.58's own engine in Chromium says.
//
//     node packages/play/oracle/selectors.mjs > packages/play/src/fake/testdata/selectors.jsonl
//
// It writes jobs for tools/oracle/oracle.sh and joins the answers to them.
import { spawnSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'
import { pages, everywhere } from './selector_pages.mjs'

const oracle = fileURLToPath(new URL('../../../tools/oracle/oracle.sh', import.meta.url))
const jobs = pages.map(({ html, selectors = [], templates = [], skip = [] }) => ({ html, templates, selectors: [...new Set([...everywhere, ...selectors])].filter((s) => !skip.includes(s)), aria: true }))
const run = spawnSync(oracle, { input: jobs.map((job) => JSON.stringify(job)).join('\n'), encoding: 'utf8', maxBuffer: 1 << 30, stdio: ['pipe', 'pipe', 'inherit'] })
const answers = run.stdout.trim().split('\n').map((line) => JSON.parse(line))
answers.forEach((answer, i) => {
  if (!answer.aria) return console.error(`page ${i}: ${answer.errors}`)
  // `aria.html` is the page as it stands: scripts have run, so that shadow trees come as declarative ones.
  console.log(JSON.stringify({ html: answer.aria.html, selectors: jobs[i].selectors, answers: answer.selectors, templates: jobs[i].templates, fits: answer.templates, ...answer.aria }))
})
