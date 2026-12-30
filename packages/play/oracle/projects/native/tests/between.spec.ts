import { test } from '@playwright/test';

// What of a page runs between the parts of a click, of a key and of typing, and between the moves of a drag.

const acts: Record<string, (p: any) => Promise<any>> = {
  click: p => p.locator('#b').click(), dblclick: p => p.locator('#b').dblclick(), right: p => p.locator('#b').click({ button: 'right' }),
  press: p => p.locator('#i').press('a'), type: p => p.locator('#i').pressSequentially('ab'), combo: p => p.locator('#i').press('Shift+ArrowLeft'),
  keyboard: async p => { await p.locator('#i').focus(); await p.keyboard.type('ab'); }, check: p => p.locator('#k').check(),
  drag: p => p.locator('#b').dragTo(p.locator('#k')),
};
for (const name in acts) test(name, async ({ page }) => {
  const all: Record<string, number> = {};
  for (let i = 0; i < 8; i++) {
    await page.setContent(`<button id=b style="width:90px;height:30px">b</button><input id=i value=zz><input type=checkbox id=k><script>{window.out=[];let n=0;const say=x=>out.push(x);
      for (const t of ['mousemove','pointermove','mousedown','mouseup','click','dblclick','contextmenu','touchstart','touchend','keydown','keyup','input']) addEventListener(t, e => { const id = t + ++n; say(t); if (t.endsWith('move')) { requestAnimationFrame(() => say('raf<' + t)); return; }
        setTimeout(() => say('t0<' + id), 0); requestAnimationFrame(() => say('raf<' + id)); const c = new MessageChannel(); c.port1.onmessage = () => say('msg<' + id); c.port2.postMessage(0); }, true); }</script>`);
    await page.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))));
    await acts[name](page); await page.waitForTimeout(60);
    // What ran before the last event that a hand made.
    const out = await page.evaluate('out') as string[]; let last = 0; out.forEach((x, i) => { if (!x.includes('<')) last = i; });
    const key = out.slice(0, last + 1).join(' '); all[key] = (all[key] ?? 0) + 1;
  }
  // Now and then a frame falls in between in Chromium: what comes most often counts.
  console.log(`${name}: ${Object.entries(all).sort((a, b) => b[1] - a[1])[0][0]}`);
});
