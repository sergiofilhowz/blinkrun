// Canvases in workers, and elements that show what an `OffscreenCanvas` draws, here or in a worker.
(async () => {
const out = {}
const wait = (ms) => new Promise((done) => setTimeout(done, ms))
const made = []
const start = (code) => { const worker = new Worker(URL.createObjectURL(new Blob([code], { type: 'text/javascript' }))); made.push(worker); worker.onerror = (event) => { out['error ' + made.length] = event.message }; return worker }
const next = (worker) => Promise.race([new Promise((done) => { worker.onmessage = (event) => done(event.data) }), wait(1500).then(() => 'never')])
// Runs a function in a worker with what it is given.
const run = async (f, ...given) => { const worker = start(`onmessage = async (event) => { try { postMessage(await (${f})(...event.data)) } catch (error) { postMessage(error.name + ': ' + error.message) } }`); worker.postMessage(given); return await next(worker) }
const px = (source, x = 5, y = 5) => { const c = document.createElement('canvas'); c.width = c.height = 40; const g = c.getContext('2d'); try { g.drawImage(source, 0, 0) } catch (error) { return `${error.name}: ${error.message}` } return [...g.getImageData(x, y, 1, 1).data].join() }

out.names = await run(() => ['OffscreenCanvas', 'OffscreenCanvasRenderingContext2D', 'ImageBitmap', 'createImageBitmap', 'ImageData', 'Path2D', 'CanvasGradient', 'CanvasPattern', 'TextMetrics', 'FontFace', 'fonts', 'FontFaceSet', 'ImageBitmapRenderingContext', 'WebGLRenderingContext', 'WebGL2RenderingContext', 'DOMMatrix', 'DOMPoint', 'DOMRect', 'DOMQuad', 'requestAnimationFrame', 'HTMLCanvasElement', 'CanvasRenderingContext2D', 'Image', 'AudioContext', 'HTMLImageElement'].map((name) => `${name}:${name in self}`).join(' '))
out.draws = await run(() => { const c = new OffscreenCanvas(20, 10); const g = c.getContext('2d'); g.fillStyle = 'red'; g.fillRect(0, 0, 5, 5); return [...g.getImageData(4, 4, 2, 1).data].join() })
const blob = await (await fetch('/card.png')).blob()
out.thumbnail = await run(async (file) => {
  const bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' }); const c = new OffscreenCanvas(30, 20); const g = c.getContext('2d')
  g.drawImage(bitmap, 0, 0, 30, 20); bitmap.close(); const webp = await c.convertToBlob({ type: 'image/webp', quality: 0.8 }); const back = await createImageBitmap(webp)
  return [bitmap.width, webp.type, webp.size > 0, back.width, back.height].join()
}, blob)
out.svg_file = await run(async (file) => { const bitmap = await createImageBitmap(file); return bitmap.width }, new Blob(['<svg xmlns="http://www.w3.org/2000/svg" width="8" height="9"/>'], { type: 'image/svg+xml' }))
out.text = await run(() => { const g = new OffscreenCanvas(100, 20).getContext('2d'); g.font = '16px sans-serif'; g.fillText('Hello', 0, 15); return [g.measureText('Hello').width, g.getImageData(0, 0, 100, 20).data.some((it) => it)].join() })
out.gl = await run(() => { const gl = new OffscreenCanvas(4, 4).getContext('webgl2'); gl.clearColor(1, 0, 0, 1); gl.clear(gl.COLOR_BUFFER_BIT); const data = new Uint8Array(4); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, data); return data.join() })
out.frames = await run(() => new Promise((done) => { const at = []; const step = (now) => { at.push(typeof now); if (at.length === 3) done(at.join()); else requestAnimationFrame(step) }; requestAnimationFrame(step) }))
out.font = await run(async (address) => { const face = new FontFace('Own', `url(${address})`); fonts.add(face); const r = await face.load().then(() => 'loaded', (error) => error.name + ': ' + error.message); return [r, fonts.size, face.status].join() }, location.origin + '/none.woff2')

{
  const worker = start(`const c = new OffscreenCanvas(8, 8); const g = c.getContext('2d'); g.fillStyle = '#0f0'; g.fillRect(0, 0, 8, 8); const b = c.transferToImageBitmap(); postMessage(b, [b])`)
  const bitmap = await next(worker); out.bitmap_back = [bitmap.width, px(bitmap)]
  const c = document.createElement('canvas'); c.getContext('bitmaprenderer').transferFromImageBitmap(bitmap); out.bitmap_shown = [c.width, px(c), bitmap.width]
}
// An element that a worker draws for.
const place = (width = 20, height = 20) => { const c = document.createElement('canvas'); c.width = width; c.height = height; document.body.append(c); return c }
const drawer = `let g; onmessage = (event) => {
  const { canvas, color, size, close, frame } = event.data
  if (canvas) g = canvas.getContext('2d')
  if (size) g.canvas.width = size
  const go = () => { g.fillStyle = color; g.fillRect(0, 0, 100, 100); postMessage('drawn'); if (event.data.close) self.close() }
  if (frame) requestAnimationFrame(go); else go()
}`
{
  const element = place(); const worker = start(drawer); const canvas = element.transferControlToOffscreen()
  out.before = [px(element), element.width]
  worker.postMessage({ canvas, color: '#00f' }, [canvas]); await next(worker); await wait(60); out.placed = px(element)
  worker.postMessage({ color: '#f00', frame: true }); await next(worker); await wait(60); out.placed_frame = px(element)
  worker.postMessage({ color: '#0f0', size: 30 }); await next(worker); await wait(60); out.placed_size = [px(element, 25), element.width, element.getAttribute('width'), element.getBoundingClientRect().width]
  out.placed_file = await Promise.resolve().then(() => element.toDataURL().length > 100).catch((error) => `${error.name}: ${error.message}`)
  out.placed_context = await Promise.resolve().then(() => element.getContext('2d')).catch((error) => `${error.name}: ${error.message}`)
  out.placed_bitmap = await createImageBitmap(element).then((it) => [it.width, it.height], (error) => `${error.name}: ${error.message}`)
  worker.terminate(); await wait(30); out.placed_after = px(element)
}
{
  const element = place(); const worker = start(drawer); const canvas = element.transferControlToOffscreen()
  worker.postMessage({ canvas, color: '#0ff', close: true }, [canvas]); await next(worker); await wait(60); out.placed_closed = px(element)
}
// The same without a worker.
{
  const element = place(); const canvas = element.transferControlToOffscreen(); const g = canvas.getContext('2d'); g.fillStyle = '#f0f'; g.fillRect(0, 0, 20, 20)
  await wait(60); out.here = px(element); canvas.width = 25; await wait(60); out.here_size = [px(element), element.width, element.getBoundingClientRect().width]
}
for (const worker of made) worker.terminate()
return out
})()
