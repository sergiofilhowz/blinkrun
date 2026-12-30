// Locale identifiers: canonical form, likely subtags, negotiation.
const languages = ['en', 'EN', 'pt', 'es', 'de', 'zh', 'sr', 'sh', 'iw', 'cmn', 'und', 'hy', 'no', 'prs', 'cnr', 'sgn', 'mo', 'tl', 'uz', 'az', 'pa', 'ja', 'qaa', 'aaa', 'posix', 'ku', 'art', 'cel', 'swc', 'deu', 'root', 'x', 'i', 'fr', 'hi', 'yue', 'mn', 'kk']
const scripts = ['Latn', 'latn', 'Cyrl', 'Hans', 'Hant', 'Arab', 'Qaai', 'Zzzz', 'Shaw', 'Thai', 'Deva']
const regions = ['US', 'br', 'PT', 'GB', '419', '001', 'YU', 'SU', 'AN', '062', '840', 'DE', 'CN', 'TW', 'PE', 'IN', 'RS', 'NT', 'UK', 'BU', 'DD', 'ZZ', 'AQ', '076', 'CS', 'MX', 'AT', 'CH']
const variants = ['posix', '1996', '1901', 'valencia', 'arevela', 'arevmda', 'heploc', 'hepburn', 'rozaj', 'biske', 'polytoni', 'aaland', 'saaho', 'lojban', 'bokmal', 'abc', '1abc', 'variant']
const words = ['phonebk', 'latn', 'arab', 'gregory', 'gregorian', 'islamicc', 'true', 'yes', 'no', 'false', 'h12', 'h23', 'attr', 'primary', 'imperial', 'usca', 'uszzzz', 'cn11', 'no23', 'fi01', 'frg', 'cnckg', 'eire', 'est', 'buddhist', 'a', 'ab', 'names', 'standard', 'toolongvalue']
const keys = ['ca', 'co', 'nu', 'hc', 'kn', 'kf', 'ks', 'ms', 'rg', 'sd', 'tz', 'kb', 'kc', 'xx', 'm0', 't0', '1a', 'cu', 'fw']
const maybe = (percent, list) => chance(percent) ? [pick(list)] : []
const tag = () => {
  const parts = [pick(languages), ...maybe(35, scripts), ...maybe(55, regions), ...maybe(20, variants), ...maybe(8, variants)]
  if (chance(35)) { parts.push('u', ...maybe(20, words)); for (let i = random(4); i >= 0; i--) parts.push(pick(keys), ...maybe(85, words), ...maybe(8, words)) }
  if (chance(10)) { parts.push('t', ...maybe(60, languages), ...maybe(30, regions)); for (let i = random(3); i > 0; i--) parts.push(pick(['m0', 't0', 'k0', 'x0']), ...maybe(95, words)) }
  if (chance(5)) parts.push(pick(['a', 'b', 'r', '0', 'x', 'u']), ...maybe(95, words.filter((w) => w !== 'yes' && w !== 'true')))
  if (chance(4)) parts.splice(random(parts.length), 0, pick(['', 'a', '12', 'foo', '_']))
  return parts.join('-')
}
for (let i = 0; i < 20000; i++) {
  const t = tag()
  const canonical = attempt(() => Intl.getCanonicalLocales(t)[0])
  if (canonical.startsWith('RangeError')) { emit('locale', t, 'invalid', '', ''); continue }
  emit('locale', t, canonical, attempt(() => new Intl.Locale(t).maximize().toString()), attempt(() => new Intl.Locale(t).minimize().toString()))
}
for (let i = 0; i < 5000; i++) {
  const list = Array.from({ length: 1 + random(3) }, () => [pick(['en', 'pt', 'es', 'de', 'xx', 'qaa']), ...maybe(10, ['Latn']), ...maybe(70, regions), ...maybe(10, ['x-abc'])].join('-'))
  emit('negotiate', list.join(','), ...[Intl.NumberFormat, Intl.PluralRules, Intl.Collator].map((f) => new f(list).resolvedOptions().locale), Intl.ListFormat.supportedLocalesOf(list).join(','))
}
