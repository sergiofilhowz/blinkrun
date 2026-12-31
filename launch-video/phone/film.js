// "Lose the Phone": to test an app, an emulator starts a whole phone. The film takes that phone apart until the app is left.
// pose(t) puts everything where it is at second t of the song and depends on nothing else. The seconds were read off the voice and the drums of the song, one by one.
import { box, camera, caption, cast, clamp, COLOR, cut, flipClock, floorLight, group, hash, inCubic, inOut, keys, knock, lerp, light, matte, metal, outCubic, outExpo, part, plate, print, scene, smooth, spring, THREE, TURN, W, H, WALL, wave } from './stage.js'

export const LENGTH = 52.6
const show = (thing, on) => { thing.visible = on; return on }

// ---- The phone and what is in it, from the glass to the kernel
const PW = 2.05, PH = 4.3, R = .34, SEP = 1.18
const GREY = ['#d9dedf', '#b9c1c3', '#99a3a6', '#7a8588', '#5b666a', '#3b4448']
const glass = () => { const g = group(), frame = plate(PW, PH, .16, R, metal('#c4cbcd'), { hole: .07 }), pane = plate(PW - .15, PH - .15, .08, R - .06, matte('#101416', { roughness: .16, clearcoat: 1, clearcoatRoughness: .04, envMapIntensity: 1 })); g.add(frame, pane); g.pane = pane; return g }
const launcher = () => {
  const g = group(plate(PW, PH, .13, R, matte(GREY[0]))), tile = matte(GREY[2]), tile2 = matte('#eef2f2'), tile3 = matte(GREY[4]); g.icons = []
  for (let y = 0; y < 5; y++) for (let x = 0; x < 4; x++) { const m = plate(.34, .34, .09, .1, [tile, tile2, tile3, tile][Math.floor(hash(x * 7 + y * 13) * 4)], { bevel: .02 }); m.home = [(x - 1.5) * .44, 1.45 - y * .5, .1]; m.position.set(...m.home); g.icons.push(m); g.add(m) }
  for (let x = 0; x < 4; x++) { const m = plate(.34, .34, .09, .1, x % 2 ? tile : tile3, { bevel: .02 }); m.home = [(x - 1.5) * .44, -1.72, .1]; m.position.set(...m.home); g.icons.push(m); g.add(m) } return g
}
const services = () => { const g = group(plate(PW, PH, .13, R, matte(GREY[1]))), a = metal(GREY[3]), b = matte('#eef2f2'); for (let y = 0; y < 7; y++) for (let x = 0; x < 3; x++) { const h = .08 + .16 * hash(x * 3 + y * 5), m = cast(new THREE.Mesh(new THREE.CylinderGeometry(.2, .2, h, 36), hash(x + y * 9) > .72 ? b : a)); m.rotation.x = Math.PI / 2; m.position.set((x - 1) * .56, 1.62 - y * .54, .06 + h / 2); g.add(m) } return g }
const server = () => { const g = group(plate(PW, PH, .13, R, matte(GREY[4]))), a = metal(GREY[2]), lamp = new THREE.MeshBasicMaterial({ color: '#dfe6e6' }); g.blades = []; for (let i = 0; i < 13; i++) { const m = group(box(1.72, .19, .26, .03, a)), l = new THREE.Mesh(new THREE.CircleGeometry(.032, 16), lamp); l.position.set(.72 - .1 * (i % 3), 0, .134); m.add(l); m.home = 1.74 - i * .29; m.position.set(0, m.home, .17); g.blades.push(m); g.add(m) } return g }
const gpu = () => {
  const g = group(plate(PW, PH, .13, R, matte(GREY[2]))), ring = cast(new THREE.Mesh(new THREE.TorusGeometry(.74, .07, 16, 64), metal(GREY[5]))), fan = group(cast(new THREE.Mesh(new THREE.CylinderGeometry(.2, .2, .16, 32).rotateX(Math.PI / 2), matte(GREY[5])))), wing = matte(GREY[0])
  for (let i = 0; i < 9; i++) { const m = box(.56, .2, .025, .01, wing), h = group(m); m.position.x = .42; m.rotation.x = .6; h.rotation.z = i / 9 * TURN; fan.add(h) } const y = .85; ring.position.set(0, y, .16); fan.position.set(0, y, .16); g.add(ring, fan); g.fan = fan
  const fin = metal('#e4e9ea'); for (let i = 0; i < 12; i++) { const m = box(.055, 1.55, .24, .02, fin); m.position.set((i - 5.5) * .14, -1.12, .17); g.add(m) } return g
}
const kernel = () => { const g = group(plate(PW, PH, .5, R, metal(GREY[5], { roughness: .46 }), { bevel: .05 })), rib = metal(GREY[4]); for (let i = 0; i < 6; i++) { const m = plate(1.6 - i * .26, 3.8 - i * .62, .06, .24 - i * .03, i % 2 ? rib : metal(GREY[5])); m.position.z = .26 + i * .035; g.add(m) } return g }
const greenish = o => matte(COLOR.iris, { roughness: .28, clearcoat: .8, clearcoatRoughness: .12, envMapIntensity: .8, emissive: o?.color ?? COLOR.iris, emissiveIntensity: .16, ...o })
const appPlate = () => { // The app: a thin green plate with a test on its face
  const skin = greenish(), g = group(plate(PW, PH, .1, R, skin)), ink = matte(COLOR.deep), pale = matte('#dff8e6', { emissive: '#dff8e6', emissiveIntensity: .16 }); g.skin = [skin, pale]; const bar = (w, h, x, y, m) => { const b = plate(w, h, .05, h / 2.2, m, { bevel: .012 }); b.position.set(x, y, .06); g.add(b); return b }
  bar(.9, .2, -.32, 1.62, ink); for (let i = 0; i < 4; i++) { bar(1.56, .56, 0, .95 - i * .74, pale); bar(.72, .1, -.1, .95 - i * .74 + .08, ink); bar(.46, .08, -.23, .95 - i * .74 - .1, ink) } g.ticks = []; for (let i = 0; i < 4; i++) { const d = cast(new THREE.Mesh(new THREE.CylinderGeometry(.13, .13, .05, 32).rotateX(Math.PI / 2), ink)); d.position.set(.52, .95 - i * .74, .1); g.ticks.push(d); g.add(d) } return g
}

// A phone in one piece, seen from outside: grey for the emulator's, green for blinkrun's
const phone = (h, body, face, d = .34) => { const w = h * PW / PH, g = group(plate(w, h, d, h * .08, body, { bevel: .04 })), f = plate(w * .92, h * .955, .05, h * .066, face, { bevel: .012 }); f.position.z = d / 2; g.add(f); return g }
const slate = () => matte('#14181a', { roughness: .2, clearcoat: 1, clearcoatRoughness: .06, envMapIntensity: 1 }), steel = () => metal('#b9c1c3')

// ---- Words. On the wall they come up when they are sung; captions are flat on the picture and carry the facts.
const words = [], LEFT = -7.9, LINE = 7.3, BIG = 1.75
const wall = (from, to, text, X = 0, { size = BIG, x = LEFT, y = LINE, quick = .22, ...o } = {}) => { const m = print(text, size, o); m.position.set(X + x, y, WALL + .02); m.visible = false; scene.add(m); words.push({ from, to, quick, m }); return m }
const pen = caption.getContext('2d')
const note = (t, from, to, rows, { x = 96, y = 984, size = 34, color = '#2f383b', align = 'left', lead = 1.42 } = {}) => {
  const a = smooth(part(t, from, from + .18)) * (1 - smooth(part(t, to - .14, to))); if (a <= 0) return; pen.textAlign = align; pen.fillStyle = color
  rows.forEach((row, i) => { const [text, o = {}] = Array.isArray(row) ? row : [row]; pen.globalAlpha = a * (o.alpha ?? 1); pen.font = `${o.weight ?? 400} ${o.size ?? size}px "${o.mono ? 'Geist Mono' : 'Funnel Sans'}"`; if (o.color) pen.fillStyle = o.color; pen.fillText(text, x, y + (i - rows.length + 1) * size * lead + (o.dy ?? 0)); pen.fillStyle = color }); pen.globalAlpha = 1
}

// Where each scene stands along the wall
const X = { clock: 26, fall: 52, night: 84, scale: 112, key: 136, name: 160 }

// ---- 1. The phone opens, and its parts go
const CALL = [10.9, 11.65, 12.9, 14.38, 15.9], GONE = [11.4, 12.39, 13.87, 15.4, 16.38]
const A = group(), stack = group(), [front, home, app, serv, core, gfx, kern] = [glass(), launcher(), appPlate(), services(), server(), gpu(), kernel()], layers = [front, home, app, serv, core, gfx, kern], parts = [home, serv, core, gfx, kern]; A.add(stack); scene.add(A); stack.add(...layers)
const mine = print('Your app', .3, { font: 'sans', weight: 600, align: 'center', color: COLOR.deep }); A.add(mine)
const bootDots = [0, 1, 2].map(i => { const d = new THREE.Mesh(new THREE.CircleGeometry(.075, 32), new THREE.MeshBasicMaterial({ color: '#d5dddf' })); d.position.set((i - 1) * .3, .25, .05); front.add(d); return d }), bootText = print('Still booting', .2, { font: 'sans', weight: 600, align: 'center', color: '#d5dddf', light: true }); bootText.position.set(0, -.25, .05); front.add(bootText)
const bootClock = flipClock(3, { colon: 1 }); A.add(bootClock); const BOOT = Array.from({ length: 65 }, (_, s) => [.3 + (s / 64) ** .9 * 5.1, `${Math.floor(s / 60)}${String(s % 60).padStart(2, '0')}`])
const hatch = new THREE.Mesh(new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: '#07090a', polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 })); hatch.position.y = .012; A.add(hatch)
wall(2.74, 3.86, 'A whole big phone'); wall(3.86, 4.6, 'for one small test'); wall(4.6, 5.56, 'Sixty-four seconds,'); wall(5.56, 6.54, 'it’s not up yet'); wall(6.54, 7.6, 'Five gigs of memory'); wall(7.6, 8.84, 'just to begin'); wall(8.84, 9.6, 'Take out the parts'); wall(9.6, 10.86, 'and let my app in')
;['Launcher?', 'Play services?', 'System server?', 'G-P-U?', 'Kernel?'].forEach((name, i) => { const a = wall(CALL[i] - .02, (CALL[i + 1] ?? 16.62), name), b = wall(GONE[i], (CALL[i + 1] ?? 16.62), 'Gone!', 0, { x: LEFT + a.wide + .7, color: COLOR.deep, quick: .1, weight: 800 }); a.gone = GONE[i] })
wall(16.62, 17.24, 'What’s left?'); wall(17.38, 18.27, 'Just my app', 0, { quick: .3 })

// What each part does when it goes: u is the time since its "Gone!"
const leave = [
  (g, u) => { g.position.y += u * 13 - 2 * u * u; g.rotation.x = -u * 1.6; g.icons.forEach((m, i) => { const [x, y, z] = m.home, s = hash(i * 5) - .5, r = hash(i * 9) - .5; m.position.set(x + (x * 2.6 + s * 5) * u, y - (u * 13 - 2 * u * u) + (4 + 5 * hash(i * 3)) * u - 9 * u * u, z + (2.5 + 6 * hash(i * 7)) * u); m.rotation.set(s * 14 * u, r * 14 * u, s * 9 * u) }) },
  (g, u) => { g.position.x -= 3.5 * u; g.position.y += 5 * u - 5 * u * u; g.position.z += 26 * u * u + 7 * u; g.rotation.set(-u * 3, u * 1.2, u * 2.4) },
  (g, u) => { g.blades.forEach((m, i) => { const k = Math.max(0, u - i * .016), d = i % 2 ? 1 : -1; m.position.x = d * (30 * k + 24 * k * k); m.rotation.y = d * k * 2 }); const v = Math.max(0, u - .1); g.position.y -= 14 * v * v; g.rotation.x = v * 1.5 },
  (g, u) => { g.rotation.set(-1.45 * smooth(u / .16), 0, -u * 26); g.position.y += 1.2 * u + 9 * u * u; g.position.x += 26 * u * u; g.position.z -= 12 * u * u },
  (g, u) => { g.position.y -= 3 * u + 34 * u * u }
]
const poseA = t => {
  // The phone is shut at first and opens at "A whole big phone", a layer at a time
  const open = i => spring(t - 2.92 - .05 * Math.abs(i - 3), 1.3, 5.4), shut = [.3, .17, .06, -.05, -.17, -.29, -.62], only = inOut(part(t, 16.62, 17.3))
  stack.position.set(lerp(.35, 2.1, only), 3.02, lerp(0, 1.2, only)); stack.rotation.set(0, lerp(-.42, -1.03, inOut(part(t, 2.3, 4.1))) - .018 * Math.max(0, t - 4) + only * (.35 + (t - 16.6) * .22), [2.03, 2.28, 6.15].reduce((s, at) => s + .035 * knock(t - at, 9) * Math.sin((t - at) * 44), 0))
  const fat = spring(t - 6.58, 1.6, 6) * .35 + spring(t - 6.9, 1.6, 6) * .3 + spring(t - 7.1, 1.6, 6) * .35 - inOut(part(t, 8.8, 9.3)), begged = [9.8, 9.95, 10.13, 10.44].reduce((s, at) => s + knock(t - at, 7) * Math.sin((t - at) * 34), 0)
  layers.forEach((g, i) => {
    const k = open(i), swell = g === app ? 0 : fat; g.position.set(0, k * .07 * Math.sin(t * 1.7 + i * .9), lerp(shut[i], (2.6 - i) * SEP, k)); g.rotation.set(0, 0, 0); g.scale.set(1 + swell * .07, 1 + swell * .07, 1 + swell * (i ? 1.5 : .6)); g.visible = true
    const n = parts.indexOf(g); if (n >= 0) { const u = t - GONE[n], c = t - CALL[n]; if (c > 0 && u < 0) { g.position.y += .32 * spring(c, 2.2, 9); g.rotation.z = .035 * Math.sin(c * 30) * smooth(c / .1) } else if (u >= 0) { g.position.y += .32; leave[n](g, u); g.visible = u < (n === 4 ? .75 : 1) } }
  })
  if (t < GONE[0]) home.icons.forEach(m => { m.position.set(...m.home); m.rotation.set(0, 0, 0) }); if (t < GONE[2]) core.blades.forEach(m => { m.position.x = 0; m.rotation.y = 0 })
  app.position.y += .55 * begged; app.position.z = lerp(app.position.z, 0, only); app.rotation.z = .06 * begged; { const u = Math.max(0, t - 16.64); front.rotation.x = 1.9 * u * u * 5; front.position.z += 16 * u * u; front.position.y -= 9 * u * u; if (u > .75) front.visible = false }
  { stack.updateMatrixWorld(true); mine.position.setFromMatrixPosition(app.matrixWorld); mine.position.y += PH / 2 + .16; mine.show(outExpo(part(t, 4.34, 4.6)) * (t < 16.9), 1 - part(t, 16.6, 16.85)) }
  bootDots.forEach((d, i) => d.scale.setScalar(.75 + .45 * Math.max(0, Math.sin(t * 7 - i * .9)))); gfx.fan.rotation.z = -t * 9
  // The hatch under the kernel: open for its fall
  { const w = outExpo(part(t, 16.2, 16.36)) * (1 - inOut(part(t, 16.78, 16.98))), k = kern.position; hatch.visible = w > .01; hatch.scale.set(2.9 * w, 1, 1.5); hatch.rotation.y = stack.rotation.y; const v = new THREE.Vector3(0, 0, (2.6 - 6) * SEP).applyEuler(stack.rotation).add(stack.position); hatch.position.set(v.x, .012, v.z) }
  bootClock.position.set(-4.55, bootClock.high * .68, 2.2); bootClock.rotation.y = .34; bootClock.scale.setScalar(.68); bootClock.position.x -= 9 * inCubic(part(t, 8.75, 9.3)); bootClock.visible = t < 9.3; if (bootClock.visible) bootClock.set(t, BOOT, .055)
}

// ---- 2. Lose the phone, keep the Android
const HITS = [18.76, 19.42, 19.93], SIDE = [1, -1, 1], lost = HITS.map(() => phone(PH * .96, steel(), slate())), KEEP = [20.35, 20.72, 21.1], SNAP = 21.88; scene.add(...lost)
const real = [['Skia', '#2f9a5b'], ['Framework', '#1f7a45'], ['Runtime', '#17693a']].map(([name, c], i) => { const g = plate(PW, PH, .16, R, matte(c, { clearcoat: .6, clearcoatRoughness: .2 })); g.tag = print(name, .3, { font: 'sans', weight: 600, align: 'center' }); stack.add(g); scene.add(g.tag); return g })
wall(18.27, 20.32, 'Lose the phone!', 0, { weight: 800, size: 2.1, quick: .16 }); wall(20.32, 22.05, 'Keep the Android!', 0, { weight: 800, size: 2.1, quick: .16 })
const poseB = t => {
  layers.forEach(g => { g.visible = g === app }); hatch.visible = bootClock.visible = mine.visible = false; const slap = TURN * HITS.reduce((s, at, i) => s + SIDE[i] * inOut(part(t, at - .24, at + .2)), 0), lunge = HITS.reduce((s, at, i) => s + SIDE[i] * 1.35 * Math.sin(Math.PI * part(t, at - .2, at + .24)), 0), jump = Math.max(0, Math.sin(Math.PI * part(t, 18.27, 18.72))) * .5
  stack.position.set(lerp(2.1, .6, inOut(part(t, 18.3, 20.2))) + lunge, 3.02 + jump - .45 * knock(t - 18.72, 6) * Math.sin((t - 18.72) * 18), 1.2); stack.rotation.set(0, lerp(-.68, -.98, smooth(part(t, 18.2, 20.2))) - slap + .5 * inOut(part(t, 21.7, 22.2)), 0); app.position.set(0, 0, 0); app.rotation.set(0, 0, 0); app.scale.setScalar(1)
  lost.forEach((g, i) => { const u = t - HITS[i], s = SIDE[i], drop = i ? .46 : .6, down = 1 - outCubic(part(u, -drop, -.2)); g.visible = u > -drop && u < 1; g.position.set(s > 0 ? 5.1 : -4.2, PH / 2 + .02 + down * 8, 1); g.rotation.set(0, s * -.5, 0); if (u > 0) { g.position.x += s * 17 * u; g.position.y += 9 * u - 9 * u * u; g.position.z += 3 * u; g.rotation.set(-u * 3, s * (-.5 + u * 5), s * -u * 8) } })
  real.forEach((g, i) => { const k = outExpo(part(t, KEEP[i] - .16, KEEP[i] + .12)), snap = spring(t - SNAP, 2, 11), z = -(i + 1) * lerp(1.32, .15, snap); g.visible = k > 0; g.position.set((1 - k) * [9, 0, -9][i], (1 - k) * [0, 9, 0][i], z + (1 - k) * -3); g.rotation.set(0, 0, (1 - k) * [1, 0, -1][i])
    if (g.visible) { stack.updateMatrixWorld(true); g.tag.position.setFromMatrixPosition(g.matrixWorld); g.tag.position.y = stack.position.y + PH / 2 + .28 } { const gone = KEEP[i + 1] ?? SNAP; g.tag.show(k * (t < gone + .02), 1 - part(t, gone - .1, gone)) } }); app.position.z = lerp(.35, .1, spring(t - SNAP, 2, 11)) * (t > KEEP[0] ? 1 : 0)
}

// ---- 3. Nineteen minutes, now it's two
const big = flipClock(4), FALL = [[0, '1939']]; { let at = 23.98; for (let i = 0; i < 15; i++) { FALL.push([at, i === 14 ? '0208' : String(Math.round(lerp(1939, 208, i / 14) / 100)).padStart(2, '0') + String(Math.floor(hash(i * 3) * 59)).padStart(2, '0')]); at += .042 } FALL.at(-1)[0] = 24.58 } scene.add(big)
wall(22.2, 23.98, 'Nineteen minutes,', X.clock, { x: -7.6, y: 6.4 }); wall(23.98, 26.1, 'now it’s two', X.clock, { x: -7.6, y: 6.4, quick: .2 })
const poseC = t => { const b = knock(t - 24.66, 7) * Math.sin((t - 24.66) * 26); big.scale.setScalar(1.5); big.position.set(X.clock, big.high * 1.5 + .22 * Math.abs(b), 0); big.rotation.set(0, .16 - .05 * (t - 22), .012 * b); big.set(t, FALL, t < 24.5 ? .06 : .16) }

// ---- 4. Phones fall like dominoes up to the one that stays, and 33 test classes run through it
const F = group(), row = Array.from({ length: 8 }, () => { const g = phone(PH, steel(), slate()), foot = group(g); g.position.set(0, PH / 2, .17); F.add(foot); return foot }), device = group(phone(PH, greenish(), greenish({ color: '#c9f5d8' }), .4)); F.add(device); scene.add(F)
const screenOf = g => { const ink = matte(COLOR.deep); for (let i = 0; i < 4; i++) { const b = plate(1.5, .5, .05, .2, matte(COLOR.iris), { bevel: .012 }), a = plate(.7, .1, .05, .04, ink, { bevel: .01 }); b.position.set(0, 1.0 - i * .72, .25); a.position.set(-.18, 1.0 - i * .72, .29); g.add(b, a) } }; screenOf(device)
const CARD = ['CartTest', 'LoginTest', 'SearchTest', 'CheckoutTest', 'ProfileTest', 'SettingsTest', 'PhotosTest', 'OrdersTest', 'InboxTest', 'MapTest', 'ShareTest'], white = matte('#f7f9f8', { roughness: .5 }), tickInk = matte(COLOR.deep), CLASSES = 33, PASS = i => 29.72 + i * .107, SPEED = 15
const tick = () => { const s = new THREE.Shape(); s.moveTo(-.13, .0); s.lineTo(-.04, -.1); s.lineTo(.15, .12); s.lineTo(.11, .16); s.lineTo(-.04, -.015); s.lineTo(-.09, .045); return new THREE.Mesh(new THREE.ShapeGeometry(s), new THREE.MeshBasicMaterial({ color: '#fff' })) }
const cards = Array.from({ length: CLASSES }, (_, i) => { const g = group(plate(1.75, 1.12, .07, .13, white)), name = print(CARD[i % 11], .205, { font: 'mono', weight: 600 }), ok = group(cast(new THREE.Mesh(new THREE.CylinderGeometry(.2, .2, .05, 32).rotateX(Math.PI / 2), tickInk))), v = tick(); name.position.set(-.72, .16, .05); v.position.z = .035; ok.add(v); ok.position.set(-.52, -.22, .05); const line = plate(.72, .1, .03, .04, matte('#c9d1d2'), { bevel: .008 }); line.position.set(.12, -.22, .045); g.add(name, ok, line); g.ok = ok; F.add(g); return g })
const COUNT = Array.from({ length: CLASSES + 1 }, (_, i) => { const m = print(String(i), 4.4, { weight: 800, color: '#0b3a20', align: 'right' }); m.position.set(X.fall + 10.6, 5.75, WALL + .015); m.visible = false; scene.add(m); return m })
wall(26.2, 28.28, 'Lose the phone!', X.fall, { x: -9.2, weight: 800, size: 2.1, quick: .16 }); wall(28.28, 29.52, 'Keep the Android!', X.fall, { x: -9.2, weight: 800, size: 2.1, quick: .16 }); wall(29.52, 31.3, 'All my test classes', X.fall, { x: -9.2 }); wall(31.3, 34.05, 'running through', X.fall, { x: -9.2 })
wall(29.75, 34.05, 'of 33', X.fall, { x: 10.5, y: 4.8, size: 1.0, weight: 700, color: '#0b3a20', align: 'right' })
const poseD = t => {
  F.position.set(X.fall, 0, 0); F.rotation.y = -1.0; const last = -7.2; device.position.set(0, PH / 2 + .001, last); { const s = knock(t - 27.62, 5) * Math.sin((t - 27.62) * 30); device.rotation.set(.02 * s, 0, 0); device.position.y += [28.32, 28.69, 29.06].reduce((h, at, i) => h + [.45, .6, 1.3][i] * Math.max(0, Math.sin(Math.PI * part(t, at - .04, at + [.26, .28, .42][i]))), 0); device.rotation.y = TURN * inOut(part(t, 29.04, 29.44)) }
  row.forEach((g, i) => { const at = 26.24 + i * .145, u = clamp((t - at) / .42), a = u * u * (i === 7 ? 1.53 : 1.27) + .03 * knock(t - at - .42, 8) * Math.sin((t - at) * 40); g.position.set(0, 0, 7.6 - i * 1.32); g.rotation.x = -a; g.visible = t < 34.3 })
  let through = 0; cards.forEach((g, i) => { const u = t - PASS(i), z = last + u * SPEED; g.visible = u > -.9 && u < 1.5; if (u >= 0) through++; if (!g.visible) return; g.position.set(.5 * Math.sin(i * 1.9) * smooth(Math.abs(u) * 2), PH / 2 + .15 + .5 * Math.sin(i * 2.4) * smooth(Math.abs(u) * 2) + .8 * u * u, z); g.rotation.set(0, 0, .1 * Math.sin(i * 3.1)); g.ok.visible = u > 0; g.ok.scale.setScalar(u > 0 ? .4 + .6 * spring(u, 3, 12) : .01) })
  COUNT.forEach((m, i) => m.show(t > 29.6 && t < 34.05 && i === through && i > 0 ? 1 : 0)); if (t > 29.72 && t < 33.4) device.scale.setScalar(1 + .015 * Math.sin(t * 58)); else device.scale.setScalar(1)
}

// ---- 5. Night: everybody sleeps, and the clock jumps
const SKIP = [35.25, 37.26, 39.24], N = group(), pills = Array.from({ length: 5 }, (_, i) => { const m = cast(new THREE.Mesh(new THREE.CapsuleGeometry(.36, .95, 12, 32), greenish({ color: ['#84e3a4', '#6fdc95', '#a8efc0', '#5fcf88', '#93e9b0'][i] }))), eye = [-.12, .12].map(x => { const e = new THREE.Mesh(new THREE.SphereGeometry(.05, 16, 12), new THREE.MeshBasicMaterial({ color: '#0a1f13' })); e.position.set(x, .42, .325); return e }), g = group(m, ...eye); m.position.y = 0; g.eye = eye; const foot = group(g); g.position.y = .84; N.add(foot); foot.body = g; return foot })
const nightClock = flipClock(4), LATER = [[0, '0000'], [SKIP[0], '0008'], [SKIP[1], '0013'], [SKIP[2], '0030'], [40.68, '0100'], [41.05, '0200']]; N.add(nightClock); scene.add(N)
const zs = Array.from({ length: 9 }, (_, i) => { const m = print('z', .5 + .12 * (i % 3), { weight: 800, color: '#bfeccd', light: true, align: 'center' }); N.add(m); return m })
const track = Array.from({ length: 7 }, (_, i) => { const w = i % 2 ? [2.9, 4.1, 2.9][(i - 1) / 2] : 1.15, m = plate(1, .62, .34, .12, i % 2 ? matte('#8d989b') : greenish(), { bevel: .03 }); m.long = w; N.add(m); if (i % 2) { m.tag = print(['asleep', 'timer, 5 s', 'idle'][(i - 1) / 2], .36, { font: 'sans', weight: 600, align: 'center' }); N.add(m.tag) } return m })
wall(34.28, 35.1, 'Everybody sleeping?', X.night, { color: '#d7f6e1', size: 1.6, y: 6.5, light: true }); wall(35.92, 37.1, 'Five-second timer?', X.night, { color: '#d7f6e1', size: 1.6, y: 6.5, light: true }); wall(37.9, 39.09, 'Nobody moving?', X.night, { color: '#d7f6e1', size: 1.6, y: 6.5, light: true }); wall(39.48, 41.7, 'The clock just jumps', X.night, { color: '#d7f6e1', size: 1.6, y: 6.5, light: true })
;[[35.1, 35.92], [37.1, 37.9], [39.09, 39.48]].forEach(([a, b]) => wall(a, b, 'Skip!', X.night, { color: COLOR.iris, size: 2.1, y: 6.5, weight: 800, quick: .16, light: true }))
const poseE = t => {
  N.position.set(X.night, 0, 0); const sleep = t < SKIP[0] ? smooth(part(t, 34.35, 34.95)) : t < SKIP[1] ? smooth(part(t, 36, 36.6)) : t < SKIP[2] ? smooth(part(t, 37.95, 38.5)) : 0, since = Math.min(...SKIP.map(s => t < s ? 9 : t - s))
  pills.forEach((g, i) => { const lag = clamp(sleep * 1.4 - i * .1), side = i % 2 ? 1 : -1, hop = Math.max(0, Math.sin(Math.PI * clamp((since - i * .035) / .34))) * .75; g.position.set(-6.9 + i * 1.42, hop, -1.5 + 1.15 * (i % 2)); g.rotation.z = side * lag * 1.3; g.rotation.y = .1; g.position.y += .1 * lag; const sq = 1 - .16 * knock(since - .34 - i * .035, 9) * Math.cos((since - .34) * 30); g.scale.set(1.25 / Math.sqrt(sq), 1.25 * sq, 1.25 / Math.sqrt(sq)); g.body.eye.forEach(e => e.scale.set(1, 1 - .88 * smooth(lag * 1.5), 1)) })
  zs.forEach((m, i) => { const k = ((t * .75 + i / 9) % 1), on = sleep > .7 ? 1 : 0; m.position.set(-6.2 + (i % 5) * 1.3 + .3 * Math.sin(t * 2 + i), 1.5 + k * 2.4, 0); m.show(1, on * Math.sin(Math.PI * k) * part(sleep, .7, 1)) })
  // the long line of work and of waits; a wait closes at its "Skip!"
  const gap = SKIP.map(s => 1 - outExpo(part(t, s, s + .16))), long = track.map((m, i) => m.long * (i % 2 ? gap[(i - 1) / 2] : 1) + .1 * (i % 2 ? gap[(i - 1) / 2] : 1)), all = long.reduce((a, b) => a + b, 0); let x = -all / 2 - .2
  track.forEach((m, i) => { const w = long[i]; m.visible = w > .08; m.scale.x = Math.max(.01, w - .1); m.position.set(x + w / 2, .33 + (i % 2 ? 0 : .3 * Math.max(0, Math.sin(Math.PI * clamp(since / .3)))), 2.7); if (m.tag) { m.tag.position.set(x + w / 2, .2, 2.7 + .19); m.tag.show(gap[(i - 1) / 2] > .97 ? 1 : 0) } x += w })
  const s = 1.04, air = part(t, 40.68, 41.6), crouch = smooth(part(t, 40.2, 40.6)) * (t < 40.68 ? 1 : 0), land = knock(t - 41.6, 9) * Math.cos((t - 41.6) * 30), high = 4 * air * (1 - air) * 2.7, sq = 1 - .2 * crouch - .1 * land + (air > 0 && air < 1 ? .06 : 0)
  nightClock.scale.set(s / Math.sqrt(sq), s * sq, s); nightClock.position.set(4.0, nightClock.high * s * sq + high, -.6); nightClock.rotation.set(0, -.22, -TURN * inOut(part(t, 40.78, 41.5))); nightClock.set(t, LATER, .14)
}

// ---- 6. Eight of them, lighter than one
const G = group(), beam = group(), plank = box(13.5, .28, 2.3, .1, matte('#dfe4e4')), wedge = cast(new THREE.Mesh(new THREE.CylinderGeometry(.02, 1.25, 1.75, 4, 1).rotateY(Math.PI / 4), matte(COLOR.dark))); wedge.scale.z = .8; wedge.position.y = .87; beam.add(plank); beam.position.y = 1.86; G.add(beam, wedge); scene.add(G)
const heavy = phone(PH * .92, steel(), slate(), .8), eight = Array.from({ length: 8 }, () => { const p = plate(PW * .5, PH * .5, .14, .17, greenish()); return p }); beam.add(heavy, ...eight)
wall(41.72, 42.24, 'Eight of them,', X.scale); wall(42.24, 43.7, 'lighter than one', X.scale)
const poseG = t => {
  G.position.set(X.scale, 0, 0); const HIT = 42.74, before = -.115 * spring(t - 41.95, 1.4, 5), u = t - HIT, kick = [43.11, 43.47].reduce((s, at) => s + knock(t - at, 8) * Math.sin((t - at) * 24), 0), tilt = u < 0 ? before : lerp(-.115, .205, spring(u, 1.7, 6.5)) + .02 * kick; beam.rotation.z = tilt; G.position.y = 0
  heavy.visible = t > 42.3; heavy.position.set(-4.7, .14 + PH * .46 + (u < 0 ? 60 * u * u : 0), 0); heavy.rotation.set(0, .5, u < 0 ? .1 * u * 8 : 0)
  eight.forEach((p, i) => { const at = 41.8 + i * .062, v = t - at, air = Math.max(0, u - .06), fly = air > 0 ? Math.max(0, 5.4 * air - 13 * air * air) * (1 + .25 * hash(i * 4)) : 0; p.visible = v > -.35; p.position.set(2.35 + i * .56, .14 + PH * .25 + (v < 0 ? 70 * v * v : .0) + fly + .22 * Math.abs(kick) * (i % 2 ? 1 : .6), .12 * (i % 2 ? 1 : -1)); p.rotation.set(0, -.95, fly * .22 * (hash(i) - .5)) })
}

// ---- 7. One command, and done
const K = group(), key = group(box(3.1, 1.05, 2.7, .28, greenish())), COMMAND = 'blinkrun android test app.apk tests.apk', typed = print(COMMAND, .72, { font: 'mono', weight: 600 }), dollar = print('$', .72, { font: 'mono', weight: 600, color: COLOR.deep }), caret = new THREE.Mesh(new THREE.PlaneGeometry(.37, .78), new THREE.MeshBasicMaterial({ color: COLOR.deep })); scene.add(typed, dollar, caret); scene.add(K); K.add(key)
const arrow = print('return', .62, { font: 'sans', weight: 600, align: 'center', color: COLOR.deep }); arrow.rotation.x = -Math.PI / 2; arrow.position.set(0, .53, .2); key.add(arrow); const plinth = box(3.7, .34, 3.3, .14, matte('#d3d9da')); plinth.position.y = .17; K.add(plinth)
wall(43.8, 44.52, 'One command', X.key, { x: -8.4, y: 6.3 }); wall(44.52, 46.05, 'and done', X.key, { x: -8.4, y: 6.3 })
const poseH = t => {
  const at = X.key - 8.4, y = 4.75, z = WALL + .02, n = Math.floor(COMMAND.length * part(t, 43.78, 44.5)), step = typed.wide / COMMAND.length; dollar.position.set(at, y, z); typed.position.set(at + .88, y, z); typed.shown.value = (n + .02) / COMMAND.length; typed.show(n ? 1 : 0); dollar.show(1); caret.position.set(at + .88 + n * step + .24, y + .23, z); caret.visible = true
  const press = Math.max(smooth(part(t, 44.66, 44.73)) * (1 - smooth(part(t, 44.86, 45.0))), smooth(part(t, 45.06, 45.12)) * (1 - smooth(part(t, 45.2, 45.32))) * .8, smooth(part(t, 45.42, 45.48)) * (1 - smooth(part(t, 45.56, 45.7))) * .8); K.position.set(X.key + 1.2, 0, .8); K.rotation.y = -.35; K.scale.setScalar(1.4); key.position.y = 1.0 - .42 * press
}

// ---- 8. The name
const I = group(), HIGH = 3.6, inkLetters = matte('#090d0e', { roughness: .42, clearcoat: .35, clearcoatRoughness: .2, envMapIntensity: .22, specularIntensity: .5 }), name = cut('blınkrun', HIGH, .62, inkLetters, { track: -.012 }); I.add(name); name.position.x = -name.wide / 2; scene.add(I)
const eyeball = group(cast(new THREE.Mesh(new THREE.CylinderGeometry(.36, .36, .5, 64).rotateX(Math.PI / 2), greenish({ color: '#58d685' })))), pupil = new THREE.Mesh(new THREE.CylinderGeometry(.165, .165, .1, 48).rotateX(Math.PI / 2), matte('#0b1410', { clearcoat: 1, clearcoatRoughness: .05 })); pupil.position.z = .25; eyeball.add(pupil); I.add(eyeball)
const poseI = t => {
  I.position.set(X.name, 0, 0); name.children.forEach((m, i) => { const at = i < 5 ? 46.12 + i * .05 : 46.58 + (i - 5) * .05, u = t - at, run = t - 50.16 - i * .02; m.visible = u > -.3; const y = u < 0 ? 85 * u * u : .32 * Math.abs(Math.sin(u * 11)) * knock(u, 7); m.position.set(m.home, .02 + y + (run > 0 ? .42 * Math.max(0, Math.sin(Math.PI * clamp(run / .26))) : 0), 0); m.rotation.z = u < 0 ? u * .8 * (i % 2 ? 1 : -1) : 0 })
  const i = name.children[2]; i.geometry.computeBoundingBox(); const b = i.geometry.boundingBox, cx = -name.wide / 2 + i.home + (b.min.x + b.max.x) / 2, top = b.max.y + .58, u = t - 46.62, own = 1 - .93 * Math.max(0, Math.sin(Math.PI * clamp((t - 49.95) / .2))) ; eyeball.visible = u > -.4; eyeball.position.set(cx, top + (u < 0 ? 60 * u * u : .5 * Math.abs(Math.sin(u * 9)) * knock(u, 5)), .31); eyeball.scale.set(1, own, 1)
  const look = keys([[47.3, [0, 0]], [47.5, [.085, -.07]], [48.1, [.085, -.07]], [48.25, [-.085, -.07]], [48.9, [-.085, -.07]], [49.1, [0, 0]]], t); pupil.position.set(look[0], look[1], .25)
}

// ---- The camera never cuts: between two scenes it runs along the wall
const EYE = [
  [0, [-1.9, 2.5, 15.2], [-1.55, 2.95, 0]], [2.4, [-1.5, 2.7, 14.2], [-1.5, 2.95, 0]], [3.05, [.1, 3.5, 18.6], [0, 3.5, 0]], [8.8, [1.2, 3.8, 17.6], [0, 3.5, 0]], [10.6, [.6, 3.6, 16.6], [0, 3.5, 0]], [16.4, [-.4, 3.7, 17.2], [0, 3.5, 0]], [17.25, [.3, 3.1, 15.4], [.4, 3.72, 0]], [18.2, [.6, 3.1, 14.9], [.4, 3.72, 0]], [18.8, [.2, 3.4, 18], [0, 3.55, 0]], [21.75, [-.6, 3.5, 16.6], [0, 3.55, 0]],
  [22.22, [X.clock, 3.1, 19], [X.clock, 2.75, 0]], [25.85, [X.clock + .4, 2.9, 17.6], [X.clock, 2.6, 0]], [26.25, [X.fall - 3.2, 3.6, 22.5], [X.fall - 1.2, 3.7, 0]], [28.2, [X.fall + 1.6, 3.7, 20.5], [X.fall + .9, 3.7, 0]], [29.5, [X.fall + 1.2, 3.5, 19.5], [X.fall + .7, 3.7, 0]], [33.9, [X.fall - .4, 3.2, 19], [X.fall + .5, 3.75, 0]],
  [34.32, [X.night, 3.6, 19.5], [X.night, 2.75, 0]], [40.4, [X.night + .5, 3.4, 18.4], [X.night, 2.75, 0]], [41.6, [X.night + .8, 2.9, 19.4], [X.night + .3, 3.4, 0]], [41.86, [X.scale, 3.3, 20.5], [X.scale, 3.2, 0]], [43.5, [X.scale + .4, 3.1, 19.8], [X.scale, 3.2, 0]], [43.86, [X.key - .3, 4.3, 19], [X.key, 3.2, 0]], [45.75, [X.key + .4, 4.5, 17.6], [X.key, 3.1, 0]], [46.16, [X.name - 1.6, 3.3, 21.5], [X.name, 1.9, 0]], [49.9, [X.name + .6, 2.9, 20], [X.name, 1.75, 0]], [52.6, [X.name + .9, 2.8, 19.6], [X.name, 1.75, 0]]
], WHIP = new Set([3.05, 22.22, 26.25, 34.32, 41.86, 43.86, 46.16])
const path = (t, n) => { const i = EYE.findIndex(([at]) => at > t); if (i <= 0) return EYE.at(i < 0 ? -1 : 0)[n]; const a = EYE[i - 1], b = EYE[i], k = (t - a[0]) / (b[0] - a[0]), e = WHIP.has(b[0]) ? inOut(k) : smooth(k); return a[n].map((v, j) => lerp(v, b[n][j], e)) }
const SHAKES = [...GONE.map((g, i) => [g, i === 4 ? .05 : .09]), [16.62, .16], [18.76, .14], [19.42, .1], [19.93, .1], [21.88, .06], [24.64, .14], [27.62, .12], [35.25, .08], [37.26, .08], [39.24, .08], [41.6, .12], [42.74, .2], [44.72, .14], [46.2, .08], [46.7, .08]]

export const shutter = t => .5
export const pose = t => {
  for (const { from, to, quick, m } of words) m.show(t < from || t >= to ? 0 : outExpo(part(t, from - .03, from + quick)))
  A.visible = show(stack, t < 22.4); lost.forEach(g => { g.visible = false }); real.forEach(g => { g.visible = false; g.tag.visible = false }); if (t < 18.27) poseA(t); else if (t < 22.4) poseB(t)
  if (show(big, t > 21.8 && t < 26.4)) poseC(t); if (show(F, t > 25.8 && t < 34.4)) poseD(t); else COUNT.forEach(m => { m.visible = false }); if (show(N, t > 33.8 && t < 42)) poseE(t); if (show(G, t > 41.5 && t < 44)) poseG(t)
  { const on = t > 43.4 && t < 46.3; show(K, on); typed.visible = dollar.visible = caret.visible = on; if (on) poseH(t) } if (show(I, t > 45.7)) poseI(t)
  // The colour of the world
  const ring = (at, from, to, x, z, speed = 46) => { wave.from.value.set(from); wave.to.value.set(to); wave.at.value.set(x, 0, z); const u = t - at; wave.r.value = u < 0 ? -1 : u > 1.5 ? 1e4 : speed * u + 60 * u * u }
  if (t < 33) ring(18.29, COLOR.paper, COLOR.green, 2, 1); else if (t < 41.6) ring(33.95, COLOR.green, COLOR.night, X.fall + 6, -6, 60); else if (t < 44.4) ring(41.62, COLOR.night, COLOR.paper, X.night + 4, 0, 120); else if (t < 46) ring(44.72, COLOR.paper, COLOR.green, X.key + 1.2, .8); else ring(46.14, COLOR.green, COLOR.paper, X.name, 0)
  // The lamp goes round while one waits, sleeps at night, and jumps with the clock
  const night = smooth(part(t, 34.05, 34.4)) * (1 - smooth(part(t, 41.6, 41.8))), awake = Math.max(0, ...SKIP.map(s => t < s ? 0 : 1 - smooth(part(t, s + .5, s + .85)))) * (t < 39.9 ? 1 : 1), jumped = t > SKIP[2] ? 1 : awake; const sun = t < 22 ? -.75 + Math.min(t, 10.9) * .13 : t > 33.9 && t < 41.8 ? [-.9, -.2, .45, .95][SKIP.filter(s => t >= s).length] : -.55
  light.to.set(Math.sin(sun) * 1.05, 1.15, Math.cos(sun)); const alone = smooth(part(t, 16.9, 17.3)) * (t < 18.27 ? 1 : 0); app.skin.forEach(m => { m.emissiveIntensity = .16 + .3 * alone }); light.lamp = 2.75 * lerp(1, lerp(.32, 1.05, jumped), night) * lerp(1, .8, alone); light.sky = .56 * lerp(1, lerp(.3, .95, jumped), night) * lerp(1, .55, alone); floorLight.intensity = .9 * lerp(1, .5, night) * lerp(1, .6, alone)
  const eye = [...path(t, 1)], to = [...path(t, 2)]; let roll = 0; for (const [at, size] of SHAKES) { const s = size * knock(t - at, 8); if (s > .001) { eye[0] += s * Math.sin((t - at) * 71); eye[1] += s * Math.sin((t - at) * 57 + 1); to[1] += s * .6 * Math.sin((t - at) * 63); roll += s * .03 * Math.sin((t - at) * 49) } }
  light.at.set(to[0], 2.5, 0); light.reach = 14
  pen.clearRect(0, 0, W, H); const dark = '#bcd8c6'
  note(t, 4.7, 6.5, ['The emulator needs 64 s until its first test can run'], { x: W / 2, align: 'center', y: 1012 }); note(t, 6.62, 8.8, ['The memory of one emulator, once it is up'], { x: W / 2, align: 'center', y: 1012 }); note(t, 20.5, 21.95, ['The real Android 36: its own runtime, framework and Skia, out of your SDK'], { color: '#0b3a20', x: W / 2, align: 'center', y: 1012 })
  note(t, 22.4, 26.0, [['The same 33 test classes, one after another: the emulator, then blinkrun.', { size: 38, weight: 600, dy: -14 }], ['December 28, 2026, on a machine that was busy with other work both times. On an idle one the difference would be smaller.', { size: 28 }]], { color: '#0b3a20', x: W / 2, align: 'center', y: 1010 })
  note(t, 34.5, 41.6, ['When every thread sleeps, the device’s clock jumps to the next thing somebody waits for'], { color: dark, x: W / 2, align: 'center', y: 1022 })
  note(t, 42.0, 43.72, [['One emulator, 5 GB', { weight: 600 }]], { x: 400, align: 'center', size: 40, y: 1024 }); note(t, 42.0, 43.72, [['Eight blinkrun devices, 1.6 GB together', { weight: 600 }]], { x: 1420, align: 'center', size: 40, y: 1024 })
  const mid = { x: W / 2, align: 'center' }; note(t, 47.0, 99, [['curl -fsSL https://sergiofilhowz.github.io/blinkrun/install.sh | sh', { mono: true, weight: 600, size: 38 }]], { ...mid, y: 818, color: '#14191b' }); note(t, 47.5, 99, [['sergiofilhowz.github.io/blinkrun', { weight: 600, size: 44, color: COLOR.deep }]], { ...mid, y: 890 }); note(t, 48.0, 99, ['Android 36 on Linux x86-64, MIT licence. The emulator stays the judge: keep a run on it, every night.'], { ...mid, y: 950, size: 30 }); note(t, 48.0, 99, ['Android is a trademark of Google. blinkrun is independent of it.'], { ...mid, y: 1034, size: 22, color: '#6d787b' })
  return { eye, to, roll, fov: 26, lens: .05, focus: [to[0], 2.5, t < 2.6 ? 1 : .8] }
}
