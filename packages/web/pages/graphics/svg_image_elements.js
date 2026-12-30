// `<image>` of inline SVG: when it loads, what it says, how large it is, and what draws it.
(async () => {
const out = {}
const wait = (ms) => new Promise((done) => setTimeout(done, ms))
const NS = 'http://www.w3.org/2000/svg', XLINK = 'http://www.w3.org/1999/xlink'
const png = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAB3RJTUUH4QUSEioKsyAgywAAABl0RVh0Q29tbWVudABDcmVhdGVkIHdpdGggR0lNUFeBDhcAAAAWSURBVAjXY9y3bx8DAwPL58+fGRgYACktBRltLfebAAAAAElFTkSuQmCC'
const svg = document.createElementNS(NS, 'svg'); svg.setAttribute('width', 300); svg.setAttribute('height', 200); document.body.append(svg)
const make = (attributes, into = svg) => {
  const image = document.createElementNS(NS, 'image'); image.heard = []
  for (const kind of ['load', 'error']) image.addEventListener(kind, (event) => image.heard.push([event.type, event.constructor.name, event.bubbles, event.cancelable]))
  for (const [name, value] of Object.entries(attributes)) name === 'xlink' ? image.setAttributeNS(XLINK, 'xlink:href', value) : image.setAttribute(name, value)
  into?.append(image); return image
}
const box = (image) => { const r = image.getBoundingClientRect(); const s = svg.getBoundingClientRect(); return [r.x - s.x, r.y - s.y, r.width, r.height] }
const say = async (name, image) => { await wait(60); out[name] = [image.heard, box(image)] }
await say('href', make({ href: '/card.png?1' }))
await say('xlink', make({ xlink: '/card.png?2' }))
await say('both', make({ xlink: '/none.png', href: '/card.png?3' }))
await say('data', make({ href: png, x: 5, y: 6, width: 20, height: 30 }))
await say('half', make({ href: '/card.png?4', width: 30 }))
await say('height', make({ href: '/card.png?5', height: 80 }))
await say('missing', make({ href: '/none.png' }))
await say('missing_sized', make({ href: '/none.png', width: 10, height: 10 }))
await say('empty', make({ href: '' }))
await say('without', make({}))
await say('alone', make({ href: '/card.png?6' }, null))
await say('in_defs', make({ href: '/card.png?7' }, svg.appendChild(document.createElementNS(NS, 'defs'))))
await say('none', make({ href: '/card.png?8', style: 'display:none' }))
await say('svg_picture', make({ href: 'data:image/svg+xml,' + encodeURIComponent(`<svg xmlns="${NS}" width="40" height="50"/>`) }))
{ const image = make({ href: '/card.png?9' }); await wait(60); image.setAttribute('href', '/card.png?10'); await wait(60); image.removeAttribute('href'); await say('changed', image) }
{ const image = make({ href: '/card.png?11' }); await wait(60); image.setAttribute('href', '/card.png?11'); await say('set_again', image) }
const tried = (promise) => Promise.race([promise.then((it) => String(it), (error) => `${error.name}: ${error.message}`), wait(200).then(() => 'waits')])
out.decode = await tried(make({ href: '/card.png?12' }).decode())
out.decode_data = await tried(make({ href: png }).decode())
out.decode_missing = await tried(make({ href: '/none.png' }).decode())
out.decode_without = await tried(make({}).decode())
{ const image = make({ href: '/card.png?13' }); const going = image.decode(); image.setAttribute('href', '/card.png?14'); out.decode_changed = await tried(going) }
{ const image = make({}); out.members = [image.decoding, image.crossOrigin, image.complete, image.naturalWidth, image.loading]; image.decoding = 'async'; image.crossOrigin = 'x'; out.set = [image.decoding, image.crossOrigin, image.getAttribute('decoding'), image.getAttribute('crossorigin')]; image.setAttribute('decoding', 'no'); out.odd = image.decoding }
const canvas = document.createElement('canvas'); canvas.width = canvas.height = 80; const context = canvas.getContext('2d')
const drawn = (image, ...rest) => { context.clearRect(0, 0, 80, 80); try { context.drawImage(image, ...rest) } catch (error) { return `${error.name}: ${error.message}` } const { data } = context.getImageData(0, 0, 80, 80); let n = 0; for (let i = 3; i < data.length; i += 4) if (data[i]) n++; return n }
{ const image = make({ href: '/card.png?15' }); out.draw_early = drawn(image, 0, 0); await wait(60); out.draw = drawn(image, 0, 0); out.draw_sized = drawn(image, 0, 0, 10, 10) }
{ const image = make({ href: '/card.png?16', width: 20, height: 20 }); await wait(60); out.draw_given = drawn(image, 0, 0); out.bitmap = await tried(createImageBitmap(image).then((it) => `${it.width}x${it.height}`)) }
{ const image = make({ href: '/none.png' }); await wait(60); out.draw_missing = drawn(image, 0, 0); out.bitmap_missing = await tried(createImageBitmap(image).then((it) => `${it.width}x${it.height}`)) }
{ const image = make({}); out.draw_without = drawn(image, 0, 0) }
{
  const frame = document.createElement('iframe'); const told = []; onmessage = (event) => told.push(event.data)
  frame.srcdoc = `<svg><image href="/card.png?17" onload="parent.postMessage('image', '*')"/></svg><script>onload = () => parent.postMessage('page', '*')</` + 'script>'
  document.body.append(frame); await wait(200); out.page_waits = told; frame.remove()
}
return out
})()
