// Which images with `loading="lazy"` are asked for: how near they must be, in what boxes, and what holds the `load` event back.
(async () => {
const out = {}
const wait = (ms) => new Promise((done) => setTimeout(done, ms))
let count = 0
// Whether the image loads by itself soon after it came.
const asks = async (style, around = (img) => img, ms = 60) => {
  const img = document.createElement('img')
  img.loading = 'lazy'; img.style.cssText = `position:absolute;width:10px;height:10px;${style}`
  const box = around(img); document.body.append(box)
  img.src = `/card.png?lazy${count++}`
  const before = img.complete
  await wait(ms)
  const r = [before, img.complete, img.naturalWidth > 0]
  box.remove(); return r
}
document.body.style.margin = '0'
const view = innerHeight, side = innerWidth
for (const far of [0, 1500, 2999, 3000, 3001]) out['below ' + far] = await asks(`top:${view + far}px;left:0`)
for (const far of [1499, 1500, 1501]) out['right ' + far] = await asks(`left:${side + far}px;top:0`)
for (const far of [5, 2999, 3000, 3001]) out['above ' + far] = await asks(`top:${-10 - far}px;left:0`)
out.none = await asks('display:none')
out.hidden = await asks('visibility:hidden;top:0')
out.clear = await asks('opacity:0;top:0')
out.empty = await asks('width:0;height:0;top:0')
const scroller = (img) => { const d = document.createElement('div'); d.style.cssText = 'position:relative;width:100px;height:100px;overflow:auto'; d.append(img); return d }
const clip = (img) => { const d = scroller(img); d.style.overflow = 'hidden'; return d }
for (const far of [150, 3099, 3100, 3101]) { out['scroller ' + far] = await asks(`top:${far}px;left:0`, scroller); out['clipped ' + far] = await asks(`top:${far}px;left:0`, clip) }
out.inside_none = await asks('top:0', (img) => { const d = document.createElement('div'); d.style.display = 'none'; d.append(img); return d })
const alone = document.createElement('img'); alone.loading = 'lazy'; alone.src = '/card.png?alone'; await wait(60); out.alone = [alone.complete, alone.naturalWidth]
const first = document.createElement('img'); first.src = '/card.png?first'; first.loading = 'lazy'; await wait(60); out.src_first = [first.complete, first.naturalWidth]
const known = new Image(); known.src = '/card.png?known'; await known.decode()
out.known = await (async () => { const img = new Image(); img.loading = 'lazy'; img.src = known.src; const now = img.complete; await wait(100); return [now, img.complete, img.naturalWidth] })()
out.data = await (async () => { const img = new Image(); img.loading = 'lazy'; img.src = 'data:image/gif;base64,R0lGODlhAQABAAAAACwAAAAAAQABAAA='; await wait(100); return [img.complete, img.naturalWidth] })()
const far = () => { const img = document.createElement('img'); img.loading = 'lazy'; img.style.cssText = 'position:absolute;width:10px;height:10px;top:9000px'; img.src = `/card.png?lazy${count++}`; document.body.append(img); return img }
const tell = async (name, f) => { const img = far(); await wait(100); const before = img.complete; let r = await f(img); await wait(60); out[name] = [before, img.complete, img.naturalWidth > 0, r ?? null]; img.remove(); scrollTo(0, 0) }
await tell('eager', (img) => { img.loading = 'eager' })
await tell('attribute_gone', (img) => { img.removeAttribute('loading') })
await tell('scrolled', () => { scrollTo(0, 8000) })
await tell('scrolled_part', () => { scrollTo(0, 9000 - innerHeight - 1300) })
await tell('moved', (img) => { img.style.top = '50px' })
await tell('decode', (img) => Promise.race([img.decode().then(() => 'decoded', (e) => e.name), wait(200).then(() => 'waits')]))
await tell('src_again', (img) => { img.src = '/card.png?other' })
await tell('current', (img) => [img.currentSrc.slice(-12, -1), img.width, img.naturalWidth])
{
  const frame = document.createElement('iframe'); const told = []; onmessage = (event) => told.push(event.data)
  frame.srcdoc = `<body style="margin:0"><img loading=lazy src="/card.png?near"><img loading=lazy src="/card.png?far" style="position:absolute;top:9000px"><script>
    const say = () => parent.postMessage([...document.images].map((i) => i.complete), '*'); onload = () => { say(); setTimeout(say, 100) }</` + 'script>'
  document.body.append(frame); await wait(300); out.in_frame = [told[0]?.[1], told[1]]; frame.remove()
}
return out
})()
