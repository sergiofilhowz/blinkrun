// The film about Playwright: grey is Playwright with Chromium.
import { already, B, BEAT, beatBack, box, breath, clamp, countIn, disc, download, ending, EYES, fans, fill, flutter, GREY, H, hash, HEAVY, home, INK, inOut, iris, joined, kick, lerp, less, LINE, lines, long, MUTE, oldTests, oneBinary, oneFile, opening, outCubic, over, part, pictures, race, sameCode, scene, shout, tunnel, TURN, W, WHITE, workers, write } from './kit.js'
const SPEC = `import { expect, test } from '@playwright/test'

test('blinkrun wins the race', async ({ page }) => {
  await page.goto('/')
  await page.locator('#again').click()
  await expect(page.locator('#na')).toHaveText('370')
  await expect(page.locator('#nb')).not.toHaveText('370')
})

test('a click on the eye changes its colour', async ({ page }) => {
  await page.goto('/')
  await page.locator('#eye').click()
})`.split('\n')
const US = workers(12), THEM = workers(3), WHO = 'Playwright with Chromium'

countIn('glacier')
opening('glacier', ['Your', 'Playwright', 'tests,'], ['in the', 'blink', 'of an eye'])

// The verse is grey: how it goes today
scene(8.93, 10.72, (g, t) => {
  fill(g, INK); const y0 = 60 - (t - 8.93) * 34
  for (let i = 0; i < 12; i++) {
    const y = y0 + i * 112, s = 41 + i * 37 + Math.floor(t * 2 + hash(i)), a = t * (1.5 + hash(i)) + i
    box(g, 1010, y, 1000, 94, 18, '#171c1f'); g.strokeStyle = '#434d52'; g.lineWidth = 5; g.beginPath(); g.arc(1066, y + 47, 17, 0, TURN); g.stroke(); g.strokeStyle = MUTE; g.beginPath(); g.arc(1066, y + 47, 17, a, a + 1.3); g.stroke()
    write(g, `End-to-end, part ${i + 1} of 12`, 1110, y + 58, 32, { font: 'sans', color: '#cfd6d8' }); write(g, 'Queued', 1562, y + 58, 32, { font: 'sans', weight: 600, color: MUTE }); write(g, `${Math.floor(s / 60) + 9}:${String(s % 60).padStart(2, '0')}`, 1840, y + 58, 32, { font: 'mono', color: MUTE, align: 'right' })
  }
  const s = g.createLinearGradient(0, 0, 0, H); s.addColorStop(0, INK); s.addColorStop(.28, '#0c0f1100'); s.addColorStop(.72, '#0c0f1100'); s.addColorStop(1, INK); g.fillStyle = s; g.fillRect(0, 0, W, H)
  lines(g, t, [[['Coffee’s', 8.96]], [['cold,', 9.66]], [['still in', 9.87]], [['the queue', 10.32]]], 120, 330, 180, { color: '#e4e9ea' })
})
scene(10.72, 12.58, (g, t) => {
  fill(g, WHITE); const n = (t - 10.72) / (BEAT / 2), x = lerp(-420, 330, (Math.floor(n) + inOut(clamp(n % 1 * 1.5))) / 8)
  disc(g, x, 560, HEAVY, LINE); g.save(); g.translate(x, 560); g.rotate((x - 330) / HEAVY * .5); write(g, '639 MB', 150, 20, 150, { align: 'center', color: INK }); write(g, 'Playwright with Chromium, on disk', 150, 84, 34, { font: 'sans', align: 'center', color: '#414a4e' }); g.restore()
  lines(g, t, [[['Heavy', 10.75]], [['browser,', 11.26]], [['crawling', 11.7]], [['through', 12.2]]], 1080, 330, 190, { color: INK })
})
fans(12.58)
long(THEM, true, `${WHO}, 3 workers`)
oneFile('glacier', { ring: true })
download('glacier')
flutter('copper')

// The chorus is in colour
shout(B(48), 24.42, B(51), 'copper', 3600)
already('copper', US, true, '370 tests passed')
oldTests('copper', 'site.spec.ts', SPEC)
tunnel('violet')
shout(30.6, B(64.9), B(67), 'moss', 1700)
scene(B(67), B(70), (g, t) => {
  fill(g, WHITE); const c = EYES.moss, big = 410, small = big * Math.sqrt(170 / 830), land = outCubic(part(t, B(67), B(67) + .3)), rise = inOut(part(t, 32.9, 34.25)), sway = Math.sin((t - 32.8) * 4) * 14
  disc(g, 1450, lerp(200, 740, land), big, LINE); write(g, '830 MB', 1450, lerp(200, 740, land) + 20, 130, { align: 'center', color: INK }); write(g, 'Playwright with Chromium', 1450, lerp(200, 740, land) + 78, 32, { font: 'sans', align: 'center', color: '#414a4e' })
  const y = lerp(840, 260, rise), x = 1010 + sway; disc(g, x, y, small, c.deep); write(g, '170 MB', x, y + 14, 74, { align: 'center' }); write(g, 'blinkrun', x, y + 60, 32, { font: 'sans', weight: 600, align: 'center' })
  lines(g, t, [[['Light', 32.92]], [['as they', 33.2]], [['come', 33.86]]], 120, 400, 210, { color: INK }); write(g, 'Memory of each worker', 126, 930, 36, { font: 'sans', color: GREY, alpha: part(t, 32.85, 33) })
})
oneBinary('glacier', { parts: [['Runner', -300, -210, 98], ['Worker', -330, 150, 98], ['Browser', 0, 40, 118], ['Page', 260, -270, 92], ['GPU', 330, -10, 86], ['Network', 250, 250, 104]], talk: [[0, 1], [1, 2], [2, 3], [2, 4], [2, 5]], rings: ['Network', 'Layout', 'Page'], centre: 'Your test', note: 'One process holds your test, the page and the network' })
breath('glacier', ['One real product’s', 'end-to-end suite'], '370 tests, 4 CPUs, trace and video on')
less(41.62, 43.24, B(91.45), 'violet', [['Less', 41.66], ['CPU', 42.36]], '935 s', '157 s', 935, 157, 'CPU for the suite', WHO)
less(B(91.45), 45.08, 45.86, 'copper', [['Less', B(91.45) + .08], ['to load', 44.44]], '639 MB', '41 MB', 639, 41, 'On disk', WHO)
scene(45.86, 47.33, (g, t) => {
  fill(g, EYES.moss.field); const ours = t < 46.7 || t >= 47.04, w = 1150, h = w * 626 / 1200, x = 680, y = 246
  g.save(); g.shadowColor = '#000a'; g.shadowBlur = 80; g.shadowOffsetY = 30; box(g, x, y - 66, w, h + 66, 24, '#e7ebec'); g.restore()
  g.save(); g.beginPath(); g.roundRect(x, y - 66, w, h + 66, 24); g.clip(); g.imageSmoothingQuality = 'high'; g.drawImage(pictures[ours ? 'blinkrun' : 'chromium'], x, y, w, h); g.restore()
  for (let i = 0; i < 3; i++) disc(g, x + 36 + i * 27, y - 33, 8, '#b6c0c4'); write(g, ours ? 'Drawn by blinkrun' : 'Drawn by Chromium 145', x + 128, y - 22, 32, { font: 'sans', weight: 600, color: ours ? EYES.moss.deep : '#38424a' })
  lines(g, t, [[['Same', 45.92]], [['tests', 46.06]]], 110, 480, 190); write(g, 'One page, 99.86% of its pixels identical', x + 4, y + h + 80, 42, { font: 'sans', weight: 600, color: EYES.moss.iris, alpha: part(t, 46.1, 46.3) })
})
sameCode('glacier', 'site.spec.ts', SPEC, g => { write(g, '$ ', -620, 45, 130, { font: 'mono', color: EYES.glacier.iris }); write(g, 'blinkrun', -464, 45, 130, { font: 'mono', weight: 600 }); write(g, 'test', 238, 45, 130, { font: 'mono', weight: 600 }); return 566 })

// Fifty-nine seconds
scene(B(102), 51.18, (g, t) => {
  fill(g, '#000'); const k = part(t, B(102), 50.02), n = Math.round(59 * outCubic(k)), hit = Math.exp(-Math.max(0, t - 50.02) * 9) * (k >= 1)
  race(g, 'glacier', 1430, 430, 390 * (1 + .015 * hit), US, outCubic(k)); write(g, String(n), 90, 610, 720, { color: EYES.glacier.iris, weight: 800 }); write(g, 'seconds', 118, 780, 150, { alpha: part(t, 50.02, 50.12) })
  const them = part(t, 50.4, 50.6); write(g, 'Playwright with Chromium: 311 seconds', 120, 936, 70, { weight: 500, color: '#b4bec2', alpha: them })
  write(g, 'The same suite on the same machine, December 28, 2026: blinkrun with 12 workers, mean of three rounds; Playwright 1.58.2 with 3, the better of two.', W / 2, 1024, 26, { font: 'sans', color: MUTE, align: 'center', alpha: part(t, 49, 49.2) })
})
joined('glacier')
beatBack(['copper', 'moss', 'violet', 'glacier'], 'Your Playwright tests, in the blink of an eye')
scene(B(112), B(116), (g, t) => {
  const c = EYES.moss, u = t - B(112); fill(g, c.field); lines(g, t, [[['Android tests', B(112)]], [['too, without', B(112.5)]], [['the emulator', B(113)]]], 120, 390, 160)
  box(g, 120, 780, 870, 92, 18, '#ffffff14'); write(g, 'blinkrun android test app.apk tests.apk', 152, 838, 34, { font: 'mono', alpha: part(t, B(113.5), B(114)) })
  for (let i = 0; i < 8; i++) { const k = over(part(u, .1 + i * BEAT / 4, .34 + i * BEAT / 4)); if (k <= 0) continue; const w = 156, h = 330, x = 1150 + i % 4 * 180, y = 180 + Math.floor(i / 4) * 366; g.save(); g.translate(x + w / 2, y + h / 2); g.scale(k, k); box(g, -w / 2, -h / 2, w, h, 26, '#0a0d0f'); g.strokeStyle = '#ffffff66'; g.lineWidth = 2; g.stroke(); g.beginPath(); g.roundRect(-w / 2 + 8, -h / 2 + 8, w - 16, h - 16, 19); g.clip(); iris(g, 'moss', 0, 0, 215 + 8 * kick(t), { turn: i * .8 + u * .2 }); g.restore() }
})
home('glacier', ['Same files,', 'new command'], 'Free and open source, for Linux on x86-64')
ending('glacier')
