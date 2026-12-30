// Where Blink breaks lines, seen in the layout of a box without width. Chromium only.
const style = document.createElement('style')
style.textContent = 'div{width:0;font:10px monospace} .all{word-break:break-all} .keep{word-break:keep-all}'
document.head.append(style)
const ALPHABET = [...`abcXYZ019.,:;'"!?-_/()[]{}$%+=&@#*<>`, ...`ab1-?/(.`, ' ', ' ', ...'éßñאב‘’“”«»…–—€£°§¡¿·ㄱ각힣１Ａ。、「」！？日本語ひらカナー한국', '\u00A0', '\u200B', '\u2060', '\u{1F600}', '\u2010', '\u{1F1E7}', '\u{1F1F7}', '\u0301']
for (let i = 0; i < 6000; i++) {
  let text = ''
  for (let n = random(9) + 2; n > 0; n--) { const c = pick(ALPHABET); if (c !== ' ' || (text && !text.endsWith(' ') && n > 1)) text += c }
  for (const mode of ['', 'all', 'keep']) {
    const box = document.createElement('div')
    box.className = mode; box.textContent = text
    document.body.append(box)
    const node = box.firstChild, at = []
    let last = null
    const range = document.createRange()
    for (let k = 0; k < text.length; k++) {
      if ((text.charCodeAt(k) & 0xFC00) === 0xDC00) continue
      range.setStart(node, k); range.setEnd(node, k + 1)
      const rects = range.getClientRects()
      if (!rects.length || text[k] === ' ') continue
      const top = rects[rects.length - 1].top
      if (last !== null && top > last + 3) at.push(k)
      last = top
    }
    box.remove()
    emit('blink_line', text, mode || 'normal', at.join(' '))
  }
}
