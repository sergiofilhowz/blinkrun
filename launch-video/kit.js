// What the launch films share: the drawing, the eye, and the scenes that every film has. A film is web.js or android.js, and picks its scenes in the order of the song.
// draw(g, t) paints the picture at second t of the song and depends on nothing else, so frames can be made in any order and by several browsers at once.
// The song has 130 beats a minute, the first at 1.875 s. Words come when they are sung. Grey is the way it was, colour is blinkrun. Every number is on the landing page or in android/README.md.
export const W = 1920, H = 1080, FPS = 60
// How long the film is, and the second of the song at second t of the film: a film may leave out a bar.
export const film = { length: 60, at: t => t }

export const BEAT = 60 / 130, B = n => 1.875 + n * BEAT
export const TURN = 2 * Math.PI, WHITE = '#f4f6f6', INK = '#0c0f11', MUTE = '#9aa4a8', GREY = '#5a6468', LINE = '#d5dbdc'
export const EYES = { glacier: { iris: '#74d2ef', deep: '#0b5f80', field: '#06303f' }, moss: { iris: '#84e3a4', deep: '#17693a', field: '#0a331d' }, copper: { iris: '#ffb866', deep: '#934507', field: '#421c03' }, violet: { iris: '#bcaaff', deep: '#4f37b0', field: '#21164f' } }
export const INSTALL = 'curl -fsSL https://sergiofilhowz.github.io/blinkrun/install.sh | sh', ADDRESS = 'sergiofilhowz.github.io/blinkrun'

// Time and motion
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), part = (t, a, b) => clamp((t - a) / (b - a)), lerp = (a, b, k) => a + (b - a) * k
export const outExpo = x => x >= 1 ? 1 : 1 - 2 ** (-10 * x), inExpo = x => x <= 0 ? 0 : 2 ** (10 * x - 10), outCubic = x => 1 - (1 - x) ** 3, inCubic = x => x ** 3
export const inOut = x => x < .5 ? 4 * x ** 3 : 1 - (2 - 2 * x) ** 3 / 2, over = x => 1 + 2.7 * (x - 1) ** 3 + 1.7 * (x - 1) ** 2
export const hash = n => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s) }
// The bass drum: 1 when it hits, then it fades. It rests where the song's does.
const DRUM = [[0, 40], [48, 72], [88, 100], [108, 123]]
export const kick = t => { const n = Math.floor((t - B(0)) / BEAT + 1e-6); return DRUM.some(([a, b]) => n >= a && n < b) ? Math.exp(-(t - B(n)) * 9) : 0 }

// Type
const FACE = { display: '"Funnel Display"', sans: '"Funnel Sans"', mono: '"Geist Mono"' }
export const face = (g, size, { font = 'display', weight = font === 'display' ? 700 : 400, track = font === 'display' ? -.035 : 0 } = {}) => { g.font = `${weight} ${size}px ${FACE[font]}`; g.letterSpacing = `${track * size}px`; return track * size }
export const wide = (g, text, size, o) => { const track = face(g, size, o); return g.measureText(text).width - track }
export const write = (g, text, x, y, size, o = {}) => {
  const { color = WHITE, align = 'left', alpha = 1 } = o; if (alpha <= 0) return
  g.save(); const w = wide(g, text, size, o); g.globalAlpha *= alpha; g.fillStyle = color; g.fillText(text, align === 'center' ? x - w / 2 : align === 'right' ? x - w : x, y); g.restore()
}
// A line that is sung: every word rises from behind the baseline when its time comes. [[word, second], …]
export const sing = (g, t, words, x, y, size, o = {}) => {
  g.save(); g.beginPath(); g.rect(-W, y - size * .92, 3 * W, size * 1.2); g.clip()
  let at = o.align === 'center' ? x - wide(g, words.map(w => w[0]).join(' '), size, o) / 2 : x
  for (const [word, when] of words) {
    const k = outExpo(part(t, when - .05, when + .33))
    if (k > 0) write(g, word, at, y + (1 - k) * size * 1.15, size, { ...o, align: 'left' })
    at += wide(g, word + ' ', size, o) + face(g, size, o)
  }
  g.restore()
}
export const lines = (g, t, rows, x, y, size, o = {}) => rows.forEach((row, i) => sing(g, t, row, x, y + i * size * (o.leading ?? .98), size, o))

// Shapes
export const fill = (g, color) => { g.fillStyle = color; g.fillRect(-W, -H, 3 * W, 3 * H) }
export const disc = (g, x, y, r, color) => { g.fillStyle = color; g.beginPath(); g.arc(x, y, Math.max(0, r), 0, TURN); g.fill() }
export const box = (g, x, y, w, h, r, color) => { g.fillStyle = color; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill() }
export const shade = (g, x0, x1, a = 1) => { const s = g.createLinearGradient(x0, 0, x1, 0); s.addColorStop(0, `rgba(0,0,0,${a})`); s.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = s; g.fillRect(0, 0, W, H) }

// The eye
export const pictures = {}, sheet = (w, h) => Object.assign(document.createElement('canvas'), { width: w, height: h })
const GLINT = new Path2D('M14 38Q18 20 38 17 120 4 196 24q12 4 11 18 2 54-13 98-5 13-20 11-70-12-132-1-15 2-19-13Q10 86 14 38z')
const picture = async url => { const i = new Image(); i.src = url; await i.decode(); return i }
export const load = async (irises, img) => {
  await Promise.all(['500 40px "Funnel Display"', '700 40px "Funnel Display"', '800 40px "Funnel Display"', '400 40px "Funnel Sans"', '600 40px "Funnel Sans"', '400 40px "Geist Mono"', '600 40px "Geist Mono"'].map(async f => { if (!(await document.fonts.load(f, 'aı✓')).length) throw new Error(`no font: ${f}`) }))
  await Promise.all(Object.keys(EYES).map(async eye => {
    const whole = await picture(`${irises}/${eye}.webp`)
    for (const grey of eye === 'glacier' ? [false, true] : [false]) {
      const sizes = pictures[grey ? 'grey' : eye] = []
      for (const size of [2800, 1400, 700, 350, 120]) {
        if (size > whole.width) continue
        const c = sheet(size, size), g = c.getContext('2d'), from = sizes.at(-1) ?? whole; g.imageSmoothingQuality = 'high'
        if (grey && !sizes.length) g.filter = 'grayscale(1) brightness(.92)'
        g.drawImage(from, 0, 0, size, size); g.filter = 'none'
        if (!sizes.length) { const rim = g.createRadialGradient(size / 2, size / 2, size * .485, size / 2, size / 2, size * .497); rim.addColorStop(0, '#000'); rim.addColorStop(1, '#0000'); g.globalCompositeOperation = 'destination-in'; g.fillStyle = rim; g.fillRect(0, 0, size, size) }
        sizes.push(c)
      }
    }
  }))
  for (const name of ['blinkrun', 'chromium']) pictures[name] = await picture(`${img}/drawn-by-${name}.webp`)
  const c = pictures.glint = sheet(880, 680), g = c.getContext('2d'), light = g.createLinearGradient(0, 0, 154, 170); g.scale(4, 4)
  light.addColorStop(0, '#fffffff2'); light.addColorStop(.55, '#ffffff80'); light.addColorStop(1, '#ffffff1f'); g.fillStyle = light; g.fill(GLINT); g.globalCompositeOperation = 'destination-out'
  for (const [x, y] of [[36, 33], [53, 30], [70, 28]]) disc(g, x, y, 5, '#000')
  g.lineWidth = 4; g.stroke(new Path2D('M16 50Q110 30 207 54')); g.lineWidth = 7; g.lineCap = g.lineJoin = 'round'; g.stroke(new Path2D('M38 74l7 7 13-14M74 74q50-7 96 1M37 100l7 7 13-14M73 99q36-5 70-2M39 126l7 7 13-14M75 124q46-5 82 1'))
  const n = pictures.grain = sheet(512, 512), h = n.getContext('2d'), d = h.createImageData(512, 512)
  for (let i = 0; i < 512 * 512; i++) { const v = hash(i % 512 + 911 * Math.floor(i / 512)); d.data.fill(v > .5 ? 255 : 0, i * 4, i * 4 + 3); d.data[i * 4 + 3] = Math.abs(v - .5) * 14 }
  h.putImageData(d, 0, 0)
}
export const iris = (g, eye, x, y, r, { turn = 0, alpha = 1, pupil = 1, glint = 0 } = {}) => {
  if (r < 1) return
  const sizes = pictures[eye], from = sizes.findLast(c => c.width >= 2 * r) ?? sizes[0]
  g.save(); g.globalAlpha *= alpha; g.imageSmoothingQuality = r < 700 ? 'high' : 'medium'; g.translate(x, y); g.save(); g.rotate(turn); g.drawImage(from, -r, -r, 2 * r, 2 * r); g.restore()
  if (pupil > 0) { const q = r * .165 * pupil, hole = g.createRadialGradient(0, 0, q * .9, 0, 0, q * 1.14); hole.addColorStop(0, '#000'); hole.addColorStop(1, '#0000'); disc(g, 0, 0, q * 1.14, hole) }
  if (glint) { g.globalAlpha *= glint; g.globalCompositeOperation = 'screen'; g.drawImage(pictures.glint, -.32 * r, -.54 * r, .42 * r, .3245 * r) }
  g.restore()
}
// The lids, around a point: open = 1 leaves the picture alone, 0 is dark.
export const lids = (g, open, { x = W / 2, y = H * .54, w = W * .75, up = H * 1.1, down = H * .95, color = '#000' } = {}) => {
  if (open >= 1) return
  const slit = () => { g.moveTo(x - w, y); g.quadraticCurveTo(x, y - 2 * up * open, x + w, y); g.quadraticCurveTo(x, y + 2 * down * open, x - w, y) }
  g.save()
  if (open > 0) { g.strokeStyle = color; g.globalAlpha = .055; g.beginPath(); slit(); for (let i = 1; i < 19; i++) { g.lineWidth = i * i * w * .0006; g.stroke() } g.globalAlpha = 1 }
  g.fillStyle = color; g.beginPath(); g.rect(x - 3 * W, y - 3 * H, 6 * W, 6 * H); if (open > 0) slit(); g.fill('evenodd'); g.restore()
}
export const blink = (t, at, { close = .1, hold = .02, open = .26 } = {}) => t <= at - close ? 1 : t < at ? 1 - inCubic(part(t, at - close, at)) : t < at + hold ? 0 : outCubic(part(t, at + hold, at + hold + open))

// The race of the landing page. A worker owns a sector of the iris and lights its fibres one after another; a fibre is a test that passed.
export const N = 370
let seed = 11; const next = () => (seed = seed * 16807 % 2147483647) / 2147483647
export const workers = count => Array.from({ length: count }, (_, w) => { const n = Math.floor(N * (w + 1) / count) - Math.floor(N * w / count); let t = 0; const at = Array.from({ length: n }, () => t += .25 + next() * next() * 3), last = w ? .93 + next() * .07 : 1; return at.map(x => x / t * last) })
export const race = (g, eye, x, y, r, team, k, { count = true, turn = 0 } = {}) => {
  let done = 0, first = 0; const heads = [], step = TURN / N
  iris(g, eye, x, y, r, { alpha: .2, pupil: 0 })
  g.save(); g.beginPath()
  for (const at of team) { const n = at.filter(q => q <= k).length, from = first * step - TURN / 4 + turn; done += n; first += at.length; if (n) { g.moveTo(x, y); g.arc(x, y, r, from, from + n * step); g.closePath(); if (n < at.length) heads.push(from + n * step) } }
  g.clip(); iris(g, eye, x, y, r, { pupil: 0 }); g.restore()
  g.save(); g.globalCompositeOperation = 'lighter'
  for (const a of heads) {
    const u = Math.cos(a) * r, v = Math.sin(a) * r, light = g.createLinearGradient(x + u * .3, y + v * .3, x + u * .98, y + v * .98); for (const [s, c] of [[0, '#fff0'], [.3, '#fff'], [.7, '#fff'], [1, '#fff0']]) light.addColorStop(s, c)
    g.strokeStyle = light; for (const [w, alpha] of [[.03, .1], [.014, .2], [.004, 1]]) { g.globalAlpha = alpha; g.lineWidth = 2 * r * w; g.beginPath(); g.moveTo(x + u * .3, y + v * .3); g.lineTo(x + u * .98, y + v * .98); g.stroke() }
  }
  g.restore()
  const hole = g.createRadialGradient(x, y, r * .27, x, y, r * .36); hole.addColorStop(0, '#000'); hole.addColorStop(1, '#0000'); disc(g, x, y, r * .36, hole)
  if (count) write(g, count === true ? String(done) : count(done), x, y + r * .085, r * .25, { align: 'center' })
  return done
}

// blinkrun with an eye for the dot of the i. x is the middle, y the baseline; `letters` moves them in, `open` is the lid of the eye.
export const word = (g, x, y, size, { eye = 'glacier', letters = 1, open = 1, left = 1, right = 1, dot = true, color = WHITE, pupil = 1 } = {}) => {
  const o = { track: -.045 }, all = wide(g, 'blınkrun', size, o), x0 = x - all / 2, at = s => { face(g, size, o); return x0 + g.measureText(s).width }
  g.save(); g.beginPath(); g.rect(-W, y - size * .85, 3 * W, size * .9); g.clip()
  ;[...'blınkrun'].forEach((c, i) => { const k = letters >= 1 ? 1 : outExpo(clamp(letters * 1.9 - i * .11)), side = i < 5 ? left : right; if (side > 0 && k > 0) write(g, c, at('blınkrun'.slice(0, i)) + (i < 5 ? -1 : 1) * (1 - side) * size * .9, y + (1 - k) * size, size, { ...o, color, alpha: side }) })
  g.restore()
  const spot = wordDot(g, x, y, size)
  if (dot) { iris(g, eye, spot.x, spot.y, spot.r, { pupil }); if (open < 1) { g.save(); g.beginPath(); g.arc(spot.x, spot.y, spot.r + 2, 0, TURN); g.clip(); lids(g, open, { x: spot.x, y: spot.y, w: spot.r * 1.5, up: spot.r * 1.9, down: spot.r * 1.9 }); g.restore() } }
}
export const wordDot = (g, x, y, size) => { const o = { track: -.045 }, left = x - wide(g, 'blınkrun', size, o) / 2; face(g, size, o); return { x: left + g.measureText('bl').width + g.measureText('ı').width / 2 + size * .024, y: y - size * .637, r: size * .091 } }

export const code = (g, x, y, size, rows, { accent, alpha = 1, leading = 1.62, until = 1e9 }) => {
  face(g, size, { font: 'mono' }); const step = g.measureText('m').width; let n = 0
  rows.forEach((row, i) => row.split(/('[^']*'|"[^"]*")/).reduce((at, s) => { const shown = s.slice(0, Math.max(0, until - n)); n += s.length; write(g, shown, x + at * step, y + i * size * leading, size, { font: 'mono', weight: /^['"]/.test(s) ? 600 : 400, color: /^['"]/.test(s) ? accent : '#dfe5e6', alpha }); return at + s.length }, 0))
}
export const pane = (g, x, y, w, h, title) => { box(g, x, y, w, h, 26, '#0e1214'); g.strokeStyle = '#ffffff24'; g.lineWidth = 2; g.stroke(); for (let i = 0; i < 3; i++) disc(g, x + 38 + i * 28, y + 40, 8, '#ffffff30'); write(g, title, x + 134, y + 50, 28, { font: 'sans', color: MUTE }); g.fillStyle = '#ffffff17'; g.fillRect(x, y + 78, w, 2) }

export const SCENES = [], CUTS = []
export const scene = (from, to, draw) => SCENES.push({ from, to, draw })

// Three, two, one
export const countIn = eye => scene(0, B(0), (g, t) => {
  fill(g, '#000')
  const counts = [[0, '3', -1], [.26, '3', 1], [.5, '3', 0], [.78, '2', 0], [1.2, '1', -1], [1.62, '1', 0]], [at, digit, side] = counts.findLast(c => c[0] <= t), age = t - at
  const lit = part(t, 0, 1.75) * N, shut = inExpo(part(t, 1.55, B(0))), inner = lerp(400, 0, shut), pop = Math.exp(-age * 16)
  for (let i = 0; i < N; i++) {
    const a = i / N * TURN - TURN / 4, on = i < lit, near = on ? Math.exp((i - lit) * .07) : 0, r0 = inner + 14 * pop, r1 = r0 + (on ? 74 + 46 * hash(i) + 60 * near : 20) * (1 - shut * .9)
    g.strokeStyle = on ? EYES[eye].iris : '#39434a'; g.globalAlpha = on ? .55 + .45 * near : 1; g.lineWidth = 3; g.beginPath(); g.moveTo(W / 2 + Math.cos(a) * r0, H / 2 + Math.sin(a) * r0); g.lineTo(W / 2 + Math.cos(a) * r1, H / 2 + Math.sin(a) * r1); g.stroke()
  }
  g.globalAlpha = 1; g.save(); g.translate(W / 2 + side * 70 * pop, H / 2); g.scale(1 + .28 * pop - shut, 1 + .28 * pop - shut); write(g, digit, 0, 196, 560, { align: 'center', weight: 800 }); g.restore()
})

// The eye opens, says what this is, and becomes the dot of the name
const HERO = { x: 1360, y: 560, r: 700 }
const hero = (g, t, eye) => {
  fill(g, '#000')
  const pull = outExpo(part(t, B(0), B(0) + 1.25)), aside = inOut(part(t, B(2.2), B(3.6))), home = inOut(part(t, 6.93, 7.72)), k = kick(t) * (1 - home)
  const spot = wordDot(g, W / 2, 640, 400), x = lerp(lerp(W / 2, HERO.x, aside), spot.x, home), y = lerp(lerp(H / 2, HERO.y, aside), spot.y, home), r = lerp(lerp(lerp(5200, 1160, pull), HERO.r, aside), spot.r, home) * (1 + .012 * k)
  const own = blink(t, B(9.05), { close: .09, open: .22 })
  iris(g, eye, x, y, r, { turn: (t - B(0)) * .035 * (1 - home), pupil: 1 + .2 * k + .25 * aside * (1 - home), glint: aside * (1 - home) * .95 })
  if (own < 1) lids(g, own, { x, y, w: r * 1.5, up: r * 1.7, down: r * 1.7 })
  if (aside > 0 && home < 1) shade(g, 340, 1240, .92 * aside * (1 - home))
  const flash = 1 - part(t, B(0), B(0) + .3); if (flash > 0) { g.globalAlpha = flash ** 2; fill(g, '#fff'); g.globalAlpha = 1 }
}
export const opening = (eye, first, second, under) => {
  scene(B(0), 5.42, (g, t) => { hero(g, t, eye); lines(g, t, first.map((w, i) => [[w, B(3 + i)]]), 120, 400, 200) })
  scene(5.42, 8.93, (g, t) => {
    hero(g, t, eye); const gone = inCubic(part(t, 6.85, 7.08))
    if (gone < 1) { g.save(); g.globalAlpha = 1 - gone; g.translate(-160 * gone, 0); lines(g, t, second.map((w, i) => [[w, B([8.2, 9, 10][i])]]), 120, 400, 200); g.restore() }
    const letters = part(t, 7.2, 8.1); if (letters > 0) word(g, W / 2, 640, 400, { letters, dot: false })
    if (t > 7.72) { const near = 1 + .035 * inOut(part(t, 7.72, 9.6)); fill(g, '#000'); g.save(); g.translate(W / 2, H / 2); g.scale(near, near); g.translate(-W / 2, -H / 2); word(g, W / 2, 640, 400, { eye, letters, open: blink(t, B(14)) }); g.restore(); if (under) write(g, under, W / 2, 800, 52, { font: 'mono', align: 'center', color: EYES[eye].iris, alpha: part(t, 7.95, 8.2) }) }
  })
}

// Heavy and small: two discs, areas to scale
export const HEAVY = 640, SMALL = HEAVY * Math.sqrt(41 / 639)

// Fans are screaming, memory's gone
export const fans = (from, note) => scene(from, 14.48, (g, t) => {
  fill(g, INK); const u = Math.max(0, t - 12.58), spin = u * 5 + u * u * 7, blur = 7
  for (let i = 0; i < blur; i++) iris(g, 'grey', 1350, 540, 620, { turn: spin - i * (.012 + u * .02), alpha: 1 / (i + 1), pupil: 1.3 })
  g.save(); g.translate(1350, 540); g.globalAlpha = .55; for (let i = 0; i < 7; i++) { g.save(); g.rotate(spin * .7 + i * TURN / 7); const s = g.createLinearGradient(0, -90, 0, 200); s.addColorStop(0, '#000'); s.addColorStop(1, '#0000'); g.fillStyle = s; g.beginPath(); g.moveTo(90, 0); g.quadraticCurveTo(360, -150, 625, -40); g.quadraticCurveTo(560, 230, 110, 90); g.fill(); g.restore() } g.restore()
  const full = part(t, 12.8, 14.26) ** 1.5 * 1.08; g.fillStyle = WHITE
  for (let c = 0; c < 32; c++) for (let r = 0; r < 18; r++) { const at = (1 - (r + 1) / 18) * .72 + hash(c * 31 + r) * .28, k = clamp((full - at) * 14); if (k > 0) { const s = 60.6 * k; g.fillRect(c * 60 + 30 - s / 2, r * 60 + 30 - s / 2, s, s) } }
  g.globalCompositeOperation = 'difference'; lines(g, t, [[['Fans are', 12.6]], [['screaming,', 13.28]], [['memory’s', 13.86]], [['gone', 14.2]]], 120, 330, 190); if (note) write(g, note, 126, 990, 40, { font: 'sans', weight: 600, alpha: part(t, 13, 13.2) }); g.globalCompositeOperation = 'source-over'
})

// Why's it take so very long?
export const long = (team, count, note) => scene(14.48, 16.62, (g, t) => {
  fill(g, '#000'); race(g, 'grey', 1450, 430, 340, team, .1 + (t - 14.48) * .035, { count })
  write(g, note, 1450, 836, 32, { font: 'sans', color: MUTE, align: 'center' })
  lines(g, t, [[['Why’s it', 14.5], ['take', 15.14]], [['so very', 15.42]]], 120, 330, 190, { color: '#e4e9ea' })
  const o = Math.floor(1 + 26 * part(t, 16, 16.6) ** 1.4); sing(g, t, [[`l${'o'.repeat(o)}ng?`, 15.86]], 120, 330 + 2 * 186, 190, { color: '#e4e9ea' })
})

// One small file, and it is out the door
export const oneFile = (eye, { ring = false, note } = {}) => scene(16.62, 19.52, (g, t) => {
  fill(g, '#000'); const k = over(part(t, 16.62, 17)), r = lerp(HEAVY, SMALL, outExpo(part(t, 16.62, 17.05))), x = lerp(330, 380, k), away = part(t, 18.42, 18.8)
  if (t < 17.05) disc(g, x, 540, r, '#2a3236')
  iris(g, eye, x, 540, SMALL * outExpo(part(t, 16.72, 17.2)) * (1 + .02 * kick(t)), { turn: t * .05, glint: .9 })
  if (ring) { g.setLineDash([3, 13]); g.lineCap = 'round'; g.lineWidth = 4; g.strokeStyle = GREY; g.globalAlpha = part(t, 17, 17.3) * (1 - away); g.beginPath(); g.arc(x, 540, HEAVY + away * 90, 0, TURN); g.stroke(); g.setLineDash([]); g.globalAlpha = 1 }
  lines(g, t, [[['One small', 16.62], ['file,', 17.3]], [['nothing', 18.44], ['more', 18.84]]], 640, 520, 190)
  write(g, 'blinkrun', x, 540 + SMALL + 66, 38, { font: 'mono', weight: 600, align: 'center', alpha: part(t, 17.3, 17.5) }); write(g, '41 MB', x, 540 + SMALL + 116, 38, { font: 'mono', align: 'center', color: EYES[eye].iris, alpha: part(t, 17.3, 17.5) })
  if (note) write(g, note, 648, 800, 46, { font: 'sans', weight: 600, color: EYES[eye].iris, alpha: part(t, 18.5, 18.8) })
})
export const download = eye => scene(19.52, 23.05, (g, t) => {
  fill(g, '#000'); const k = part(t, 19.6, 21.5), done = k < 1 ? 1 - (1 - k) ** 1.7 : 1, back = inOut(part(t, 21.55, 22.3)) * 60, out = inExpo(part(t, 22.3, 22.72)) * 2300, x = 120 - back + out
  write(g, '$', 120, 300, 36, { font: 'mono', color: EYES[eye].iris, alpha: 1 - part(t, 22.3, 22.6) }); write(g, INSTALL.slice(0, Math.floor(part(t, 19.4, 20) * INSTALL.length)), 160, 300, 36, { font: 'mono', color: '#dfe5e6', alpha: 1 - part(t, 22.3, 22.6) })
  if (out < 1) box(g, 120, 400, 1680, 220, 30, '#12191c')
  if (out > 0) for (let i = 0; i < 16; i++) { const y = 405 + i * 14, l = out * (.3 + .7 * hash(i)); const s = g.createLinearGradient(x - l, 0, x, 0); s.addColorStop(0, EYES[eye].iris + '00'); s.addColorStop(1, EYES[eye].iris); g.fillStyle = s; g.fillRect(x - l, y, l + 40, 5) }
  box(g, x, 400, Math.max(60, 1680 * done - back * .6), 220, 30, EYES[eye].iris)
  g.save(); g.beginPath(); g.rect(x, 400, Math.max(60, 1680 * done - back * .6), 220); g.clip(); write(g, `${Math.max(1, Math.round(12 * done))} MB`, x + 50, 565, 160, { color: '#04080a' }); g.restore()
  g.save(); g.translate(out * .8, 0); lines(g, t, [[['Twelve', 19.55], ['meg', 20.48], ['download,', 20.94]], [['out', 21.6], ['the', 22.36], ['door', 22.6]]], 120, 800, 158); g.restore()
})
const FLICKER = [[23.18, .1], [23.58, .2], [23.8, .34]]
export const flutter = eye => scene(23.05, B(48), (g, t) => {
  fill(g, '#000'); const open = Math.max(0, ...FLICKER.map(([at, top]) => t < at ? 0 : top * Math.sin(Math.PI * part(t, at, at + .21) ** .6)))
  if (open > .003) { iris(g, eye, W / 2, H * .54, 900, { pupil: 1.2, turn: t * .1, glint: .8 }); lids(g, open) }
})

// Blink! Run!
export const shout = (from, cut, to, eye, zoom) => {
  scene(from, cut, (g, t) => { const u = t - from, k = outExpo(part(t, from, from + .5)); fill(g, '#000'); iris(g, eye, W / 2, H / 2, lerp(zoom, 1240, k), { turn: u * .12, pupil: 1.5 + .3 * kick(t) }); g.globalAlpha = .28; fill(g, '#000'); g.globalAlpha = 1; g.save(); g.translate(W / 2, H / 2); const s = lerp(1.5, 1, k) + .02 * u; g.scale(s, s); write(g, 'Blink!', 0, 200, 580, { align: 'center', weight: 800 }); g.restore() })
  scene(cut, to, (g, t) => {
    const c = EYES[eye], u = t - cut, k = outExpo(part(t, cut, cut + .45)); fill(g, c.iris)
    for (let i = 0; i < 26; i++) { const w = 500 + 900 * hash(i * 3), v = 3800 + 3600 * hash(i + 9), x = (hash(i * 7) * 3400 + u * v) % 3400 - 1000; g.globalAlpha = .16 + .3 * hash(i + 2); g.fillStyle = c.deep; g.fillRect(x, 30 + i * 41, w, 4 + 9 * hash(i + 4)) } g.globalAlpha = 1
    const x = lerp(-900, 960, k) + u * 60, lean = -.2 * (1 - .45 * k); g.save(); g.translate(x, 820); g.transform(1, 0, lean, 1, 0, 0)
    for (let i = 5; i >= 0; i--) write(g, 'Run!', -i * (30 + 260 * (1 - k)), 0, 800, { align: 'center', weight: 800, color: i ? c.deep : '#04080a', alpha: i ? .12 + .02 * (5 - i) : 1 }); g.restore()
  })
}
export const already = (eye, team, count, note) => scene(B(51), 26.92, (g, t) => {
  fill(g, '#000'); const k = part(t, B(51), 26.24), done = race(g, eye, 560, 540, 470 * (1 + .01 * kick(t)), team, outCubic(k), { count }), ring = part(t, 26.24, 26.8)
  if (ring > 0 && ring < 1) { g.globalAlpha = (1 - ring) ** 2; g.strokeStyle = EYES[eye].iris; g.lineWidth = 14 * (1 - ring) + 2; g.beginPath(); g.arc(560, 540, 470 + 260 * outCubic(ring), 0, TURN); g.stroke(); g.globalAlpha = 1 }
  lines(g, t, [[['Already', 25.5]], [['done', 26.24]]], 1120, 530, 192)
  if (done >= N) write(g, note, 1126, 806, 44, { font: 'sans', weight: 600, color: EYES[eye].iris })
})
export const oldTests = (eye, title, rows) => scene(26.92, 28.72, (g, t) => {
  fill(g, EYES[eye].field); const k = outExpo(part(t, 26.92, 27.4)); g.save(); g.translate(lerp(700, 0, k) - (t - 26.92) * 22, 0); pane(g, 800, 130, 1400, 830, title); code(g, 850, 268, 33, rows, { accent: EYES[eye].iris }); g.restore()
  lines(g, t, [[['Same', 26.94]], [['old', 27.74]], [['tests,', 28.2]]], 120, 400, 210)
})
export const tunnel = eye => scene(28.72, 30.6, (g, t) => {
  fill(g, '#000'); const u = t - 28.72, go = u * 1.15 + u * u * .75
  for (let i = 0; i < 6; i++) iris(g, eye, W / 2, H / 2, 2760 * .42 ** (i + 1 - go % 1), { turn: (Math.floor(go) + i) * 1.3 + u * .15, pupil: 0 })
  const hole = g.createRadialGradient(W / 2, H / 2, 20, W / 2, H / 2, 360); hole.addColorStop(0, '#000'); hole.addColorStop(1, '#0000'); disc(g, W / 2, H / 2, 360, hole); g.globalAlpha = .34; fill(g, '#000'); g.globalAlpha = 1
  sing(g, t, [['a', 28.8], ['brand', 29.14], ['new', 29.58]], W / 2, 470, 230, { align: 'center' })
  const k = outExpo(part(t, 29.9, 30.25)); if (k > 0) { g.save(); g.translate(lerp(-1500, W / 2, k) + (t - 29.9) * 60, 820); g.transform(1, 0, -.18, 1, 0, 0); for (let i = 6; i >= 0; i--) write(g, 'speed', -i * (24 + 300 * (1 - k)), 0, 420, { align: 'center', weight: 800, color: i ? EYES[eye].iris : WHITE, alpha: i ? .16 : 1 }); g.restore() }
})

// Just one binary's all you need: many processes become one
export const CORE = { x: 1380, y: 540 }
export const oneBinary = (eye, { parts, talk, size = 36, rings, centre, note }) => scene(B(70), B(80), (g, t) => {
  fill(g, '#000'); const pullIn = inExpo(part(t, 34.75, B(72))), c = EYES[eye], { x, y } = CORE
  if (t < B(72)) {
    g.save(); g.translate(x, y); g.scale(1.12, 1.12); const at = i => [parts[i][1] * (1 - pullIn), parts[i][2] * (1 - pullIn)]
    for (const [a, b] of talk) { const [ax, ay] = at(a), [bx, by] = at(b); g.strokeStyle = '#56636a'; g.lineWidth = 3; g.beginPath(); g.moveTo(ax, ay); g.lineTo(bx, by); g.stroke(); for (let i = 0; i < 2; i++) { const k = (t * 1.6 + a * .3 + i * .5) % 1, q = i ? 1 - k : k; disc(g, lerp(ax, bx, q), lerp(ay, by, q), 8, WHITE) } }
    parts.forEach(([name, , , r], i) => { const [px, py] = at(i), k = over(part(t, B(70) + i * .03, B(70) + .25 + i * .03)) * (1 - pullIn * .7); disc(g, px, py, r * k, '#2a3236'); if (k > .5) write(g, name, px, py + size / 3, size, { font: 'sans', weight: 600, align: 'center', color: '#cfd6d8', alpha: 1 - pullIn }) }); g.restore()
  } else {
    const shut = inExpo(part(t, 37.75, 38.42)), sizes = [[440, .16], [335, .26], [233, .5]]
    sizes.forEach(([r, alpha], i) => { const k = over(part(t, B(72) + (2 - i) * .16, B(72) + .5 + (2 - i) * .16)); g.globalAlpha = alpha; disc(g, x, y, r * k * (1 - shut), c.iris); g.globalAlpha = 1 })
    disc(g, x, y, 129 * (1 - shut), '#000'); const say = i => part(t, B(72) + .35 + i * .16, B(72) + .6 + i * .16) * (1 - part(t, 37.75, 38.05)), o = { font: 'sans', weight: 600, align: 'center' }
    write(g, centre, x, y + 13, 40, { ...o, alpha: say(0) }); write(g, rings[2], x, y - 166, 40, { ...o, color: '#000', alpha: say(1) }); write(g, rings[1], x, y - 270, 40, { ...o, alpha: say(2) }); write(g, rings[0], x, y - 374, 40, { ...o, alpha: say(3) })
    iris(g, eye, x, y, SMALL * outExpo(part(t, 38.3, 38.7)), { glint: .9, turn: t * .05 })
  }
  lines(g, t, [[['Just one', 34.18]], [['binary’s', 34.94]], [['all you', 36.74]], [['need', 38.4]]], 120, 330, 200)
  write(g, note, 126, 1000, 34, { font: 'sans', color: MUTE, alpha: part(t, 35.9, 36.2) * (1 - part(t, 37.8, 38.1)) })
})

// The song holds its breath; what was measured
export const breath = (eye, [one, two], note) => scene(B(80), 41.62, (g, t) => {
  fill(g, '#000'); const k = inOut(part(t, B(80), B(83))), dive = inExpo(part(t, 39.9, 41.62)), x = lerp(CORE.x, W / 2, dive), r = lerp(lerp(SMALL, 430, k), 7200, dive)
  iris(g, eye, x, 540, r, { turn: t * .05, pupil: 1 + .35 * k, glint: .9 * (1 - part(t, 40.6, 41.2)) }); const gone = 1 - part(t, 41, 41.35)
  g.globalAlpha = gone; shade(g, 500, 1300, .9 * dive); lines(g, t, [[[one, 38.95]], [[two, 39.2]]], 120, 470, 96); write(g, note, 124, 650, 42, { font: 'sans', color: '#c3ced2', alpha: part(t, 39.7, 39.95) }); g.globalAlpha = 1
})

// Less, less, same, same. Grey becomes colour in a blink
export const less = (from, at, to, eye, words, them, us, big, small, what, who) => scene(from, to, (g, t) => {
  const c = EYES[eye], after = t >= at, k = outExpo(part(t, words[0][1] + .1, words[0][1] + .7)), full = 1680, w = full * small / big; fill(g, after ? c.iris : INK)
  sing(g, t, words, 120, 330, 230, { color: after ? '#04080a' : '#e4e9ea' })
  if (!after) { box(g, 120, 470, full * k, 330, 26, '#39444a'); write(g, them, 160, 700, 190, { color: '#e4e9ea', alpha: part(k, .3, .6) }); write(g, `${what}, ${who}`, 126, 890, 42, { font: 'sans', color: MUTE, alpha: part(k, .3, .6) }) }
  else { g.strokeStyle = '#04080a55'; g.lineWidth = 4; g.setLineDash([4, 14]); g.lineCap = 'round'; g.beginPath(); g.roundRect(120, 470, full, 330, 26); g.stroke(); g.setLineDash([]); box(g, 120, 470, lerp(full, w, outExpo(part(t, at + .02, at + .4))), 330, 26, '#04080a'); write(g, us, 120 + w + 50, 725, 260, { color: '#04080a', alpha: part(t, at + .1, at + .25) }); write(g, `${what}, blinkrun`, 126, 890, 42, { font: 'sans', weight: 600, color: '#04080a' }) }
})
export const sameCode = (eye, title, rows, prompt) => scene(47.33, B(102), (g, t) => {
  const run = t >= 48.44; fill(g, run ? '#000' : EYES[eye].field)
  if (!run) { const k = outExpo(part(t, 47.33, 47.7)); g.save(); g.translate(lerp(500, 0, k), 0); pane(g, 800, 130, 1400, 830, title); code(g, 850, 268, 33, rows, { accent: EYES[eye].iris }); g.restore(); lines(g, t, [[['Same', 47.36]], [['code', 47.88]]], 120, 500, 210); return }
  const k = outExpo(part(t, 48.44, 48.6)); g.save(); g.translate(W / 2, H / 2); g.scale(lerp(1.12, 1, k), lerp(1.12, 1, k)); const end = prompt(g); if (t < 48.8) box(g, end, -62, 62, 134, 4, EYES[eye].iris); g.restore()
})

// Blink, run, and the beat is back
export const joined = eye => scene(51.18, B(108), (g, t) => { fill(g, '#000'); word(g, W / 2, 640, 400, { eye, left: outExpo(part(t, 51.18, 51.42)), right: outExpo(part(t, 51.5, 51.68)), dot: t > 51.22, open: outCubic(part(t, 51.22, 51.4)) }) })
export const beatBack = (eyes, line) => scene(B(108), B(112), (g, t) => {
  const n = Math.floor((t - B(108)) / BEAT + 1e-6), eye = eyes[n], u = t - B(108 + n); fill(g, '#000')
  iris(g, eye, W / 2 + [0, -260, 260, 0][n], H / 2, [1500, 1250, 1250, 1050][n] * (1 + .1 * Math.exp(-u * 7)), { turn: n * 1.7 + u * .25, pupil: 1.5 + .5 * kick(t) }); g.globalAlpha = .34; fill(g, '#000'); g.globalAlpha = 1
  word(g, W / 2, 640, 400, { eye, open: outCubic(part(u, 0, .2)) }); write(g, line, W / 2, 800, 62, { font: 'sans', weight: 600, align: 'center' })
})
const HOME = { x: 1480, y: 470, r: 560 }
export const home = (eye, [one, two], note) => scene(B(116), B(123), (g, t) => {
  fill(g, '#000'); const u = t - B(116), { x, y, r } = HOME, k = outExpo(part(u, 0, .6)); iris(g, eye, x, y, r * lerp(1.6, 1, k) * (1 + .012 * kick(t)), { turn: .3 + u * .04, pupil: 1.2 + .22 * kick(t), glint: .95 }); shade(g, 480, 1420, .94)
  const own = blink(t, B(120)); if (own < 1) lids(g, own, { x, y, w: r * 1.5, up: r * 1.7, down: r * 1.7 })
  lines(g, t, [[[one, B(116)]], [[two, B(117)]]], 120, 330, 170); write(g, note, 126, 580, 42, { font: 'sans', color: '#d6dddf', alpha: part(t, B(118), B(118.6)) })
  const s = part(t, B(117), B(117.6)); if (s > 0) { g.globalAlpha = s; box(g, 120, 700, 1680, 130, 24, '#10171a'); g.strokeStyle = '#ffffff30'; g.lineWidth = 2; g.stroke(); g.globalAlpha = 1; write(g, INSTALL.slice(0, Math.floor(part(t, B(117.3), B(119)) * INSTALL.length)), 164, 779, 39, { font: 'mono', weight: 600 }) }
  write(g, ADDRESS, 124, 940, 46, { font: 'sans', weight: 600, color: EYES[eye].iris, alpha: part(t, B(119), B(119.6)) })
})
export const ending = eye => scene(B(123), 99, (g, t) => {
  fill(g, '#000'); word(g, W / 2, 600, 400, { eye, open: t < B(123) + .02 ? 0 : t < 59.2 ? outCubic(part(t, B(123), B(123) + .22)) : blink(t, 59.42, { close: .1, open: .2 }) })
  write(g, ADDRESS, W / 2, 780, 58, { font: 'sans', weight: 600, align: 'center', color: EYES[eye].iris })
  write(g, 'Playwright is a trademark of Microsoft; Chromium and Android are trademarks of Google. blinkrun is independent of both.', W / 2, 1000, 26, { font: 'sans', align: 'center', color: '#7f8a8f' })
})

// The blinks that hide a cut
CUTS.push([5.42, { close: .1, hold: .1, open: .28 }], [30.68, { close: .1, hold: .02, open: .3 }], [43.24, {}], [45.08, {}], [46.7, { close: .08, open: .16 }], [47.04, { close: .08, open: .16 }])

export const draw = (g, t) => {
  g.save(); g.save(); now(t).draw(g, t); g.restore()
  for (const [at, o] of CUTS) { const open = blink(t, at, o); if (open < 1) lids(g, open) }
  g.restore()
}
// Grain keeps the dark gradients from banding.
export const grain = (g, frame) => { g.save(); g.globalAlpha = .5; g.fillStyle = g.createPattern(pictures.grain, 'repeat'); g.translate(-Math.floor(hash(frame) * 512), -Math.floor(hash(frame + .5) * 512)); g.fillRect(0, 0, W + 512, H + 512); g.restore() }
// One frame. With `samples` it is the average of that many moments while the shutter is open, twice as many when much moves and one when nothing does: motion blur.
const now = t => SCENES.findLast(s => t >= s.from - 1e-6) ?? SCENES[0]
let moment, small; const moves = (a, b) => {
  small ??= sheet(192, 108).getContext('2d', { alpha: false, willReadFrequently: true })
  const [p, q] = [a, b].map(t => { small.save(); small.scale(.1, .1); draw(small, t); small.restore(); return small.getImageData(0, 0, 192, 108).data }); let sum = 0
  for (let i = 0; i < p.length; i++) sum += Math.abs(p[i] - q[i]); return sum / p.length
}
export const expose = (g, frame, samples = 1) => {
  const t = film.at(frame / FPS), { from, to } = now(t), at = k => clamp(t + (k - .25) * .5 / FPS, from, to - 1e-4), change = samples < 2 ? 0 : moves(at(0), at(.75)); if (change > 2.5) samples *= 2
  if (change < .25) draw(g, t)
  else { moment ??= sheet(W, H).getContext('2d', { alpha: false }); for (let i = 0; i < samples; i++) { draw(moment, at(i / samples)); g.globalAlpha = 1 / (i + 1); g.drawImage(moment.canvas, 0, 0) } g.globalAlpha = 1 }
  grain(g, frame)
}
