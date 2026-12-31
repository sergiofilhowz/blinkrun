// The studio of the film: a floor that curves up into a wall, one lamp, a white sky, and things made of code.
// A frame is the mean of many shots, each with the lamp, the sky, the lens and the instant a little elsewhere: soft shadows, focus and motion blur come out of that.
import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js'
import opentype from 'opentype'

export const W = 1920, H = 1080, FPS = 60, TURN = 2 * Math.PI
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), part = (t, a, b) => clamp((t - a) / (b - a)), lerp = (a, b, k) => a + (b - a) * k
export const outExpo = x => x >= 1 ? 1 : x <= 0 ? 0 : 1 - 2 ** (-10 * x), outCubic = x => 1 - (1 - clamp(x)) ** 3, inCubic = x => clamp(x) ** 3, inOut = x => { x = clamp(x); return x < .5 ? 4 * x ** 3 : 1 - (2 - 2 * x) ** 3 / 2 }
export const smooth = x => { x = clamp(x); return x * x * (3 - 2 * x) }
// From 0 to 1 with a spring: f swings a second, d how soon it rests.
export const spring = (u, f = 2.4, d = 9) => u <= 0 ? 0 : 1 - Math.exp(-d * u) * Math.cos(TURN * f * u)
// A knock that dies away, 0 before it
export const knock = (u, d = 9) => u < 0 ? 0 : Math.exp(-d * u)
export const hash = n => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s) }
// Values between moments: keys([[t, v], …], t, ease), v a number or a list
export const keys = (list, t, ease = inOut) => {
  if (t <= list[0][0]) return list[0][1]; const i = list.findIndex(([at]) => at > t); if (i < 0) return list.at(-1)[1]
  const [a, v] = list[i - 1], [b, w, own] = list[i], k = (own ?? ease)((t - a) / (b - a)); return Array.isArray(v) ? v.map((x, j) => lerp(x, w[j], k)) : lerp(v, w, k)
}

// The sky is the second light and only shines on what is dull: as a mirror it would be a hundred little lamps. Reflections come from the picture of the studio, which in turn gives no light.
THREE.ShaderChunk.lights_fragment_begin = THREE.ShaderChunk.lights_fragment_begin.replace(/(getDirectionalLightInfo[\s\S]*?)(RE_Direct\( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight \);)/,
  (_, a, b) => `${a}\n#if UNROLLED_LOOP_INDEX == 1\nreflectedLight.directDiffuse += saturate( dot( geometryNormal, directLight.direction ) ) * directLight.color * BRDF_Lambert( material.diffuseColor );\n#else\n${b}\n#endif`)
THREE.ShaderChunk.lights_fragment_maps = THREE.ShaderChunk.lights_fragment_maps.replace('irradiance += getIBLIrradiance( geometryNormal );', '')

export const scene = new THREE.Scene(), camera = new THREE.PerspectiveCamera(26, W / H, .5, 120)
export const COLOR = { paper: '#eef0ee', ink: '#0c0f11', grey: '#aab2b4', dark: '#23292c', green: '#6fdc95', iris: '#84e3a4', deep: '#17693a', field: '#0a331d', night: '#20282b' }
const linear = c => new THREE.Color(c)

// The floor and the wall are one sheet. Its colour changes in a ring that grows from `wave.at`.
export const wave = { from: { value: linear(COLOR.paper) }, to: { value: linear(COLOR.green) }, at: { value: new THREE.Vector3() }, r: { value: -1 } }
const WALL = -9
{
  const p = new THREE.Shape(), line = [], bend = 5; line.push([40, 0], [WALL + bend, 0]); for (let i = 1; i <= 24; i++) { const a = i / 24 * Math.PI / 2; line.push([WALL + bend - Math.sin(a) * bend, bend - Math.cos(a) * bend]) } line.push([WALL, 60])
  const at = [], nor = [], idx = []; line.forEach(([z, y], i) => { const [z0, y0] = line[Math.max(0, i - 1)], [z1, y1] = line[Math.min(line.length - 1, i + 1)], l = Math.hypot(z1 - z0, y1 - y0); const flat = i < 2 ? [1, 0] : i > line.length - 3 ? [0, 1] : [-(z1 - z0) / l, (y1 - y0) / l]; for (const x of [-80, 220]) { at.push(x, y, z); nor.push(0, flat[0], flat[1]) } if (i) { const n = i * 2; idx.push(n - 2, n - 1, n, n - 1, n + 1, n) } })
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(at, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setIndex(idx)
  const m = new THREE.MeshStandardMaterial({ color: '#fff', roughness: .95, envMapIntensity: 0, side: THREE.DoubleSide })
  m.onBeforeCompile = s => { Object.assign(s.uniforms, { waveFrom: wave.from, waveTo: wave.to, waveAt: wave.at, waveR: wave.r }); s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vSpot;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvSpot = position;'); s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vSpot; uniform vec3 waveFrom, waveTo, waveAt; uniform float waveR;').replace('#include <color_fragment>', 'float away = distance( vSpot, waveAt ); diffuseColor.rgb = mix( waveFrom, waveTo, 1. - smoothstep( waveR - .02, waveR + .02, away ) );') }
  const sheet = new THREE.Mesh(g, m); sheet.receiveShadow = true; sheet.frustumCulled = false; scene.add(sheet)
}

// The lamp and the sky
export const light = { to: new THREE.Vector3(-.55, 1, .75), soft: .09, lamp: 2.5, sky: .5, at: new THREE.Vector3(), reach: 13 }
const lamp = new THREE.DirectionalLight('#fff', 1), sky = new THREE.DirectionalLight('#fff', 1)
for (const l of [lamp, sky]) { l.castShadow = true; l.shadow.mapSize.set(2048, 2048); l.shadow.bias = -.0006; l.shadow.normalBias = .02; l.shadow.radius = 2; scene.add(l, l.target) }
const bounce = new THREE.HemisphereLight('#000', '#fff', .55); scene.add(bounce); export const floorLight = bounce

export let renderer, sample, sum, quad, blit, mix, finish, overlay
export const caption = Object.assign(document.createElement('canvas'), { width: W, height: H })
export const setup = canvas => {
  renderer = new THREE.WebGLRenderer({ canvas, antialias: false, preserveDrawingBuffer: true, powerPreference: 'high-performance' }); renderer.setPixelRatio(1); renderer.setSize(W, H, false); renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap; renderer.autoClear = true
  sample = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType, colorSpace: THREE.LinearSRGBColorSpace }); sum = new THREE.WebGLRenderTarget(W, H, { type: THREE.FloatType, depthBuffer: false, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter })
  // What shiny things see: a grey room with a wide lamp above, a tall one at each side
  const room = new THREE.Scene(); room.background = new THREE.Color(.32, .33, .34); const panel = (w, h, x, y, z, v) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(v, v, v), side: THREE.DoubleSide })); m.position.set(x, y, z); m.lookAt(0, 0, 0); room.add(m) }
  panel(9, 6, 0, 8, 1, 3.4); panel(2.4, 9, -8, 2, 4, 3.4); panel(1.6, 9, 8, 2, 2, 2.6); panel(12, 3, 0, 1, 9, 1.1); panel(20, 20, 0, -6, 0, .55)
  scene.environment = new THREE.PMREMGenerator(renderer).fromScene(room, .02).texture
  overlay = new THREE.CanvasTexture(caption); overlay.colorSpace = THREE.NoColorSpace; overlay.generateMipmaps = false; overlay.minFilter = THREE.LinearFilter
  const vertexShader = 'varying vec2 at; void main() { at = uv; gl_Position = vec4( position.xy, 0., 1. ); }'
  mix = new THREE.ShaderMaterial({ vertexShader, uniforms: { shot: { value: sample.texture } }, fragmentShader: 'varying vec2 at; uniform sampler2D shot; void main() { gl_FragColor = vec4( min( texture2D( shot, at ).rgb, 6. ), 1. ); }', blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, depthTest: false, depthWrite: false })
  finish = new THREE.ShaderMaterial({ vertexShader, uniforms: { sum: { value: sum.texture }, over: { value: overlay }, n: { value: 1 }, seed: { value: 0 }, light: { value: 1 } }, depthTest: false, depthWrite: false, fragmentShader: `varying vec2 at; uniform sampler2D sum, over; uniform float n, seed, light;
    float dust( vec2 p ) { vec3 q = fract( vec3( p.xyx ) * .1031 + seed ); q += dot( q, q.yzx + 33.33 ); return fract( ( q.x + q.y ) * q.z ); }
    vec3 shoulder( vec3 c ) { vec3 x = max( c - .72, 0. ); return min( c, .72 ) + .28 * ( 1. - exp( -x / .28 ) ); }
    void main() { vec2 q = at - .5; vec3 c = texture2D( sum, at ).rgb / n * light * ( 1. - .16 * dot( q, q ) * 1.6 ); c = shoulder( c ); c = mix( c * 12.92, 1.055 * pow( max( c, 0. ), vec3( 1. / 2.4 ) ) - .055, step( .0031308, c ) ); vec4 o = texture2D( over, at ); c = c * ( 1. - o.a ) + o.rgb; c += ( dust( gl_FragCoord.xy ) + dust( gl_FragCoord.xy + 71.7 ) - 1. ) * .012; gl_FragColor = vec4( c, 1. ); }` })
  quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mix); quad.frustumCulled = false; blit = new THREE.Scene(); blit.add(quad)
}

// The same scatter in every frame, so nothing flickers
const halton = (i, b) => { let f = 1, r = 0; while (i > 0) { f /= b; r += f * (i % b); i = Math.floor(i / b) } return r }
const right = new THREE.Vector3(), up = new THREE.Vector3(), dir = new THREE.Vector3(), a1 = new THREE.Vector3(), a2 = new THREE.Vector3(), flat = new THREE.Camera()
const aim = (l, d) => { l.target.position.copy(light.at); l.position.copy(light.at).addScaledVector(d, 45); const c = l.shadow.camera, r = light.reach; c.left = -r; c.right = r; c.top = r; c.bottom = -r; c.near = 5; c.far = 90; c.updateProjectionMatrix() }
// view: { eye: [x, y, z], to: [x, y, z], fov, focus: a point that is sharp, lens: how wide, roll }
export const shoot = (frame, n, pose, open = .5) => {
  renderer.setRenderTarget(sum); renderer.setClearColor(0, 0); renderer.clear(); let view
  for (let i = 0; i < n; i++) {
    const t = frame / FPS + (halton(i + 1, 7) - .25) * open / FPS; view = pose(t)
    camera.fov = view.fov ?? 26; camera.position.set(...view.eye); camera.up.set(Math.sin(view.roll ?? 0), Math.cos(view.roll ?? 0), 0); camera.lookAt(...view.to); camera.updateMatrixWorld(); camera.updateProjectionMatrix()
    const e = camera.matrixWorld.elements, f = view.focus ? a1.set(...view.focus).sub(camera.position).dot(dir.set(-e[8], -e[9], -e[10])) : a1.set(...view.to).distanceTo(camera.position)
    const r = Math.sqrt(halton(i + 1, 5)) * (view.lens ?? .05), q = halton(i + 1, 11) * TURN, dx = r * Math.cos(q), dy = r * Math.sin(q); right.set(e[0], e[1], e[2]); up.set(e[4], e[5], e[6]); camera.position.addScaledVector(right, dx).addScaledVector(up, dy)
    const p = camera.projectionMatrix.elements, keep = [...p]; p[8] = -p[0] * dx / f - (halton(i + 1, 2) - .5) * 2.2 / W; p[9] = -p[5] * dy / f - (halton(i + 1, 3) - .5) * 2.2 / H; camera.projectionMatrixInverse.copy(camera.projectionMatrix).invert()
    { const o = camera.matrixWorld.elements; o[12] = camera.position.x; o[13] = camera.position.y; o[14] = camera.position.z; camera.matrixWorldInverse.copy(camera.matrixWorld).invert(); camera.matrixAutoUpdate = false; camera.matrixWorldAutoUpdate = false }
    // the lamp has a size, the sky is everywhere
    dir.copy(light.to).normalize(); a1.set(0, 1, 0).cross(dir).normalize(); a2.crossVectors(dir, a1); const lr = Math.sqrt(halton(i + 1, 13)) * light.soft, lq = halton(i + 1, 3) * TURN; dir.addScaledVector(a1, lr * Math.cos(lq)).addScaledVector(a2, lr * Math.sin(lq)).normalize(); aim(lamp, dir); lamp.intensity = light.lamp
    const u = (i + .5) / n, sr = Math.sqrt(u) * .985, sq = i * 2.399963; dir.set(sr * Math.cos(sq), Math.sqrt(1 - sr * sr), sr * Math.sin(sq)); aim(sky, dir); sky.intensity = Math.PI * light.sky / Math.max(.17, dir.y)
    renderer.setRenderTarget(sample); renderer.setClearColor(0, 1); renderer.render(scene, camera); for (let j = 0; j < 16; j++) p[j] = keep[j]
    quad.material = mix; renderer.autoClear = false; renderer.setRenderTarget(sum); renderer.render(blit, flat); renderer.autoClear = true
  }
  camera.matrixAutoUpdate = camera.matrixWorldAutoUpdate = true
  quad.material = finish; finish.uniforms.n.value = n; finish.uniforms.seed.value = hash(frame) * 7; overlay.needsUpdate = true; renderer.setRenderTarget(null); renderer.render(blit, flat)
}

// ---- Things
export const cast = m => { m.castShadow = m.receiveShadow = true; return m }
export const matte = (color, o = {}) => new THREE.MeshPhysicalMaterial({ color, roughness: .52, clearcoat: .25, clearcoatRoughness: .35, envMapIntensity: .7, ...o })
export const metal = (color, o = {}) => new THREE.MeshPhysicalMaterial({ color, metalness: .75, roughness: .38, envMapIntensity: .95, ...o })
export const box = (w, h, d, r, material) => cast(new THREE.Mesh(new RoundedBoxGeometry(w, h, d, 4, Math.min(r, w / 2 - .001, h / 2 - .001, d / 2 - .001)), material))
export const group = (...things) => { const g = new THREE.Group(); if (things.length) g.add(...things); return g }
// A plate that stands up: rounded corners, a bevel that catches the light, its middle at 0
const plateShape = (w, h, r) => { const s = new THREE.Shape(), x = -w / 2, y = -h / 2; s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.absarc(x + w - r, y + r, r, -Math.PI / 2, 0); s.lineTo(x + w, y + h - r); s.absarc(x + w - r, y + h - r, r, 0, Math.PI / 2); s.lineTo(x + r, y + h); s.absarc(x + r, y + h - r, r, Math.PI / 2, Math.PI); s.lineTo(x, y + r); s.absarc(x + r, y + r, r, Math.PI, 1.5 * Math.PI); return s }
export const plate = (w, h, d, r, material, { bevel = .025, hole } = {}) => {
  const s = plateShape(w - 2 * bevel, h - 2 * bevel, r - bevel); if (hole) s.holes.push(new THREE.Path(plateShape(w - 2 * hole, h - 2 * hole, Math.max(.02, r - hole)).getPoints(10).reverse()))
  const g = new THREE.ExtrudeGeometry(s, { depth: d - 2 * bevel, bevelSize: bevel, bevelThickness: bevel, bevelSegments: 4, curveSegments: 14 }); g.translate(0, 0, -d / 2 + bevel); return cast(new THREE.Mesh(g, material))
}

// ---- Letters. Printed ones lie on a surface and take its shadows; `rise` lets them come up from below their line, 0 to 1. Cut ones are solid.
const FACE = { display: '"Funnel Display"', sans: '"Funnel Sans"', mono: '"Geist Mono"' }
export const fontOf = (size, font = 'display', weight = font === 'display' ? 700 : 400) => `${weight} ${size}px ${FACE[font]}`
export const print = (text, height, { color = COLOR.ink, font = 'display', weight, align = 'left', track = font === 'display' ? -.035 : 0, px = 220, light: shine = false } = {}) => {
  const c = document.createElement('canvas'), g = c.getContext('2d'), set = () => { g.font = fontOf(px, font, weight); g.letterSpacing = `${track * px}px`; g.textBaseline = 'alphabetic' }; set()
  const wide = g.measureText(text).width - track * px, pad = px * .12; c.width = Math.ceil(wide + 2 * pad); c.height = Math.ceil(px * 1.3); set(); g.fillStyle = '#fff'; g.fillText(text, pad, px * .98)
  const map = new THREE.CanvasTexture(c); map.anisotropy = 16; const k = height / px, geometry = new THREE.PlaneGeometry(c.width * k, c.height * k); geometry.translate((align === 'left' ? c.width / 2 - pad : align === 'right' ? pad - c.width / 2 : 0) * k, (px * .98 - c.height / 2) * k, 0)
  const m = new (shine ? THREE.MeshBasicMaterial : THREE.MeshLambertMaterial)({ color, alphaMap: map, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4, }), rise = { value: 1 }, shown = { value: 2 }, from = pad / c.width, all = 1 - 2 * from
  m.onBeforeCompile = s => { s.uniforms.rise = rise; s.uniforms.shown = shown; s.uniforms.span = { value: new THREE.Vector2(from, all) }; s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nuniform float rise, shown; uniform vec2 span;').replace('#include <alphamap_fragment>', '{ vec2 q = vec2( vAlphaMapUv.x, vAlphaMapUv.y + ( 1. - rise ) * 1.02 ); diffuseColor.a *= q.y > 1. || ( q.x - span.x ) / span.y > shown ? 0. : texture2D( alphaMap, q ).g; }') }; m.customProgramCacheKey = () => 'print'
  const mesh = new THREE.Mesh(geometry, m); mesh.receiveShadow = !shine; mesh.wide = wide * k; mesh.shown = shown; mesh.show = (r, a = 1) => { rise.value = r; m.opacity = a; mesh.visible = r > .001 && a > .001; return mesh }; return mesh
}
const fonts = {}
export const loadFonts = async list => { for (const [name, url] of Object.entries(list)) fonts[name] = opentype.parse(await (await fetch(url)).arrayBuffer()) }
export const cut = (text, height, depth, material, { font = 'display800', track = -.045, bevel = .03 } = {}) => {
  const f = fonts[font], k = height / f.unitsPerEm, out = group(); let x = 0; const list = f.stringToGlyphs(text)
  list.forEach((glyph, i) => {
    const path = new THREE.ShapePath(); for (const c of glyph.getPath(0, 0, height).commands) { if (c.type === 'M') path.moveTo(c.x, -c.y); else if (c.type === 'L') path.lineTo(c.x, -c.y); else if (c.type === 'Q') path.quadraticCurveTo(c.x1, -c.y1, c.x, -c.y); else if (c.type === 'C') path.bezierCurveTo(c.x1, -c.y1, c.x2, -c.y2, c.x, -c.y) }
    const shapes = path.toShapes(); if (shapes.length) { const g = new THREE.ExtrudeGeometry(shapes, { depth: depth - 2 * bevel, bevelSize: bevel * .5, bevelThickness: bevel, bevelSegments: 3, curveSegments: 10 }); g.translate(0, 0, bevel); const m = cast(new THREE.Mesh(g, material)); m.position.x = x; m.home = x; out.add(m) }
    x += (glyph.advanceWidth + (list[i + 1] ? f.getKerningValue(glyph, list[i + 1]) : 0)) * k + track * height
  }); out.wide = x - track * height; return out
}

// A clock with leaves that fall over. set(t, [[when, '1939'], …], how long a leaf falls)
export const flipClock = (digits, { ink = '#f4f6f6', body = '#15191b', colon = 2 } = {}) => {
  const CW = 1.12, CH = 1.72, GAP = .1, faces = new Map(), side = matte(body, { roughness: .42 }), out = group()
  const face = (d, top) => {
    const id = d + top; if (faces.has(id)) return faces.get(id); const c = document.createElement('canvas'); c.width = 336; c.height = 258; const g = c.getContext('2d'); g.fillStyle = body; g.fillRect(0, 0, 336, 258); const s = g.createLinearGradient(0, 0, 0, 258); if (top) { s.addColorStop(0, '#ffffff14'); s.addColorStop(1, '#ffffff04') } else { s.addColorStop(0, '#00000030'); s.addColorStop(1, '#ffffff08') } g.fillStyle = s; g.fillRect(0, 0, 336, 258)
    g.fillStyle = ink; g.font = fontOf(430, 'display', 700); g.textAlign = 'center'; g.fillText(d, 168, top ? 258 + 150 : 150); const map = new THREE.CanvasTexture(c); map.colorSpace = THREE.SRGBColorSpace; map.anisotropy = 16; const m = new THREE.MeshPhysicalMaterial({ map, roughness: .45, clearcoat: .3, clearcoatRoughness: .3, envMapIntensity: .6 }); faces.set(id, m); return m
  }
  const half = top => { const g = new THREE.PlaneGeometry(CW - .06, CH / 2 - .05); g.translate(0, (top ? 1 : -1) * (CH / 4), 0); return g }, tops = half(true), bottoms = half(false), slab = new RoundedBoxGeometry(CW, CH / 2 - .015, .07, 3, .03)
  const wide = digits * (CW + GAP) + (colon ? .42 : 0), cells = []; let x = -wide / 2 + CW / 2 + GAP / 2
  for (let i = 0; i < digits; i++) {
    if (i === colon && colon) { for (const y of [-.28, .28]) { const dot = cast(new THREE.Mesh(new THREE.SphereGeometry(.105, 24, 16), matte(ink))); dot.position.set(x - CW / 2 + .16, y, .1); dot.scale.z = .5; out.add(dot) } x += .42 }
    const cell = group(), leaf = group(), back = m => { m.receiveShadow = m.castShadow = true; return m }; cell.position.x = x; x += CW + GAP
    const up = back(new THREE.Mesh(slab, side)), down = back(new THREE.Mesh(slab, side)), blade = back(new THREE.Mesh(slab, side)); up.position.y = CH / 4; down.position.y = -CH / 4; blade.position.y = CH / 4
    const topFace = new THREE.Mesh(tops), lowFace = new THREE.Mesh(bottoms), leafFront = new THREE.Mesh(tops), leafBack = new THREE.Mesh(bottoms); for (const f of [topFace, lowFace, leafFront, leafBack]) f.receiveShadow = true; topFace.position.z = lowFace.position.z = .037; leafFront.position.z = .037; leafBack.position.z = -.037; leafBack.rotation.x = Math.PI; leaf.add(blade, leafFront, leafBack); leaf.position.z = .075; cell.add(up, down, topFace, lowFace, leaf); out.add(cell); cells.push({ topFace, lowFace, leaf, leafFront, leafBack })
  }
  const base = box(wide + .5, .3, 1.1, .1, side); base.position.set(0, -CH / 2 - .22, .1); const back = box(wide + .3, CH + .3, .22, .1, side); back.position.set(0, 0, -.17); out.add(base, back); out.high = CH / 2 + .37; out.wide = wide + .5
  out.set = (t, list, fall = .16) => cells.forEach((c, i) => {
    let now = 0; while (now + 1 < list.length && list[now + 1][0] <= t) now++; const d = list[now][1][i], was = list[Math.max(0, now - 1)][1][i], k = d === was ? 1 : clamp((t - list[now][0]) / fall), a = k < 1 ? k * k * (1.25 - .25 * k) : 1
    c.topFace.material = face(d, true); c.lowFace.material = face(a < 1 ? was : d, false); c.leafFront.material = face(was, true); c.leafBack.material = face(d, false); c.leaf.visible = k < 1; c.leaf.rotation.x = Math.PI * a
  }); return out
}
export { THREE, WALL }
