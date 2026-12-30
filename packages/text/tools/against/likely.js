// Likely subtags: `und` with every script and region, other languages with some.
const regions = [], scripts = ['Latn', 'Cyrl', 'Arab', 'Hans', 'Hant', 'Hebr', 'Grek', 'Deva', 'Thai', 'Jpan', 'Kore', 'Beng', 'Taml', 'Telu', 'Ethi', 'Armn', 'Geor', 'Cans', 'Shaw', 'Zinh', 'Zzzz', 'Hang', 'Guru', 'Mong', 'Tfng', 'Nkoo', 'Adlm', 'Hani', 'Bopo', 'Khmr']
const known = new Intl.DisplayNames('en', { type: 'language', fallback: 'none' })
const languages = []
for (let a = 97; a < 123; a++) for (let b = 97; b < 123; b++) {
  const two = String.fromCharCode(a, b), upper = two.toUpperCase()
  if (known.of(two)) languages.push(two)
  if (new Intl.Locale('und-' + upper).region === upper) regions.push(upper)
  for (let c = 97; c < 123; c++) if (known.of(two + String.fromCharCode(c))) languages.push(two + String.fromCharCode(c))
}
regions.push('419', '001', '150', '142', '003', '019')
const ask = (t) => { const l = new Intl.Locale(t); emit('locale', t, l.toString(), l.maximize().toString(), l.minimize().toString()) }
for (const s of ['', ...scripts]) for (const r of ['', ...regions]) ask(['und', s, r].filter(Boolean).join('-'))
for (const l of languages) {
  ask(l)
  for (let i = 0; i < 40; i++) ask([l, chance(60) ? pick(scripts) : '', chance(70) ? pick(regions) : ''].filter(Boolean).join('-'))
}
