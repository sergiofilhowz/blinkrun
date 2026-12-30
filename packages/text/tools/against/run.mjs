// Makes the cases of a generator with a JavaScript engine as the judge.
// Usage: node tools/against/run.mjs <chromium|node> <generator> [seed] [timezone] > cases.tsv
// With `all` for the timezone Chromium runs a generator once in each, for a share of the cases.
import { readFileSync } from 'node:fs'
import { spawnSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'
const [engine, generator, seed = '1', timezone = 'UTC'] = process.argv.slice(2)
const here = (name) => fileURLToPath(new URL(name, import.meta.url))
const shared = generator.startsWith('date_') ? readFileSync(here('date_common.js'), 'utf8') : ''
const code = (seed, share) => `(() => { 'use strict'; const SEED = ${Number(seed)}, SHARE = ${share}; ${readFileSync(here('common.js'), 'utf8')}
${shared}
${readFileSync(here(generator + '.js'), 'utf8')}
return lines.join('\\n') + '\\n' })()`
if (engine === 'node') {
  process.env.TZ = timezone
  process.stdout.write((0, eval)(code(seed, 1)))
} else {
  const zones = timezone === 'all' ? Intl.supportedValuesOf('timeZone') : [timezone]
  const jobs = zones.map((zone, i) => JSON.stringify({ html: '', eval: code(Number(seed) * 1000 + i, 1 / zones.length), timezone: zone }) + '\n')
  const run = spawnSync(here('../../../../tools/oracle/oracle.sh'), { input: jobs.join(''), maxBuffer: 1 << 30, encoding: 'utf8' })
  if (run.status !== 0) { process.stderr.write(run.stderr); process.exit(1) }
  for (const line of run.stdout.trim().split('\n')) {
    const answer = JSON.parse(line)
    if (answer.errors.length) { process.stderr.write(answer.errors.join('\n') + '\n'); process.exit(1) }
    process.stdout.write(answer.eval)
  }
}
