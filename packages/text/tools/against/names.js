// Intl.ListFormat, Intl.RelativeTimeFormat and Intl.DisplayNames.
const locales = ['en-US', 'en', 'en-GB', 'pt-BR', 'pt', 'pt-PT', 'es', 'de', 'es-MX', 'es-419', 'es-AR', 'de-AT', 'de-CH', 'en-IN', 'en-CA', 'en-AU', 'es-CR', 'pt-AO', 'en-150', 'es-US', 'xx']
const anyLocale = () => chance(75) ? pick(locales) : pick(allLocales)
const set = (o, percent, key, values) => { if (chance(percent)) o[key] = pick(values) }
const known = (o) => Object.entries(o).map(([k, v]) => k + '=' + v).join(';')
const parts = (list) => list.map((p) => p.type + ':' + p.value).join('|')
const shown = (f) => JSON.stringify(Object.values(f.resolvedOptions()))
const items = ['a', 'b', 'Ibiza', 'hijo', 'hielo', 'Hiato', 'hi', 'h', 'i', 'y', 'oro', 'Ocho', '8', '80', '11', '110', '11 x', '11.000', 'hora', 'HOLA', 'ío', 'ó', 'uno', '', 'two words', '1']
for (let i = 0; i < 4000 * SHARE; i++) {
  const l = anyLocale(), o = {}, list = Array.from({ length: random(6) }, () => pick(items))
  set(o, 70, 'type', ['conjunction', 'disjunction', 'unit']); set(o, 70, 'style', ['long', 'short', 'narrow', 'wide'])
  let f
  try { f = new Intl.ListFormat(l, o) } catch (e) { emit('list', l, known(o), '', `${e.name}: ${e.message}`); continue }
  emit('list', l, known(o), list.map((x) => '-' + x).join('|'), parts(f.formatToParts(list)), shown(f))
}
const fields = ['second', 'minute', 'hour', 'day', 'week', 'month', 'quarter', 'year']
for (let i = 0; i < 12000 * SHARE; i++) {
  const l = anyLocale() + (chance(5) ? '-u-nu-' + pick(['arab', 'latn', 'thai', 'foo']) : ''), o = {}
  set(o, 60, 'style', ['long', 'short', 'narrow']); set(o, 60, 'numeric', ['always', 'auto']); set(o, 3, 'numberingSystem', ['arab', 'latn', 'deva', 'bogus', '!'])
  const v = pick([() => random(7) - 3, () => random(7) - 3, () => pick([0, -0, 1, -1, 1.004, 0.996, 1.006, -0.004, 1.5, 0.0625, 0.1875, 1e6, 12345, 1e21, NaN, Infinity]), () => (random(20000) - 10000) / 100, () => random(40) - 20])()
  const u = chance(2) ? pick(['days', 'x', 'milliseconds', 'daily']) : pick(fields) + pick(['', 's'])
  let f
  try { f = new Intl.RelativeTimeFormat(l, o) } catch (e) { emit('relative', l, known(o), Object.is(v, -0) ? '-0' : v, u, `${e.name}: ${e.message}`); continue }
  let answer
  try { answer = parts(f.formatToParts(v, u)) } catch (e) { emit('relative', l, known(o), Object.is(v, -0) ? '-0' : v, u, `${e.name}: ${e.message}`.replace('formatToParts', 'format')); continue }
  emit('relative', l, known(o), Object.is(v, -0) ? '-0' : v, u, answer, shown(f))
}
const languages = 'af ak am an ar ar-001 as ay az az-Arab be bg bs ca ceb chr ckb cs cy da de de-AT de-CH ee el en en-AU en-CA en-GB en-US eo es es-419 es-ES es-MX et eu fa fa-AF fi fil fr fr-CA fr-CH fy ga gd gl gn haw he hi hi-Latn hr ht hu hy ia id ig is it iw ja jv ka kk km kn ko ku la lb lo lt lv mg mi mk ml mn mo mr ms mt my nb ne nl nl-BE nn no or pa pl ps pt pt-BR pt-PT qu rm ro ro-MD ru rw sa sd sh si sk sl sn so sq sr sr-ME sv sw ta te th tl tlh tr tw uk ur uz vi yo yue zh zh-Hans zh-Hant zh-TW zh-Hant-HK zh-Hans-CN sr-Cyrl-BA sr-Latn aa ab ace ach xx qaa en-Latn-US en-XA ca-valencia de-1996 sl-rozaj-biske en-Shaw ar-Latn-EG gsw nds frr vec wal'.split(' ')
const regions = 'US BR PT GB 419 001 HK MO TW CN PS FK BA CZ TR UN EU EZ XK ZZ XX AQ 150 AC IO MM SZ TL CI CD CG MK IN AR DE AT CH FR ES MX JP KR br AN SU'.split(' ')
const codes = {
  language: () => chance(3) ? pick(['en-u-ca-gregory', 'a', '', 'EN', 'zh-hant', 'x-foo', 'en-', 'root']) : pick(languages),
  region: () => chance(3) ? pick(['USA', '1', 'x']) : pick(regions),
  script: () => pick(['Latn', 'Hans', 'Hant', 'Cyrl', 'Arab', 'Zzzz', 'Zyyy', 'Xxxx', 'Deva', 'Grek', 'Jpan', 'Kore', 'latn', 'Lat']),
  currency: () => pick(['USD', 'BRL', 'EUR', 'usd', 'GBP', 'JPY', 'ARS', 'XYZ', 'xyz', 'PTE', 'INR', 'CHF', 'CLF', 'US']),
  calendar: () => pick(['gregory', 'buddhist', 'islamic', 'islamic-civil', 'islamic-umalqura', 'roc', 'iso8601', 'japanese', 'hebrew', 'persian', 'indian', 'chinese', 'dangi', 'coptic', 'ethiopic', 'ethioaa', 'gregorian', 'foo', 'a']),
  dateTimeField: () => pick(['era', 'year', 'quarter', 'month', 'weekOfYear', 'weekday', 'day', 'dayPeriod', 'hour', 'minute', 'second', 'timeZoneName', 'week']),
}
for (let i = 0; i < 15000 * SHARE; i++) {
  const l = anyLocale(), o = {}
  const type = pick(['language', 'language', 'language', 'region', 'region', ...Object.keys(codes)])
  if (!chance(1)) o.type = type
  set(o, 60, 'style', ['long', 'short', 'narrow']); set(o, 25, 'fallback', ['code', 'none']); set(o, 30, 'languageDisplay', ['dialect', 'standard'])
  const code = codes[type]()
  let f
  try { f = new Intl.DisplayNames(l, o) } catch (e) { emit('names', l, known(o), code, `${e.name}: ${e.message}`); continue }
  let answer
  try { answer = String(f.of(code)) } catch (e) { emit('names', l, known(o), code, `${e.name}: ${e.message}`); continue }
  emit('names', l, known(o), code, answer, shown(f))
}
