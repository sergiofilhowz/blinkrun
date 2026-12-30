import { devices, expect, test } from '@playwright/test';
import { say } from './say';

// What the hands do, event by event: each kind of input on a page that notes all it hears. Not `scroll`, which comes with a frame, before or
// after the rest; nor `select`, which Chromium tells again whenever something else is pressed.
const markup = `<!doctype html><style>body { margin: 0; font: 16px/20px monospace } div, button, input, textarea { box-sizing: border-box; margin: 0; padding: 0; border: 0 }
  #far { margin-top: 2000px; width: 100px; height: 40px } #box { width: 200px; height: 100px; background: silver } #list { width: 200px; height: 100px; overflow: auto } #list div { height: 600px; width: 500px }</style>
  <div id="box" tabindex="0"><button id="in" style="width: 50px; height: 20px">in</button> some words to choose</div><input id="field" value="one two three" style="width: 200px; height: 20px; display: block">
  <div id="list"><div id="long">long</div></div><label id="label" style="display: block; height: 20px">a label <input id="check" type="checkbox"></label><div id="far">far</div>`;
const kinds = 'pointerover pointerenter pointerdown pointermove pointerup pointercancel pointerout pointerleave mouseover mouseenter mousedown mousemove mouseup mouseout mouseleave click dblclick auxclick contextmenu wheel touchstart touchmove touchend touchcancel focusin focusout focus blur input change'.split(' ');
async function open(page: any) {
  await page.setContent(markup);
  await page.evaluate((kinds: string[]) => {
    const w = window as any, name = (n: any) => n === document ? 'document' : n === window ? 'window' : n?.id || n?.localName || String(n); w.heard = [];
    for (const kind of kinds) window.addEventListener(kind, (e: any) => {
      if (e.eventPhase === 1 && !e.bubbles && e.target !== window && /enter|leave/.test(kind)) { /* One for each element. */ }
      const more = [e.detail, e.button, e.buttons, e.clientX, e.clientY, e.pointerType, e.pressure, e.width, e.isPrimary, e.relatedTarget === undefined ? undefined : name(e.relatedTarget), e.deltaX, e.deltaY, e.deltaMode, e.touches?.length, e.changedTouches?.length,
        [e.ctrlKey && 'c', e.shiftKey && 's', e.altKey && 'a', e.metaKey && 'm'].filter(Boolean).join('')];
      w.heard.push(`${kind} ${name(e.target)} ${more.map(v => v === undefined ? '-' : v).join(' ')}${e.isTrusted ? '' : ' made'}${e.cancelable ? '' : ' sure'}${e.composed ? '' : ' inside'}`);
    }, { capture: true, passive: true });
  }, kinds);
}
const heard = (page: any) => page.evaluate(async () => { await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done))); const w = window as any, all = w.heard; w.heard = []; return '\n    ' + all.join('\n    '); });
const does = (page: any) => async (what: string, how: () => any) => {
  await say(what, async () => (await how()) ?? null);
  console.log((await heard(page)).slice(1));
};
const sel = (page: any) => page.evaluate(() => { const f = document.activeElement as any; return [String(getSelection()), f?.id ?? '', f?.selectionStart ?? null, f?.selectionEnd ?? null]; });

test('mouse', async ({ page }) => {
  await open(page); const it = does(page);
  await it('dblclick', () => page.locator('#in').dblclick());
  await it('dblclick on words', async () => { await page.locator('#box').dblclick({ position: { x: 70, y: 10 } }); return sel(page); });
  await it('dblclick in a field', async () => { await page.locator('#field').dblclick({ position: { x: 45, y: 10 } }); return sel(page); });
  await it('to there with Shift', async () => { await page.locator('#field').click({ position: { x: 95, y: 10 }, modifiers: ['Shift'] }); return sel(page); });
  await it('three clicks', async () => { await page.locator('#field').click({ clickCount: 3, position: { x: 5, y: 5 } }); return sel(page); });
  await it('right button', () => page.locator('#in').click({ button: 'right' }));
  await it('middle button', () => page.locator('#in').click({ button: 'middle' }));
  await it('mouse.dblclick', () => page.mouse.dblclick(10, 10));
  await it('mouse.click thrice', () => page.mouse.click(10, 10, { clickCount: 3 }));
  await it('a label', () => page.locator('#label').click({ position: { x: 5, y: 5 } }));
  await it('hover', () => page.locator('#box').hover({ position: { x: 100, y: 80 } }));
  await it('two buttons', async () => { await page.mouse.down(); await page.mouse.down({ button: 'right' }); await page.mouse.move(110, 85); await page.mouse.up(); await page.mouse.up({ button: 'right' }); });
  await it('outside', () => page.mouse.move(700, 700));
  await it('forced', () => page.locator('#in').click({ force: true, noWaitAfter: true, delay: 20 }));
});

test('wheel', async ({ page }) => {
  await open(page); const it = does(page), at = () => page.evaluate(() => { const l = document.querySelector('#list')!; return [scrollX, scrollY, l.scrollLeft, l.scrollTop]; });
  const settled = async () => { let last = ''; await expect.poll(async () => { const now = JSON.stringify(await at()), same = now === last; last = now; return same; }, { intervals: [120] }).toBe(true); return at(); };
  const wheels = async (events: any) => (await events).split('\n').filter((l: string) => /wheel/.test(l)).join('\n').replace(/wheel \w+/g, 'wheel');
  const go = (what: string, x: number, y: number, how: () => Promise<any>) => say(what, async () => { await page.mouse.move(x, y); await heard(page); await how(); const place = await settled(); console.log(await wheels(heard(page))); return place; });
  await go('in the list', 50, 150, () => page.mouse.wheel(0, 100));
  await go('sideways', 50, 150, () => page.mouse.wheel(60, 0));
  await go('to its end', 50, 150, () => page.mouse.wheel(0, 5000));
  await go('past its end', 50, 150, () => page.mouse.wheel(0, 200));
  await go('on the page', 50, 50, () => page.mouse.wheel(0, 300));
  await go('back', 50, 50, () => page.mouse.wheel(0, -1000));
  await page.evaluate(() => addEventListener('wheel', e => e.preventDefault(), { passive: false }));
  await go('prevented', 50, 50, () => page.mouse.wheel(0, 300));
  await it('scrollIntoViewIfNeeded', async () => { await page.locator('#far').scrollIntoViewIfNeeded(); const first = await at(); await page.locator('#far').scrollIntoViewIfNeeded(); return [first, await at()]; });
  await it('a click scrolls', async () => { await page.locator('#in').click(); return at(); });
});

test('made events', async ({ page }) => {
  await open(page); const it = does(page);
  await it('dispatchEvent click', () => page.locator('#in').dispatchEvent('click'));
  await it('mouse with words', () => page.locator('#in').dispatchEvent('mousedown', { button: 2, clientX: 5, bubbles: false, shiftKey: true }));
  await it('pointer', () => page.dispatchEvent('#box', 'pointerdown', { pointerType: 'pen', pressure: 0.5 }));
  await it('touch', () => page.dispatchEvent('#box', 'touchstart', { touches: [{ identifier: 1, clientX: 3, clientY: 4 }], changedTouches: [{ identifier: 1, clientX: 3, clientY: 4 }] }));
  await it('wheel', () => page.dispatchEvent('#list', 'wheel', { deltaY: 40 }));
  await it('one of its own', () => page.locator('#in').dispatchEvent('scroll', { detail: 1 }));
  await it('focus and blur', async () => { await page.locator('#field').focus(); const on = await sel(page); await page.locator('#field').blur(); return [on, await sel(page)]; });
  await it('selectText', async () => { await page.locator('#field').selectText(); return sel(page); });
  await it('dragTo', () => page.locator('#in').dragTo(page.locator('#list'), { sourcePosition: { x: 5, y: 5 }, targetPosition: { x: 50, y: 50 } }));
});

test('fingers', async ({ browser }) => {
  const context = await browser.newContext({ hasTouch: true, viewport: { width: 400, height: 600 } }), page = await context.newPage();
  await open(page); const it = does(page);
  await it('tap', () => page.locator('#in').tap());
  await it('tap a field', async () => { await page.tap('#field', { position: { x: 45, y: 5 } }); return sel(page); });
  await it('tap a label', async () => { await page.locator('#label').tap({ position: { x: 5, y: 5 } }); return page.locator('#check').isChecked(); });
  await it('touchscreen.tap', () => page.touchscreen.tap(150, 80));
  await it('with keys', () => page.locator('#in').tap({ modifiers: ['Shift', 'Alt'] }));
  await it('prevented', async () => { await page.evaluate(() => document.querySelector('#in')!.addEventListener('touchstart', e => e.preventDefault())); await page.locator('#in').tap(); });
  await it('far away', async () => { await page.locator('#far').tap(); return page.evaluate(() => scrollY); });
  await context.close();
  const mouse = await browser.newContext(), other = await mouse.newPage(); await open(other);
  await say('without touch', () => other.locator('#in').tap());
  await say('its touchscreen', () => other.touchscreen.tap(5, 5));
  await mouse.close();
  const phone = await browser.newContext(devices['Pixel 5']), third = await phone.newPage(); await open(third);
  await does(third)('a click of a phone', () => third.locator('#in').click());
  await phone.close();
});
