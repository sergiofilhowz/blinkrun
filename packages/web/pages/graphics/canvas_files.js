// What a canvas writes as files: their kinds, their limits, and the px that are read back.
(async () => {
const out = {}
const t = async (name, f) => { try { out[name] = await f() } catch (e) { out[name] = `${e.name}: ${e.message}` } }
const canvas = (width, height) => Object.assign(document.createElement('canvas'), { width, height })
const paint = (c) => {
  const x = c.getContext('2d')
  x.fillStyle = '#c33'; x.fillRect(0, 0, c.width / 2, c.height)
  x.fillStyle = 'rgba(0, 0, 255, .5)'; x.fillRect(c.width / 2, 0, c.width, c.height / 2)
  return c
}
const read = async (blob) => {
  const image = await createImageBitmap(blob), c = canvas(image.width, image.height), x = c.getContext('2d')
  x.drawImage(image, 0, 0)
  // JPEG and Chromium's WebP lose a little.
  const at = (px, py) => [...x.getImageData(px, py, 1, 1).data].map((v) => Math.round(v / 26))
  return [blob.type, blob.size > 0, image.width, image.height, at(2, 2), at(image.width - 3, 2), at(image.width - 3, image.height - 3)]
}
const blob = (c, ...rest) => new Promise((done) => c.toBlob(done, ...rest))
for (const kind of ['image/png', 'image/jpeg', 'image/webp', 'image/avif', 'text/x', 'IMAGE/WEBP']) {
  await t('blob ' + kind, async () => read(await blob(paint(canvas(40, 30)), kind, 0.9)))
  await t('url ' + kind, async () => { const url = paint(canvas(40, 30)).toDataURL(kind); return [url.slice(0, url.indexOf(',')), await read(await (await fetch(url)).blob())] })
  await t('offscreen ' + kind, async () => read(await paint(new OffscreenCanvas(40, 30)).convertToBlob({ type: kind, quality: 0.8 })))
}
for (const [width, height] of [[16383, 1], [16384, 1], [1, 16383], [1, 16384], [0, 5]]) {
  await t(`wide ${width}x${height}`, async () => {
    const c = canvas(width, height), b = await blob(c, 'image/webp')
    return [c.toDataURL('image/webp').slice(0, 16), b && b.type, c.toDataURL('image/jpeg').slice(0, 16)]
  })
}
await t('offscreen wide', async () => { const o = new OffscreenCanvas(16384, 1); o.getContext('2d'); return (await o.convertToBlob({ type: 'image/webp' })).type })
await t('offscreen none', async () => { const o = new OffscreenCanvas(0, 1); o.getContext('2d'); return (await o.convertToBlob({ type: 'image/webp' })).type })
return out
})()
