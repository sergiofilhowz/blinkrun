// Intl.DateTimeFormat: parts and resolved options, and the methods of Date.
for (let i = 0; i < 20000 * SHARE; i++) {
  const l = anyLocale(), o = bag()
  // Zones that the tz database has merged differ before 1970.
  const t = zones.includes(o.timeZone) ? time() : Math.abs(time())
  if (chance(12)) {
    const mode = pick(Object.keys(methods))
    emit('date_format', l, known(o), mode, t, attempt(() => new Date(t)[methods[mode]](l, o)))
    continue
  }
  let f
  try { f = new Intl.DateTimeFormat(l, o) } catch (e) { emit('date_format', l, known(o), '', t, `${e.name}: ${e.message}`); continue }
  emit('date_format', l, known(o), '', t, parts(f.formatToParts(t)), shown(f))
}
