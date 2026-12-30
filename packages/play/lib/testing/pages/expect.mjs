// Matchers that wait for the page: the same checks on Playwright's `expect` and on the library's, over the same Chromium.
export async function run(playwright, base, log, expect) {
  const browser = await playwright.chromium.launch();
  const page = await browser.newPage({ baseURL: base });
  // How often a page was looked at depends on the machine.
  const clean = text => text.replaceAll(base, 'BASE').replaceAll(base.toUpperCase(), 'BASE').replace(/^(  date: ).*/gm, '$1').replace(/\d+ × /g, 'N × ').replace(/^( +)- /gm, ' - ');
  // Ten at a time, told in their order. What changes the page waits for the others with `alone`.
  const running = new Set(), lines = [];
  const check = async (name, run) => {
    const at = lines.push('') - 1;
    while (running.size >= 10) await Promise.race(running);
    const work = one(name, run, line => { lines[at] = line; }).finally(() => running.delete(work));
    running.add(work);
  };
  const alone = async (name, run) => { await Promise.all(running); await check(name, run); await Promise.all(running); };
  const one = async (name, run, log) => {
    try { await run(expect.configure({ timeout: 250 })); log(clean(`${name}: passed`)); } catch (error) { const { matcherResult: r } = error; log(clean(`${name}: ${error.message}${r ? '\n  result ' + JSON.stringify(Object.entries({ ...r, message: undefined, log: r.log?.length > 0 }).filter(([, v]) => v !== undefined).sort()) : ''}`)); }
  };
  const both = async (name, receiver, ...args) => {
    const shown = `${name}(${args.map(a => (a instanceof RegExp ? String(a) : JSON.stringify(a))).join(', ')}) ${receiver._selector ?? 'page'}`;
    await check(shown, e => e(receiver)[name](...args));
    await check('not ' + shown, e => e(receiver).not[name](...args));
  };
  await page.goto('/');
  await page.setContent(`<title>The  title</title><h1 id=head class="big  bold" style="color: rgb(1, 2, 3)" aria-describedby=d>Hello <b>World</b></h1><p id=d>described</p><ul><li class="a b">one</li><li class="b">two</li><li>three  words</li></ul>
    <input id=i value=text aria-label=Field aria-invalid=true aria-errormessage=err><p id=err>Wrong value</p><input id=ro readonly value=r><input id=off disabled><input type=checkbox id=c checked><input type=checkbox id=u><div id=gone style="display:none">gone</div><div id=empty></div>
    <select id=m multiple><option value=1 selected>1<option value=2 selected>2<option value=3>3</select><button autofocus id=f>focus</button><div style="height:3000px"></div><p id=low>low</p><script>c2 = document.createElement('input');c2.type='checkbox';c2.id='half';c2.indeterminate=true;document.body.append(c2);head.prop={a:[1,2]}</script>`);
  const l = selector => page.locator(selector), none = l('#none'), many = l('li');
  await l('#f').focus();
  for (const target of ['#head', '#gone', '#none', 'li', '#empty']) for (const name of ['toBeVisible', 'toBeHidden', 'toBeAttached', 'toBeEmpty', 'toBeInViewport']) await both(name, l(target));
  for (const target of ['#i', '#ro', '#off', '#f', '#none']) for (const name of ['toBeEnabled', 'toBeDisabled', 'toBeEditable', 'toBeFocused']) await both(name, l(target));
  for (const target of ['#c', '#u', '#half', '#head']) { await both('toBeChecked', l(target)); await both('toBeChecked', l(target), { checked: false }); await both('toBeChecked', l(target), { indeterminate: true }); }
  await both('toBeVisible', l('#head'), { visible: false }); await both('toBeAttached', none, { attached: false }); await both('toBeEnabled', l('#off'), { enabled: false }); await both('toBeEditable', l('#ro'), { editable: false }); await both('toBeInViewport', l('#low'), { ratio: 0.5 }); await both('toBeVisible', none, { timeout: 100 });
  for (const args of [['Hello World'], ['hello world'], ['hello world', { ignoreCase: true }], ['Hello'], [/World$/], [/nope/], ['Hello World\nmore'], [''], [['Hello World']], [['a', 'b']], [5]]) { await both('toHaveText', l('#head'), ...args); await both('toContainText', l('#head'), ...args); }
  for (const args of [[['one', 'two', 'three words']], [['one', 'two']], [[/o/, 'two', /x/]], [['two']], [[]], ['one']]) { await both('toHaveText', many, ...args); await both('toContainText', many, ...args); }
  await both('toHaveText', none, 'x'); await both('toHaveText', none, ['x']); await both('toHaveText', l('#gone'), 'gone', { useInnerText: true });
  for (const n of [3, 2, 0]) await both('toHaveCount', many, n); await both('toHaveCount', none, 0); await both('toHaveCount', none, 1);
  await both('toHaveAttribute', l('#i'), 'value', 'text'); await both('toHaveAttribute', l('#i'), 'value', 'other'); await both('toHaveAttribute', l('#i'), 'value', /t$/); await both('toHaveAttribute', l('#i'), 'value'); await both('toHaveAttribute', l('#i'), 'nothing'); await both('toHaveAttribute', l('#i'), 'nothing', 'x'); await both('toHaveAttribute', l('#i'), 'value', 'TEXT', { ignoreCase: true }); await both('toHaveAttribute', l('#i'), 'value', { timeout: 100 });
  await both('toHaveClass', l('#head'), 'big bold'); await both('toHaveClass', l('#head'), 'big'); await both('toHaveClass', l('#head'), /bo/); await both('toHaveClass', many, ['a b', 'b', '']); await both('toHaveClass', many, ['a', 'b']);
  await both('toContainClass', l('#head'), 'bold'); await both('toContainClass', l('#head'), 'x'); await both('toContainClass', l('#head'), /x/); await both('toContainClass', many, ['a', 'b', '']); await both('toContainClass', many, [/a/]);
  await both('toHaveCSS', l('#head'), 'color', 'rgb(1, 2, 3)'); await both('toHaveCSS', l('#head'), 'color', 'red'); await both('toHaveId', l('#head'), 'head'); await both('toHaveId', l('#head'), 'x');
  await both('toHaveJSProperty', l('#head'), 'prop', { a: [1, 2] }); await both('toHaveJSProperty', l('#head'), 'prop', { a: [1, 3] }); await both('toHaveJSProperty', l('#head'), 'nope', 1);
  await both('toHaveValue', l('#i'), 'text'); await both('toHaveValue', l('#i'), 'texts'); await both('toHaveValue', l('#i'), /^t/); await both('toHaveValue', l('#head'), 'x'); await both('toHaveValues', l('#m'), ['1', '2']); await both('toHaveValues', l('#m'), ['1', /3/]); await both('toHaveValues', l('#head'), ['1']);
  await both('toHaveRole', l('#head'), 'heading'); await both('toHaveRole', l('#head'), 'button'); await both('toHaveRole', l('#head'), /x/); await both('toHaveAccessibleName', l('#i'), 'Field'); await both('toHaveAccessibleName', l('#i'), 'field'); await both('toHaveAccessibleDescription', l('#head'), 'described'); await both('toHaveAccessibleDescription', l('#head'), /x/); await both('toHaveAccessibleErrorMessage', l('#i'), 'Wrong value'); await both('toHaveAccessibleErrorMessage', l('#i'), 'x');
  await both('toHaveTitle', page, 'The title'); await both('toHaveTitle', page, 'Other'); await both('toHaveTitle', page, /title/);
  await both('toHaveURL', page, '/'); await both('toHaveURL', page, '/x'); await both('toHaveURL', page, /127/); await both('toHaveURL', page, /nope/); await both('toHaveURL', page, base.toUpperCase() + '/', { ignoreCase: true });
  await check('toHaveURL function', e => e(page).toHaveURL(url => url.pathname === '/')); await check('toHaveURL function wrong', e => e(page).toHaveURL(url => url.pathname === '/q')); await check('toHaveURL not function', e => e(page).not.toHaveURL(url => url.pathname === '/'));
  await both('toBeVisible', l('text=[')); await both('toBeVisible', l('div >> nth=x')); await both('toHaveText', page.getByRole('listitem').filter({ hasText: 'one' }), 'two'); await both('toBeVisible', page.getByText('one').describe('the first')); await both('toHaveCount', l('li >>'), 1);
  for (const target of [page, 5, undefined]) await check('toBeVisible on something else ' + (target === page ? 'page' : target), e => e(target).toBeVisible());
  await check('toHaveURL on a locator', e => e(l('li')).toHaveURL('/'));
  await alone('it changes', async e => { await page.evaluate(() => setTimeout(() => { document.querySelector('#d').textContent = 'later'; }, 100)); await e(l('#d')).toHaveText('later'); });
  await alone('it goes', async e => { await page.evaluate(() => setTimeout(() => { document.querySelector('#d').remove(); }, 100)); await e(l('#d')).toBeHidden(); });
  await check('soft', e => e.soft(l('#head')).toHaveText('x'));
  await check('with a message', e => e(l('#head'), 'my words').toHaveText('x'));
  await check('zero timeout', e => e(l('#head')).toHaveText('Hello World', { timeout: 0 }));
  for (const url of ['/api/data', '/missing', '/second']) { const r = await page.request.get(url); await check('ok ' + url, e => e(r).toBeOK()); await check('not ok ' + url, e => e(r).not.toBeOK()); }
  await check('ok of a locator', e => e(l('li')).toBeOK());
  await alone('closed', async e => { const other = await browser.newPage(); const waiting = e(other.locator('#x')).toBeVisible({ timeout: 5000 }); waiting.catch(() => {}); await other.waitForTimeout(100); await other.close(); await waiting; });
  await Promise.all(running);
  lines.forEach(line => log(line));
  await browser.close();
}
