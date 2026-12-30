// The names of every zone in several languages.
for (const zone of Intl.supportedValuesOf('timeZone')) for (const locale of ['en-US', 'en-GB', 'de', 'es', 'pt', 'en-CA', 'es-MX', 'pt-PT', 'en-AU', 'de-CH']) {
  for (const timeZoneName of ['short', 'long', 'shortOffset', 'longOffset', 'shortGeneric', 'longGeneric']) {
    const f = new Intl.DateTimeFormat(locale, { timeZone: zone, timeZoneName })
    const t = 1.6e12 + random(1.2e8) * 1000
    emit('date_format', locale, `timeZoneName=${timeZoneName};timeZone=${zone}`, '', t, f.formatToParts(t).map((p) => p.type + ':' + p.value).join('|'), JSON.stringify(Object.values(f.resolvedOptions())))
  }
}
