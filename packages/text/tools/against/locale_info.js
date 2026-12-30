// What the methods of Intl.Locale tell of every region, its constructor's options, and Intl.Segmenter.
const listed = (list) => list === undefined ? 'undefined' : list.join(' ')
const numbered = /^(ar|ckb|fa|ks|ur-IN|mzn|lrc|uz-Arab|uz-AF|ps|sd|pa-Arab|pa-PK|az-Arab|mr|ne|bn|as|my|dz|sat|mni|bgn|sa|bho|cu|ccp|ff-Adlm|hnj|nqo|raj|sdh|mai|bal|ug|sd|ps|shn|syr|nus|new)/
const regions = []
for (let a = 65; a < 91; a++) for (let b = 65; b < 91; b++) regions.push(String.fromCharCode(a, b))
const tags = [...allLocales, 'und', 'fr', 'ja', 'ko', 'zh', 'zh-TW', 'he', 'ar', 'fa', 'hi', 'th', 'ru', 'ur', 'en-u-fw-mon', 'en-u-fw-sun', 'pt-u-fw-true', 'en-US-u-rg-gbzzzz', 'en-GB-u-rg-uszzzz', 'pt-u-hc-h11-nu-arab-ca-buddhist', 'de-u-co-phonebk', 'yi', 'dv', 'syr', 'nqo', 'az-Arab', 'pa-Arab', 'ff-Adlm',
  ...regions.filter((r) => new Intl.Locale('und-' + r).region === r).flatMap((r) => ['en-' + r, 'de-' + r])]
for (const tag of tags) {
  const l = new Intl.Locale(tag), week = l.getWeekInfo()
  // The orders of other languages and their digits are not in this package.
  const known = /^(en|de|es|pt|und|fr)\b/.test(tag)
  emit('locale_info', tag, listed(l.getCalendars()), known ? listed(l.getCollations()) : '*', listed(l.getHourCycles()), known ? listed(l.getNumberingSystems()) : '*', listed(l.getTimeZones()), l.getTextInfo().direction, week.firstDay, week.weekend.join(' '))
}
const words = ['x', 'xy', 'latn', 'gregory', 'GREGORY', 'abc', 'abcdefghi', '1', 'islamicc', 'a-b', 'abc-def', '']
for (let i = 0; i < 5000; i++) {
  const o = {}
  const set = (name, percent, list) => { if (chance(percent)) o[name] = pick(list) }
  set('language', 15, ['pt', 'EN', 'mo', 'iw', 'x', 'engl', 'en-US', 'sh', '']); set('script', 10, ['latn', 'Cyrl', 'x', 'Latnn']); set('region', 15, ['br', 'US', '419', 'SU', 'x', 'USA'])
  set('calendar', 15, words); set('collation', 15, words); set('numberingSystem', 15, words)
  set('firstDayOfWeek', 15, ['mon', 'sun', '0', '1', '7', '8', 0, 3, 7, 8, 'x', 'true', 'MON', 'monday'])
  set('hourCycle', 10, ['h11', 'h12', 'h23', 'h24', 'x']); set('caseFirst', 10, ['upper', 'lower', 'false', 'x']); set('numeric', 15, [true, false])
  const tag = pick(['en', 'pt-BR', 'de-u-co-phonebk', 'zh-Hant-TW', 'en-US-u-kn-nu-thai-fw-tue', 'es-x-abc', 'sr-Latn', 'en_US', 'ca-valencia-u-hc-h12'])
  emit('locale_new', tag, Object.entries(o).map(([k, v]) => k + '=' + v).join(';'), attempt(() => new Intl.Locale(tag, o).toString()))
}
const samples = [' ', 'a', 'B', 'é', '1', '.', ',', "'", '\n', '\r', 'и', 'α', '\u0301', '\u{1F600}', '\u{1F3FD}', '\u200D', 'º', '_', '?', '!', '\ud83d', '한', '$', '·']
for (let i = 0; i < 6000; i++) {
  const text = Array.from({ length: random(16) }, () => pick(samples)).join(''), granularity = pick(['grapheme', 'word', 'sentence']), at = random(18)
  const s = new Intl.Segmenter(pick(allLocales), { granularity }), one = s.segment(text).containing(at)
  emit('segmenter', s.resolvedOptions().locale, 'granularity=' + granularity, text, at, [...s.segment(text)].map((x) => x.index + (x.isWordLike ? 'w' : '')).join(' '), one ? one.index + '+' + one.segment.length : 'undefined', JSON.stringify(Object.values(s.resolvedOptions())))
}
for (const key of ['calendar', 'collation', 'currency', 'numberingSystem', 'timeZone', 'unit', 'x']) emit('values', key, attempt(() => ['calendar', 'collation'].includes(key) ? '*' : Intl.supportedValuesOf(key).join(' ')))
