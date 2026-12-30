// Objects that say what they are when they become strings.
(() => {
  const link = document.createElement('a'), area = document.createElement('area'), style = document.createElement('style'), p = document.createElement('p')
  link.href = '/x?y#z'; area.href = '/b'; style.media = 'print, screen'; document.head.append(style); p.className = ' a  b '
  const all = { link, area, media: style.sheet.media, list: p.classList, url: new URL('http://a.example/b c'), location, params: new URLSearchParams('a=1&b=c d'), relation: Object.assign(document.createElement('link'), { rel: 'icon' }).relList }
  const out = {}
  for (const [name, it] of Object.entries(all)) out[name] = [`${it}`, it.toString(), it + '', it.toString.name, it.toString.length, Object.getOwnPropertyDescriptor(Object.getPrototypeOf(it), 'toString')?.enumerable ?? null, Object.hasOwn(it, 'toString')]
  out.same = [new URL(new URL('http://a.example/')).href, new URL(location) + '', new Request(new URL('/q', location)).url]
  out.illegal = (() => { try { return URL.prototype.toString.call({}) } catch (e) { return e.message } })()
  return out
})()
