import { test } from '@playwright/test';
import { say } from './say';
// Ends of motions, closes of dialogs and events of elements that leave, while the test looks every few ms as a waiting step does.
const html = `<!doctype html><style>
  @keyframes out { to { opacity: 0 } } .a.gone { animation: out 80ms } .t { transition: opacity 80ms } .t.gone { opacity: 0 }
  dialog { transition: opacity 80ms, display 80ms allow-discrete } dialog:not([open]) { opacity: 0 }
</style><body><script>
  window.log = [];
  function make(kind) {
    const d = document.createElement(kind === 'dialog' ? 'dialog' : 'div'); d.textContent = kind; d.className = kind === 'animation' ? 'a' : 't';
    for (const k of ['animationstart', 'animationend', 'animationcancel', 'transitionend', 'transitioncancel', 'close', 'toggle', 'blur']) d.addEventListener(k, e => log.push(e.type));
    const b = document.createElement('button'); b.textContent = 'x'; d.append(b); b.addEventListener('blur', () => log.push('button blur'));
    document.body.append(d); window.d = d; if (kind === 'dialog') d.showModal();
    b.focus(); log.length = 0;
  }
  function leave(kind) { if (kind === 'dialog') d.close(); else d.classList.add('gone'); }
</script>`;
for (const kind of ['animation', 'transition', 'dialog']) test(kind, async ({ page }) => {
  test.setTimeout(60000);
  await page.setContent(html);
  const seen = new Map<string, number>();
  for (let i = 0; i < 25; i++) {
    await page.evaluate(k => { (window as any).make(k); }, kind);
    await page.waitForTimeout(30);
    await page.evaluate(k => { (window as any).leave(k); }, kind);
    const until = Date.now() + 200;
    while (Date.now() < until) await page.evaluate(() => { const d = (window as any).d; return [getComputedStyle(d).opacity, d.getBoundingClientRect().width]; });
    const how = await page.evaluate(() => { const s = (window as any).log.sort().join(); (window as any).d.remove(); return s; });
    seen.set(how, (seen.get(how) ?? 0) + 1);
  }
  await say(kind, () => [...seen]);
});
test('removed while it goes', async ({ page }) => {
  await page.setContent(html);
  const seen = new Map<string, number>();
  for (let i = 0; i < 8; i++) for (const kind of ['animation', 'transition']) {
    await page.evaluate(k => { (window as any).make(k); }, kind); await page.waitForTimeout(30);
    await page.evaluate(k => { (window as any).leave(k); }, kind); await page.waitForTimeout(40);
    await page.evaluate(() => (window as any).d.remove());
    const until = Date.now() + 120; while (Date.now() < until) await page.evaluate(() => document.body.getBoundingClientRect().width);
    const how = kind + ': ' + await page.evaluate(() => (window as any).log.join()); seen.set(how, (seen.get(how) ?? 0) + 1);
  }
  await say('removed', () => [...seen].sort());
});
