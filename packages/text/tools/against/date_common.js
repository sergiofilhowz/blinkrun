// Random options, zones and times for Intl.DateTimeFormat. No calendar but the Gregorian.
const locales = ['en-US', 'en-US', 'en', 'en-GB', 'pt-BR', 'pt-BR', 'pt', 'pt-PT', 'es', 'es', 'de', 'de', 'es-MX', 'es-419', 'es-AR', 'de-AT', 'de-CH', 'en-IN', 'en-CA', 'en-AU', 'es-CR', 'pt-AO', 'en-ZA', 'en-150', 'es-US']
const anyLocale = () => {
  const keywords = (chance(3) ? '-nu-' + pick(['arab', 'thai', 'latn']) : '') + (chance(5) ? '-hc-' + pick(['h11', 'h12', 'h23', 'h24']) : '')
  return (chance(75) ? pick(locales) : pick(allLocales)) + (keywords ? '-u' + keywords : '')
}
const zones = ['UTC', 'UTC', 'America/New_York', 'America/Los_Angeles', 'America/Sao_Paulo', 'Europe/London', 'Europe/Berlin', 'Europe/Lisbon', 'Asia/Tokyo', 'Asia/Kolkata', 'Europe/Dublin', 'America/Phoenix', 'Australia/Sydney', 'Africa/Lagos', '+03:00', '-0330', 'America/Bahia', 'Asia/Shanghai', 'America/Mexico_City', 'Pacific/Auckland']
// The tz database here is newer than Chromium's: these have changed since.
const changed = ['America/Vancouver', 'America/Edmonton', 'America/Inuvik', 'America/Winnipeg', 'America/Yellowknife', 'America/Cambridge_Bay', 'America/Rankin_Inlet', 'America/Resolute', 'Africa/Casablanca', 'Africa/El_Aaiun']
const everyZone = Intl.supportedValuesOf('timeZone').filter((zone) => !changed.includes(zone))
const set = (o, percent, key, values) => { if (chance(percent)) o[key] = pick(values) }
const known = (o) => Object.entries(o).map(([k, v]) => k + '=' + v).join(';')
const parts = (list) => list.map((p) => p.type + ':' + p.value + (p.source ? ':' + p.source : '')).join('|')
const shown = (f) => JSON.stringify(Object.values(f.resolvedOptions()))
const bag = () => {
  const o = {}
  if (chance(25)) { set(o, 80, 'dateStyle', ['full', 'long', 'medium', 'short']); set(o, 80, 'timeStyle', ['full', 'long', 'medium', 'short']) }
  if (chance(o.dateStyle || o.timeStyle ? 1 : 97)) {
    const p = pick([10, 30, 60])
    set(o, p / 2, 'weekday', ['narrow', 'short', 'long']); set(o, p / 5, 'era', ['narrow', 'short', 'long']); set(o, p, 'year', ['2-digit', 'numeric', 'numeric'])
    set(o, p, 'month', ['2-digit', 'numeric', 'narrow', 'short', 'long']); set(o, p, 'day', ['2-digit', 'numeric']); set(o, p / 6, 'dayPeriod', ['narrow', 'short', 'long'])
    set(o, p, 'hour', ['2-digit', 'numeric']); set(o, p, 'minute', ['2-digit', 'numeric']); set(o, p / 2, 'second', ['2-digit', 'numeric']); set(o, p / 6, 'fractionalSecondDigits', [1, 2, 3])
    set(o, p / 3, 'timeZoneName', ['short', 'long', 'shortOffset', 'longOffset', 'shortGeneric', 'longGeneric'])
  }
  set(o, 10, 'hour12', [true, false]); set(o, 8, 'hourCycle', ['h11', 'h12', 'h23', 'h24'])
  set(o, 2, 'numberingSystem', ['arab', 'latn', 'thai'])
  o.timeZone = chance(75) ? pick(zones) : pick(everyZone)
  return o
}
const time = () => pick([() => 0, () => 1.7e12 + random(1e9) * 1000, () => random(2 ** 31) * 1000 + random(1000), () => random(2 ** 31) * 1000 + random(1000), () => -random(2 ** 31) * 1000, () => (random(1e6) - 719528) * 86400000 + random(24) * 3600000, () => Math.floor(1.7e9 / 3600 + random(9000)) * 3600000])()
const methods = { all: 'toLocaleString', date: 'toLocaleDateString', time: 'toLocaleTimeString' }
