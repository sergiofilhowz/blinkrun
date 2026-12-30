import { test, expect } from '@playwright/test';

// The page measures in a frame where things can be dropped, as dnd-kit does: between the moves of dragTo a frame has to pass.
test('what a page prepares in a frame is there for the drop', async ({ page }) => {
  await page.setContent(`<!doctype html><style>div{width:200px;height:40px;margin:10px;background:#eee}</style><div id=a>a</div><div id=b>b</div><script>
    let held = false, places = null, over = '';
    a.addEventListener('pointerdown', () => { held = true; requestAnimationFrame(() => { places = b.getBoundingClientRect(); }); });
    addEventListener('pointermove', e => { if (held) requestAnimationFrame(() => { over = places && e.clientY > places.top ? 'b' : ''; }); });
    addEventListener('pointerup', () => { document.title = 'dropped on ' + (over || 'nothing'); held = false; });</script>`);
  await page.locator('#a').dragTo(page.locator('#b'));
  expect(await page.title()).toBe('dropped on b');
});
