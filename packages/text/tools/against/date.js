// Local times in every zone (Node can change its own; Chromium has the one of the run), and texts that name dates.
const ZONES = Intl.supportedValuesOf('timeZone')
const inNode = typeof process !== 'undefined'
let zone = Intl.DateTimeFormat().resolvedOptions().timeZone
const move = (z) => { if (inNode) { process.env.TZ = zone = z } }
const show = (d) => String(+d)
// ICU's tz database is some releases older than the machine's: years that both know.
const year = () => chance(70) ? 1970 + random(55) : chance(50) ? 1885 + random(140) : pick([1, 99, 0, -5, 1500, 1800, 5000, 9999, 10000, 200000, -100000, 275000])
for (let i = 0; i < 20000 * SHARE; i++) {
  if (i % 40 === 0) move(pick(ZONES))
  const p = [year(), random(12), 1 + random(31), chance(60) ? random(5) : random(24), pick([0, 0, 30, random(60)]), chance(70) ? 0 : random(60)]
  const d = new Date(2000, 0)
  d.setFullYear(...p.slice(0, 3)); d.setHours(...p.slice(3), 0)
  // One step for all parts, as a constructor takes them.
  const one = new Date(...(p[0] >= 0 && p[0] <= 99 ? [p[0] + 400, ...p.slice(1)] : p))
  if (p[0] >= 0 && p[0] <= 99) continue
  emit('date', zone, p.join(' '), show(one), String(one), one.toDateString())
}
for (let i = 0; i < 3000 * SHARE; i++) {
  const t = Math.trunc((random(2 ** 32) / 2 ** 32 - 0.5) * pick([1e13, 1e12, 1.7e16, 1e10]))
  const d = new Date(t)
  if (!isNaN(d)) emit('date_utc', zone, t, d.toISOString(), d.toUTCString())
}
const two = (n) => String(n).padStart(2, '0')
const MONTH = ['Jan', 'feb', 'MAR', 'April', 'May', 'June', 'Jul', 'Aug', 'Sept', 'October', 'Nov', 'December', 'Janx', 'Foo']
const clock = () => pick([
  () => `${two(random(26))}:${two(random(62))}`,
  () => `${two(random(24))}:${two(random(60))}:${two(random(61))}`,
  () => `${two(random(24))}:${two(random(60))}:${two(random(60))}.${random(pick([10, 100, 1000, 1e6]))}`,
  () => `${1 + random(13)}:${two(random(60))} ${pick(['am', 'pm', 'AM', 'PM', 'p.m.'])}`,
  () => `${random(24)}:${random(60)}`, () => `${random(24)}::`, () => `${random(24)}:${random(60)}:${random(60)}:${random(1000)}`, () => '24:00', () => '24:00:00', () => `${random(13)}${pick(['am', ' pm'])}`,
])()
const offset = () => pick(['Z', 'z', 'UTC', 'GMT', ' GMT+0300', ' GMT-3', '+03:00', '-0330', ' EST', ' PDT', ' CST', '+5', ' UT', '+', '-', ' +0100 (CET)', '+12345', ' GMT+03:00', ' BRT', '+24:00', '+23:59', ' (hello) ', '(x', ' UTC-3:30', 'GMT+100'])
const texts = () => {
  const y = pick([random(100), 1900 + random(200), 1900 + random(200), 1900 + random(200), random(10000)]), m = 1 + random(13), d = 1 + random(32)
  const Y = String(y).padStart(4, '0'), M = pick(MONTH)
  let s = pick([
    () => `${Y}-${two(m)}-${two(d)}`, () => `${Y}-${two(m)}`, () => Y, () => `${pick(['+', '-'])}${String(y).padStart(6, '0')}-${two(m)}-${two(d)}`,
    () => `${m}/${d}/${y}`, () => `${m}/${d}`, () => `${M} ${d}, ${y}`, () => `${d} ${M} ${y}`, () => `${M} ${d}`, () => `${pick(['Mon', 'Tuesday', 'xx'])}, ${d} ${M} ${y}`,
    () => `${y}/${m}/${d}`, () => `${d}-${M}-${y}`, () => `${M}-${d}-${y}`, () => `${y} ${M} ${d}`, () => `${m}-${d}-${y}`, () => `${y}-${m}-${d}`, () => `${d}.${m}.${y}`, () => `${M} ${y}`, () => `${M}`, () => `${Y}${two(m)}${two(d)}`,
  ])()
  if (chance(65)) s += pick(['T', ' ', ' ', 'T', ', ', ' at ', 't', '  ']) + clock() + (chance(50) ? offset() : '')
  else if (chance(20)) s = clock() + ' ' + s
  if (chance(8)) { const at = random(s.length + 1); s = s.slice(0, at) + pick([' ', '-', ':', '.', '(', ')', 'x', '1', '+', ',', '\u00a0', 'é', '\u2212', '0']) + s.slice(at + random(2)) }
  if (chance(4)) s = pick([' ', '\t']) + s + pick([' ', '', '\n'])
  return s
}
const TEXTS = ['Dec 25, 1995 10:00 GMT+0300', 'Sat, 01 Jan 2000 08:00:00 GMT', '2020-01-01T00:00:00', '2020-01-01 00:00', 'Thu Jan 01 1970 00:00:00 GMT-0300 (Brasilia Standard Time)', '1/1/70', '', ' ', 'hello', '2020-02-30', '2020-02-30T00:00', '99999999999', '12345', '2020-13-01', '2020-1-1', 'Jan 1 2020 1:2:3.4567', '2024-12-28T10:20:30.123456789Z', '-000000-01-01', '+275760-09-13T00:00:00.000Z', '+275760-09-13T00:00:00.001Z', '1 2 3 4', 'T10:00', '10:00', 'a 1 b', '1 Jan 2000 a']
for (let i = 0; i < 20000 * SHARE; i++) {
  if (i % 200 === 0) move(pick(ZONES))
  const s = i < TEXTS.length && SHARE === 1 ? TEXTS[i] : texts()
  emit('date_parse', zone, s, show(Date.parse(s)))
}
