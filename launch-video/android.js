// The film about Android: grey is the emulator. The song is android-song.sh's, one bar shorter, so the film skips the bar that is gone.
import { already, B, BEAT, beatBack, box, breath, countIn, disc, download, ending, EYES, fans, fill, film, flutter, GREY, H, home, INK, inOut, iris, joined, kick, lerp, less, LINE, lines, long, MUTE, N, oldTests, oneBinary, oneFile, opening, outCubic, over, part, race, sameCode, scene, shout, tunnel, W, WHITE, wide, workers, write } from './kit.js'
const SPEC = `@RunWith(AndroidJUnit4::class)
class CartTest {
  @get:Rule
  val app = createAndroidComposeRule<CartActivity>()

  @Test
  fun addsOne() {
    app.onNodeWithText("Add to cart")
      .performClick()
    app.onNodeWithTag("count")
      .assertTextEquals("1")
  }
}`.split('\n')
const CLASSES = 33, US = workers(1), THEM = workers(1), WHO = 'the emulator', of33 = done => String(Math.floor(done * CLASSES / N))
const CREW = workers(12), BAR = 4 * BEAT, CUT = 10.665; film.length = 60 - BAR; film.at = t => t < CUT ? t : t + BAR

// A phone in the middle of x, y; what `screen` paints is cut to the glass.
const phone = (g, x, y, h, body, edge, screen) => {
  const w = h * .48, rim = h * .022; g.save(); g.translate(x, y); box(g, -w / 2, -h / 2, w, h, h * .075, body); g.strokeStyle = edge; g.lineWidth = Math.max(1.5, h * .006); g.stroke()
  if (screen) { g.beginPath(); g.roundRect(-w / 2 + rim, -h / 2 + rim, w - 2 * rim, h - 2 * rim, h * .056); g.clip(); screen(w, h) } g.restore()
}

countIn('moss')
opening('moss', ['Your', 'Android', 'tests,'], ['in the', 'blink', 'of an eye'], 'android tests, no emulator')

// The verse is grey: how it goes today
const WAITING = ['CartTest', 'LoginTest', 'SearchTest', 'CheckoutTest', 'ProfileTest', 'SettingsTest', 'PhotosTest', 'OrdersTest', 'InboxTest', 'MapTest', 'ShareTest', 'HelpTest']
scene(8.93, 10.72, (g, t) => {
  fill(g, INK); const y0 = 60 - (t - 8.93) * 34, s = g.createLinearGradient(0, 0, 0, H)
  WAITING.forEach((name, i) => { const y = y0 + i * 112; box(g, 1470, y, 600, 94, 18, '#171c1f'); write(g, name, 1506, y + 58, 32, { font: 'sans', color: '#cfd6d8' }); write(g, 'Waiting', 1868, y + 58, 32, { font: 'sans', weight: 600, color: MUTE, align: 'right' }) })
  s.addColorStop(0, INK); s.addColorStop(.28, '#0c0f1100'); s.addColorStop(.72, '#0c0f1100'); s.addColorStop(1, INK); g.fillStyle = s; g.fillRect(1460, 0, 460, H)
  phone(g, 1230, 520, 800, '#171c1f', '#434d52', () => { for (let i = 0; i < 3; i++) disc(g, (i - 1) * 46, -170, 11 + 5 * Math.sin(t * 9 - i * .9), MUTE); write(g, `${Math.round(64 * part(t, 8.96, 10.55))} s`, 0, 40, 132, { align: 'center', color: '#e4e9ea' }); write(g, 'Emulator starting', 0, 110, 32, { font: 'sans', align: 'center', color: MUTE }) })
  lines(g, t, [[['Coffee’s', 8.96]], [['cold,', 9.66]], [['still in', 9.87]], [['the queue', 10.32]]], 120, 330, 180, { color: '#e4e9ea' })
  write(g, '64 s until the first test can run', 126, 1000, 38, { font: 'sans', color: MUTE, alpha: part(t, 9.3, 9.5) })
})
fans(12.5, 'One emulator after 21 test classes: 9 GB')
long(THEM, of33, 'The same 33 test classes, on the emulator')
oneFile('moss', { note: 'No emulator, no KVM, no root' })
download('moss')
flutter('moss')

// The chorus is in colour
shout(B(48), 24.42, B(51), 'moss', 3600)
already('moss', US, of33, 'All 33 test classes')
oldTests('moss', 'CartTest.kt', SPEC)
tunnel('glacier')
shout(30.6, B(64.9), B(67), 'copper', 1700)
// Areas to scale: 5 GB and eight times 0.2
scene(B(67), B(70), (g, t) => {
  fill(g, WHITE); const c = EYES.moss, big = 880, small = big * Math.sqrt(.2 / 5), land = outCubic(part(t, B(67), B(67) + .3))
  phone(g, 1630, lerp(60, 540, land), big, LINE, '#b9c3c5', () => { write(g, '5 GB', 0, 10, 150, { align: 'center', color: INK }); write(g, 'One emulator', 0, 70, 36, { font: 'sans', align: 'center', color: '#414a4e' }) })
  for (let i = 0; i < 8; i++) { const k = over(part(t, 32.95 + i * .06, 33.25 + i * .06)), rise = inOut(part(t, 32.95 + i * .06, 34.1 + i * .02)); if (k > 0) phone(g, 930 + i % 4 * 118, lerp(285, 240, rise) + Math.floor(i / 4) * 206 + Math.sin(t * 4 + i * .8) * 7, small * k, '#04120a', c.deep, (w, h) => iris(g, 'moss', 0, 0, h * .66, { turn: i * .8 + t * .2 })) }
  const a = part(t, 33.1, 33.3); write(g, '1.6 GB', 1107, 745, 130, { align: 'center', color: c.deep, alpha: a }); write(g, 'Eight blinkrun devices', 1107, 803, 36, { font: 'sans', weight: 600, align: 'center', color: INK, alpha: a })
  lines(g, t, [[['Light', 32.92]], [['as they', 33.2]], [['come', 33.86]]], 120, 400, 210, { color: INK }); write(g, 'Memory: the area of each phone is what it takes', 126, 1000, 36, { font: 'sans', color: GREY, alpha: part(t, 32.85, 33) })
})
oneBinary('moss', {
  parts: [['Kernel', -300, -210, 104], ['system_server', -330, 150, 130], ['Your app', 0, 40, 118], ['Play services', 260, -270, 116], ['Launcher', 330, -10, 98], ['SurfaceFlinger', 250, 250, 130]], talk: [[0, 1], [1, 2], [2, 5], [2, 3], [1, 4], [4, 5]],
  size: 31, rings: ['Skia', 'Framework', 'ART'], centre: 'Your app', note: 'One Linux process, around the real Android 36 of your own SDK'
})
breath('moss', ['The same 33', 'test classes'], 'The same APKs, one class after another')
less(41.62, 43.24, B(91.45), 'violet', [['Less', 41.66], ['CPU', 42.36]], '3,868 s', '42 s', 3868, 42, 'CPU for the 33 classes', WHO)
less(B(91.45), 45.08, 45.86, 'copper', [['Less', B(91.45) + .08], ['to load', 44.44]], '64 s', 'under 1 s', 64, 1, 'Until the first test can run', WHO)
scene(45.86, 47.33, (g, t) => {
  const c = EYES.moss, ours = t < 46.7 || t >= 47.04, x = 740, y = 190, w = 1080, h = 610; fill(g, c.field)
  g.save(); g.shadowColor = '#000a'; g.shadowBlur = 80; g.shadowOffsetY = 30; box(g, x, y, w, h, 24, '#0e1214'); g.restore(); g.fillStyle = '#ffffff17'; g.fillRect(x, y + 78, w, 2); for (let i = 0; i < 3; i++) disc(g, x + 38 + i * 28, y + 40, 8, '#ffffff30')
  write(g, ours ? 'On blinkrun' : 'On the emulator', x + 134, y + 51, 32, { font: 'sans', weight: 600, color: ours ? c.iris : '#cfd6d8' })
  ;['app.apk', 'tests.apk'].forEach((name, i) => { const fy = y + 160 + i * 200; g.fillStyle = '#ffffff1c'; g.beginPath(); g.moveTo(x + 60, fy); g.lineTo(x + 128, fy); g.lineTo(x + 160, fy + 32); g.lineTo(x + 160, fy + 130); g.lineTo(x + 60, fy + 130); g.fill(); write(g, name, x + 200, fy + 92, 76, { font: 'mono', weight: 600 }) })
  phone(g, x + 880, y + 345, 440, ours ? '#0a0d0f' : '#171c1f', ours ? c.iris : '#5a6468', (w, h) => ours ? iris(g, 'moss', 0, 0, h * .66, { turn: t * .4 }) : iris(g, 'grey', 0, 0, h * .66, { turn: t * .4 }))
  lines(g, t, [[['Same', 45.92]], [['tests', 46.06]]], 110, 480, 190); write(g, 'The two APKs of your build, as they are.', x + 4, y + h + 78, 42, { font: 'sans', weight: 600, color: c.iris, alpha: part(t, 46.1, 46.3) }); write(g, 'The emulator stays the judge: keep a run on it, every night.', x + 4, y + h + 132, 36, { font: 'sans', color: '#d6dddf', alpha: part(t, 46.1, 46.3) })
})
sameCode('moss', 'CartTest.kt', SPEC, g => { g.scale(.5, .5); const o = { font: 'mono', weight: 600 }; write(g, '$ ', -1620, 45, 130, { font: 'mono', color: EYES.moss.iris }); write(g, 'blinkrun android test app.apk tests.apk', -1464, 45, 130, o); return -1464 + wide(g, 'blinkrun android test app.apk tests.apk', 130, o) + 30 })

// Already done
scene(B(102), 51.18, (g, t) => {
  fill(g, '#000'); const k = part(t, B(102), 50.24), n = Math.round(128 * outCubic(k)), hit = Math.exp(-Math.max(0, t - 50.24) * 9) * (k >= 1)
  race(g, 'moss', 1540, 400, 310 * (1 + .015 * hit), US, outCubic(k), { count: of33 }); write(g, `${Math.floor(n / 60)}:${String(n % 60).padStart(2, '0')}`, 96, 560, 560, { color: EYES.moss.iris, weight: 800 }); write(g, '33 test classes', 122, 720, 130, { alpha: part(t, 50.24, 50.34) })
  write(g, 'The emulator: 19 minutes 39 seconds', 122, 880, 70, { weight: 500, color: '#b4bec2', alpha: part(t, 50.4, 50.6) })
  const small = { font: 'sans', color: MUTE, align: 'center', alpha: part(t, 49, 49.2) }; write(g, 'The same APKs, one class after another, December 28, 2026, on a machine that was busy with other work both times.', W / 2, 984, 26, small); write(g, 'On an idle one the emulator would be faster and the difference smaller.', W / 2, 1022, 26, small)
})
joined('moss')
beatBack(['moss', 'copper', 'glacier', 'moss'], 'Your Android tests, without the emulator')
scene(B(112), B(116), (g, t) => {
  const u = t - B(112); fill(g, EYES.glacier.field); lines(g, t, [[['Playwright', B(112)]], [['tests too, in', B(112.5)]], [['one binary', B(113)]]], 120, 390, 160)
  const a = part(t, B(113.5), B(114)); box(g, 120, 780, 870, 92, 18, '#ffffff14'); write(g, 'blinkrun test', 152, 838, 34, { font: 'mono', alpha: a }); write(g, '59 s for 370 tests; 311 s with Playwright and Chromium', 126, 940, 34, { font: 'sans', color: '#d6dddf', alpha: a })
  race(g, 'glacier', 1430, 540, 400 * (1 + .01 * kick(t)), CREW, outCubic(part(u, .05, 1.3)))
})
home('moss', ['Same APKs,', 'new command'], 'Android 36 on Linux x86-64, MIT licence')
ending('moss')
