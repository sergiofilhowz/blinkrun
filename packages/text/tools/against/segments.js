// Graphemes, words, sentences by Intl.Segmenter, line ends by V8's own iterator over ICU's.
const ALPHABET = [...` abcXYZ019.,:;'"!?-_/()[]{}$%+=&@#*<>`, '\n', '\r', '\t', ...'éßñאבגד’‘“”«»…–—‐€£°§¡¿·́̈ㄱㅏ가각힣１２ＡＢ。、「」（）！？日本語中文字ひらがなカタカナーっァ',
  '\u00A0', '\u00AD', '\u200B', '\u200D', '\u2060', '\uFEFF', '\u200E', '\u2028', '\u0085', '\u3000', '\u2009', '\u05F3', '\u05F4', '\u0600', '\u06DD', '\u0E33', '\u0903', '\u0915', '\u094D', '\u0937', '\u093C', '\u0C4D', '\u0C15', '\u1B05', '\u1B44', '\u1BC0', '\u1BF2', '\u25CC', '\uFFFC', '\u2024', '\u2014',
  '\u{1F600}', '\u{1F468}', '\u{1F469}', '\u{1F3FB}', '\u{1F3FF}', '\u2764', '\uFE0F', '\uFE0E', '\u{1F1E7}', '\u{1F1F7}', '\u{1F1E6}', '\u{E0067}', '\u{E007F}', '\u{1F8FF}', '\uD83D', '\uDE00', '\u20E3', '\u{1FAE0}']
const CJK = /[\p{sc=Han}\p{sc=Hiragana}\p{sc=Katakana}ー]/u
const segmenters = ['grapheme', 'word', 'sentence'].map((granularity) => new Intl.Segmenter('en', { granularity }))
const breaker = new Intl.v8BreakIterator('en', { type: 'line' })
for (let i = 0; i < 60000; i++) {
  let text = ''
  const few = Array.from({ length: 3 + random(8) }, () => pick(ALPHABET))
  for (let n = random(12) + 1; n > 0; n--) text += pick(chance(80) ? few : ALPHABET)
  for (const s of segmenters) {
    const kind = s.resolvedOptions().granularity
    if (kind === 'word' && CJK.test(text)) continue
    emit(kind, text, [...s.segment(text)].map((x) => x.index + (kind === 'word' && x.isWordLike ? 'w' : '')).join(' '))
  }
  breaker.adoptText(text)
  breaker.first()
  const at = []
  for (let b = breaker.next(); b !== -1; b = breaker.next()) at.push(b)
  emit('line', text, at.join(' '))
}
