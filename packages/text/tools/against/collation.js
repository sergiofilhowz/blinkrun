// Intl.Collator over random texts, most of them alike.
const letters = ['aAbBcChHlLnNoOeEsSuUzZ', 'áàâäãåÁÀÂÄçÇñÑéèëÉíïóöõøÖØúüÜßæÆœýÿ', '0123456789', '٣٤१２３²½', ' -_.,;:!?\'"()[]{}@*/\\&#%', '+=<>|~^`$€£¥°©', 'αβγάΑΒπΣσς', 'абвйЙёЁжЖ', '日本語中文漢字', 'あぁアァｱかがガ', '한국어가각', 'אבגשׁ', 'ابتأإ', 'กขเกแก', '\u0301\u0308\u0303\u0323\u0327\u0306', 'ǆǅǄﬁ㎏ⅣªºĀāǟſẞŋıİĿŀ·', '😀🎉👍☃★→', '\u0000\u00ad\u200b\u200d\ufeff\u3000\t\n', '𝐀𝐚𐐀𐐨𠀀', '\ud800\udc00\ufffd\uffff']
const alphabets = letters.map((l) => Array.from(l))
const word = () => {
  const own = chance(60) ? [0, 1, 2] : [0, random(letters.length), random(letters.length)]
  return Array.from({ length: random(7) }, () => pick(alphabets[pick(own)])).join('')
}
const change = (text) => {
  const all = Array.from(text), at = random(all.length + 1)
  const kind = random(6)
  if (kind === 0) all.splice(at, 1)
  else if (kind === 1) all.splice(at, 0, pick(alphabets[random(alphabets.length)]))
  else if (kind === 2 && all[at]) all[at] = all[at].toUpperCase()
  else if (kind === 3) return text.normalize(pick(['NFD', 'NFC', 'NFKD']))
  else if (kind === 4 && all[at]) all[at] = all[at].normalize('NFD')[0]
  else return Array.from(text + pick(alphabets[pick([0, 1, 2])])).join('')
  return all.join('')
}
const bag = () => {
  const o = {}
  if (chance(8)) o.usage = pick(['sort', 'search'])
  if (chance(8)) o.collation = pick(['phonebk', 'trad', 'default', 'standard'])
  if (chance(25)) o.numeric = pick([true, false])
  if (chance(20)) o.caseFirst = pick(['upper', 'lower', 'false'])
  if (chance(45)) o.sensitivity = pick(['base', 'accent', 'case', 'variant'])
  if (chance(15)) o.ignorePunctuation = pick([true, false])
  return o
}
const anyLocale = () => pick(['en', 'en-US', 'en-GB', 'pt-BR', 'pt', 'es', 'es', 'es-MX', 'de', 'de', 'de-AT', 'xx']) + (chance(25) ? '-u' + (chance(50) ? '-co-' + pick(['phonebk', 'phonebk', 'trad', 'trad', 'standard', 'search']) : '') + (chance(30) ? '-kf-' + pick(['upper', 'lower', 'false']) : '') + '-kn' + pick(['', '-false', '-true']) : '')
for (let i = 0; i < 4000; i++) {
  const l = anyLocale(), o = bag(), c = new Intl.Collator(l, o)
  emit('collator', l, Object.entries(o).map(([k, v]) => k + '=' + v).join(';'), JSON.stringify(Object.values(c.resolvedOptions())))
  for (let j = 0; j < 8; j++) {
    const a = word(), b = chance(70) ? change(a) : word()
    emit('collation', l, Object.entries(o).map(([k, v]) => k + '=' + v).join(';'), a, b, c.compare(a, b))
  }
}
