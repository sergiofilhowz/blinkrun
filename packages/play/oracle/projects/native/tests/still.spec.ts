import { test } from '@playwright/test';
const html = (how: string) => `<!doctype html><style>button{width:200px;height:40px}#drawer{position:fixed;right:0;top:0;width:300px;height:400px;background:#eee}
#drawer.in{animation:i .5s ${how}}@keyframes i{from{transform:translateX(300px)}} #drawer.tr{transform:translateX(300px);transition:transform .5s} #drawer.tr.on{transform:none}</style>
<button id=o onclick="${how === 'transition' ? "drawer.hidden=false;drawer.className='tr';drawer.offsetWidth;drawer.className='tr on'" : "drawer.hidden=false;drawer.className='in'"}">open</button><div id=drawer hidden><button id=c onclick="const r=drawer.getBoundingClientRect();out='drawer at '+Math.round(r.x)+', mouse at '+event.clientX">close</button></div>`;
// A click waits until what an animation or a transition moves stands still.
test('a click hits what has moved in', async ({ page }) => {
  for (const how of ['ease', 'linear', 'ease-in', 'ease-out', 'transition']) for (const wait of [0, 100]) {
    await page.setContent(html(how));
    await page.click('#o'); await page.waitForTimeout(wait); await page.click('#c');
    console.log('@@', how, wait, await page.evaluate(() => (window as any).out as string));
  }
});

// Files that a test makes up are put in by a script, those of the disk are chosen as a person does.
test('whose events files make', async ({ page }) => {
  const heard = () => page.evaluate(() => { const w = window as any, said = w.said; w.said = []; return [said, [...(document.querySelector('#f') as HTMLInputElement).files!].map(f => [f.name, f.type, f.size])]; });
  await page.setContent(`<label id=l>x<input type=file id=f multiple></label><input type=file id=d webkitdirectory><script>window.said = [];
    for (const t of ['input', 'change', 'click', 'focus', 'mousedown']) addEventListener(t, e => said.push([t, e.isTrusted, e.bubbles, e.composed, e.constructor.name, e.target.id, e.target.files?.length]), true)</script>`);
  const made = (name: string) => ({ name, mimeType: 'text/plain', buffer: Buffer.from(name) });
  await page.setInputFiles('#f', made('a.txt')); console.log('@@ made', JSON.stringify(await heard()));
  await page.setInputFiles('#l', [made('b.txt'), made('c.txt')]); console.log('@@ by its label', JSON.stringify(await heard()));
  await page.setInputFiles('#f', []); console.log('@@ none', JSON.stringify(await heard()));
  await page.setInputFiles('#f', test.info().file); console.log('@@ of the disk', JSON.stringify((await heard())[0]));
  await page.setInputFiles('#f', test.info().file); console.log('@@ again', JSON.stringify((await heard())[0]));
  await page.setInputFiles('#d', test.info().file.replace(/[^/]*$/, '')); console.log('@@ a directory', JSON.stringify((await heard())[0]).replace(/\d+\]\]$/, 'n]]'));
  const [chooser] = await Promise.all([page.waitForEvent('filechooser'), page.click('#f')]); await heard();
  await chooser.setFiles(made('e.txt')); console.log('@@ chosen', JSON.stringify(await heard()));
});
