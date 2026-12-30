// formatRange and formatRangeToParts, for times that differ in any field.
const step = () => pick([() => 0, () => random(1000), () => random(60) * 1000, () => random(60) * 60000, () => random(24) * 3600000, () => random(40) * 86400000, () => random(24) * 2678400000, () => random(40) * 31536000000, () => -random(100) * 3600000, () => -random(3000) * 31536000000])()
for (let i = 0; i < 20000 * SHARE; i++) {
  const l = anyLocale(), o = bag()
  // Zones that the tz database has merged differ before 1970.
  const known70 = (t) => zones.includes(o.timeZone) ? t : Math.abs(t)
  const from = known70(time()), until = known70(from + step())
  let f
  try { f = new Intl.DateTimeFormat(l, o) } catch { continue }
  emit('date_range', l, known(o), '', from, until, attempt(() => parts(f.formatRangeToParts(from, until))))
}
