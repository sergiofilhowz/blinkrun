// Intl.NumberFormat and Intl.PluralRules with random options and values.
const locales = ['en-US', 'en-US', 'en', 'en-GB', 'pt-BR', 'pt-BR', 'pt', 'pt-PT', 'es', 'es', 'de', 'de', 'es-MX', 'es-419', 'es-AR', 'de-AT', 'de-CH', 'en-IN', 'en-CA', 'en-AU', 'es-CR', 'pt-AO', 'en-ZA', 'en-150', 'es-US', 'en-CH']
const currencies = ['USD', 'EUR', 'BRL', 'JPY', 'GBP', 'CHF', 'ARS', 'MXN', 'KWD', 'INR', 'AUD', 'XYZ', 'CAD', 'CLF', 'usd', 'COP', 'PTE', 'CNY']
const simple = 'acre bit byte celsius centimeter day degree fahrenheit fluid-ounce foot gallon gigabit gigabyte gram hectare hour inch kilobit kilobyte kilogram kilometer liter megabit megabyte meter microsecond mile mile-scandinavian milliliter millimeter millisecond minute month nanosecond ounce petabyte pound second stone terabit terabyte week yard year'.split(' ')
const units = [...simple, 'percent', 'kilometer-per-hour', 'mile-per-hour', 'meter-per-second', 'mile-per-gallon', 'liter-per-kilometer']
const anyLocale = () => chance(75) ? pick(locales) : pick(allLocales)
const set = (o, percent, key, values) => { if (chance(percent)) o[key] = pick(values) }
const digits = (o) => {
  if (chance(8)) o.minimumIntegerDigits = 1 + random(6)
  if (chance(18)) o.minimumFractionDigits = random(5)
  if (chance(18)) o.maximumFractionDigits = random(7)
  if (chance(8)) o.minimumSignificantDigits = 1 + random(5)
  if (chance(12)) o.maximumSignificantDigits = 1 + random(7)
  set(o, 8, 'roundingPriority', ['auto', 'morePrecision', 'lessPrecision'])
  set(o, 15, 'roundingMode', ['ceil', 'floor', 'expand', 'trunc', 'halfCeil', 'halfFloor', 'halfExpand', 'halfTrunc', 'halfEven'])
  set(o, 6, 'trailingZeroDisplay', ['auto', 'stripIfInteger'])
  if (chance(4)) { o.roundingIncrement = pick([1, 2, 5, 10, 20, 25, 50, 100, 250, 500, 1000, 5000, 3]); if (chance(85)) o.minimumFractionDigits = o.maximumFractionDigits = random(5) }
}
const bag = () => {
  const o = {}
  set(o, 75, 'style', ['decimal', 'percent', 'currency', 'currency', 'unit'])
  if (o.style === 'currency') { o.currency = pick(currencies); set(o, 40, 'currencyDisplay', ['code', 'symbol', 'narrowSymbol', 'name']); set(o, 20, 'currencySign', ['standard', 'accounting']) }
  if (o.style === 'unit') { o.unit = chance(15) ? pick(simple) + '-per-' + pick(simple) : pick(units); set(o, 60, 'unitDisplay', ['short', 'narrow', 'long']) }
  set(o, 35, 'notation', ['standard', 'scientific', 'engineering', 'compact', 'compact', 'compact']); set(o, 15, 'compactDisplay', ['short', 'long'])
  if (o.notation === 'compact') set(o, 50, 'compactDisplay', ['short', 'long'])
  set(o, 12, 'useGrouping', [true, false, 'always', 'auto', 'min2', 'true']); set(o, 20, 'signDisplay', ['auto', 'never', 'always', 'exceptZero', 'negative'])
  digits(o)
  if (o.unit?.includes('week')) delete o.trailingZeroDisplay // V8 takes the w of the unit for something else
  return o
}
const value = () => {
  switch (random(9)) {
    case 0: return random(20) - 5
    case 1: return pick([0, -0, 1, 2, -1, NaN, Infinity, -Infinity, 1e21, 5e-324, 1.5, 0.5, 2.5, 0.05, 999.5, 999999, 1000, 1e6, 1e9, 1e12, 1e15, 1e16, 9.995, 0.1 + 0.2, 1234.5])
    case 2: return (random(2000000) - 1000000) / 100
    case 3: return (random(1000000) - 200000) / 10 ** random(9)
    case 4: return (random(9999) + 1) * 10 ** (random(18) - 4)
    case 5: return random(1000000000)
    case 6: return Number((random(100000) / 1000 - 20).toFixed(random(4)))
    case 7: return -random(1000000)
    default: return random(100000)
  }
}
const known = (l, o) => { const s = JSON.stringify(o); return s === '{}' ? '' : Object.entries(o).filter(([k, v]) => k !== 'useGrouping' || typeof v !== 'string' || v !== 'true').map(([k, v]) => k + '=' + (v === true ? 'always' : v)).join(';') }
const nu = (l) => chance(3) ? l + '-u-nu-' + pick(['arab', 'deva', 'latn', 'foo', 'arabext', 'thai']) : l
const parts = (list) => list.map((p) => p.type + ':' + p.value + (p.source ? ':' + p.source : '')).join('|')
for (let i = 0; i < 20000 * SHARE; i++) {
  const l = nu(anyLocale()), o = bag(), v = value()
  let f
  try { f = new Intl.NumberFormat(l, o) } catch (e) { emit('number_format', l, known(l, o), Object.is(v, -0) ? '-0' : v, `${e.name}: ${e.message}`, '', ''); continue }
  const shown = JSON.stringify(Object.values(f.resolvedOptions()))
  // ICU puts the name one place too early when a space joined the code and the number.
  if (o.currencyDisplay === 'name' && /\d$/.test(f.format(v))) continue
  if (chance(80)) emit('number_format', l, known(l, o), Object.is(v, -0) ? '-0' : v, f.format(v), parts(f.formatToParts(v)), shown)
  else { const w = chance(20) ? v : value(); emit('number_range', l, known(l, o), Object.is(v, -0) ? '-0' : v, Object.is(w, -0) ? '-0' : w, attempt(() => f.formatRange(v, w)), attempt(() => { const s = parts(f.formatRangeToParts(v, w)); return /currency:[^|]*[A-Z]:shared\|literal:\u00a0:startRange/.test(s) ? '*' : s })) }
}
for (let i = 0; i < 1000; i++) {
  const v = pick(['', '-', '+', ' ']) + String(random(1000000000)) + String(random(1000000000)) + pick(['', '', '.', '.5', '.123456789012345678', 'e5', 'e-20', 'e400', 'x']) 
  emit('number_text', 'en', 'maximumFractionDigits=20', v, new Intl.NumberFormat('en', { maximumFractionDigits: 20 }).format(v))
}
for (let i = 0; i < 6000 * SHARE; i++) {
  const l = anyLocale(), o = {}, v = value()
  set(o, 40, 'type', ['cardinal', 'ordinal']); set(o, 20, 'notation', ['standard', 'scientific', 'engineering', 'compact']); digits(o)
  let f
  try { f = new Intl.PluralRules(l, o) } catch (e) { emit('plural', l, known(l, o), v, `${e.name}: ${e.message}`, ''); continue }
  emit('plural', l, known(l, o), v, f.select(v), JSON.stringify(Object.values(f.resolvedOptions())))
  if (i % 4 === 0) { const a = random(3), b = chance(50) ? random(3) : 1e6; emit('plural_range', l, known(l, o), a, b, f.selectRange(a, b)) }
}
