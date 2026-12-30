import { test } from '@playwright/test';
// Handles of what belongs to another frame.
test('handles of another frame', async ({ page }) => {
  await page.setContent(`<style>body{margin:0}iframe{border:0;display:block}</style><p id=p>out</p><iframe id=f width=300 height=100 srcdoc="<style>body{margin:0}</style><button id=b onclick='this.textContent += 1' style='width:100px;height:40px'>in</button><input id=i value=v><script>window.list = [1, 2]</script>"></iframe>`);
  await page.frames()[1].waitForSelector('#b'); const said = async (name: string, how: () => any) => console.log('@@', name, JSON.stringify(await Promise.resolve().then(how).catch((e: any) => String(e.message).split('\n')[0])));
  const of = async (script: string) => await page.evaluateHandle(script);
  const button = await of(`f.contentDocument.querySelector('#b')`), input = await of(`frames[0].document.querySelector('#i')`), body = await of(`f.contentDocument.body`), list = await of('frames[0].list'), win = await of('frames[0]'), doc = await of('f.contentDocument');
  for (const [name, h] of Object.entries({ button, input, body, list, win, doc })) await said(name, async () => [String(h), !!h.asElement(), await h.evaluate((x: any) => x === null ? 'null' : [typeof x, x.nodeName ?? null, x.length ?? null]), await page.evaluate((x: any) => x.constructor === Object || x.constructor === Array ? 'ours' : 'theirs', h)]);
  const b = button.asElement()!, i = input.asElement()!;
  // A click by such a handle runs out of time in Playwright, which looks for what it hits in the wrong frame: with us it clicks.
  await said('read', async () => [await b.textContent(), await b.innerText(), await b.isVisible(), await b.boundingBox(), await b.getAttribute('id')]);
  await said('fill', async () => { await i.fill('new', { timeout: 700 }); return [await i.inputValue(), await i.evaluate((x: any) => x.value)]; });
  await said('query', async () => [await body.asElement()!.$eval('#b', x => x.id), (await body.asElement()!.$$('*')).length, await (await body.asElement()!.$('#i'))!.inputValue()]);
  await said('whose', async () => [(await b.ownerFrame()) === page.frames()[1], await (await page.$('#f'))!.contentFrame() === page.frames()[1], (await b.contentFrame())]);
  await said('in its own', async () => page.frames()[1].evaluate((x: any) => x.id, b)); await said('in ours', async () => page.evaluate((x: any) => x.id, b));
  await said('properties', async () => [...(await list.getProperties()).keys()]); await said('json', async () => list.jsonValue());
  const inner = await page.frames()[1].$('#b'); await said('given out', async () => page.evaluate((x: any) => [x.id, x.ownerDocument === document], inner)); await said('scroll', async () => { await b.scrollIntoViewIfNeeded({ timeout: 700 }); await b.waitForElementState('visible'); await b.focus(); return page.frames()[1].evaluate(() => document.activeElement!.id); });
});
