import { test } from '@playwright/test';
// What is said of arguments that aren't what they should be. (Only with the list reporter: Playwright refuses them before there is a step, here the step has the error.)
test('arguments', async ({ page, context, browser, playwright }) => {
  const say = async (name: string, run: () => any) => { let text = 'fine'; try { await run(); } catch (e: any) { text = `${e.name} | ${e.message.replace(/\x1b\[\d+m/g, '').split('\n').slice(0, 2).join(' / ')}`; } console.log(name, text); };
  await page.setContent('<input id=a><select><option>1<option>2</select><button style="width:50px;height:20px">B</button>');
  const any = (value: any) => value as any, make = async (options: any) => { await (await browser.newContext(options)).close(); }, button = page.locator('button'), input = page.locator('#a');
  for (const media of ['paper', null, 5]) await say(`media ${media}`, () => page.emulateMedia({ media: any(media) }));
  await say('colorScheme', () => page.emulateMedia({ colorScheme: any('blue') }));
  await say('contrast', () => page.emulateMedia({ contrast: any('less') }));
  for (const options of [{ viewport: { width: '1', height: 1 } }, { viewport: { width: 1.5, height: 1 } }, { viewport: 5 }, { viewport: {} }, { userAgent: 5 }, { locale: null }, { geolocation: { latitude: 1 } }, { permissions: 'camera' }, { permissions: [1] }, { offline: 'yes' },
    { httpCredentials: { username: 'a' } }, { httpCredentials: { username: 'a', password: 'b', send: 'never' } }, { deviceScaleFactor: '2' }, { isMobile: 1 }, { colorScheme: 'blue' }, { reducedMotion: true }, { baseURL: 5 }, { serviceWorkers: 'maybe' }, { proxy: {} }, { proxy: null },
    { storageState: { cookies: [{ name: 1 }] } }, { storageState: { cookies: [{ name: 'a', value: 'b', sameSite: 'no' }] } }, { storageState: { origins: [{ origin: 'http://x' }] } }, { storageState: { cookies: {} } }, { storageState: 5 }, { storageState: '/tmp/kv-none.json' }, { extraHTTPHeaders: { a: 1 } }])
    await say(JSON.stringify(options), () => make(options));
  await say('headers of a request', () => playwright.request.newContext({ extraHTTPHeaders: any({ a: 1 }) }));
  await say('headers of a page', () => page.setExtraHTTPHeaders(any({ a: 1 })));
  await say('goto, referer', () => page.goto('about:blank', any({ referer: 5 })));
  await say('storageState of a request', () => playwright.request.newContext({ storageState: '/tmp/kv-none.json' }));
  await say('addCookies', () => context.addCookies([{ name: 'a', value: any(5), url: 'http://x' }]));
  await say('addCookies, no list', () => context.addCookies(any({})));
  await say('setGeolocation', () => context.setGeolocation(any({ latitude: 1 })));
  for (const place of [{ latitude: 100, longitude: 0 }, { latitude: 0, longitude: -181 }, { latitude: 0, longitude: 0, accuracy: -1 }, { latitude: 100, longitude: 200, accuracy: -1 }]) {
    await say(`place ${JSON.stringify(place)}`, () => context.setGeolocation(place));
    await say('of a new context', () => make({ geolocation: place }));
  }
  for (const timezoneId of ['Nowhere', 'America/Sao_Paulo', 'UTC', 'GMT', 'Etc/GMT+3', 'EST', '']) {
    const other = await browser.newContext({ timezoneId });
    await say(`time zone '${timezoneId}'`, () => other.newPage());
    console.log(other.pages().length);
    await other.close();
  }
  await say('time zone of a page', async () => (await browser.newPage({ timezoneId: 'Nowhere' })).close());
  await context.addCookies([{ name: 'p', value: '1', url: 'https://a.test/', partitionKey: 'https://b.test' } as any, { name: 'q', value: '1', url: 'https://a.test/' }]);
  await say('cookies with a key', async () => console.log(JSON.stringify(await context.cookies()), JSON.stringify(await context.storageState())));
  await say('setOffline', () => context.setOffline(any('yes')));
  await say('setViewportSize', () => page.setViewportSize(any({ width: '5', height: 5 })));
  await say('setViewportSize, none', () => page.setViewportSize(any(undefined)));
  for (const options of [{ button: 'top' }, { modifiers: ['Ctrl'] }, { modifiers: 'Shift' }, { position: { x: 1 } }, { position: 5 }, { clickCount: 1.5 }, { delay: '5' }, { force: 'yes' }, { trial: 1 }, { button: null }]) await say(`click ${JSON.stringify(options)}`, () => button.click(any({ ...options, timeout: 1000 })));
  await say('hover', () => button.hover(any({ modifiers: ['Hyper'], timeout: 1000 })));
  await say('dragTo', () => button.dragTo(input, any({ sourcePosition: { x: 'a', y: 1 }, timeout: 1000 })));
  await say('waitFor', () => button.waitFor(any({ state: 'there' })));
  await say('waitForSelector', () => page.waitForSelector('button', any({ state: 'there' })));
  await say('fill', () => input.fill(any(5)));
  await say('fill null', () => input.fill(any(null)));
  await say('press', () => input.press(any(5)));
  await say('press with a delay', () => input.press('a', any({ delay: 'long' })));
  await say('type', () => page.type('#a', any(5)));
  await say('pressSequentially', () => input.pressSequentially(any(5)));
  await say('getAttribute', () => input.getAttribute(any(5)));
  await say('selectOption', () => page.locator('select').selectOption(any(5)));
  await say('selectOption, objects', () => page.locator('select').selectOption(any({ value: 5 })));
  await say('selectOption, index', () => page.locator('select').selectOption(any({ index: '1' })));
  await say('mouse.move', () => page.mouse.move(any('1'), 2));
  await say('mouse.move, one', () => page.mouse.move(1, any(undefined)));
  await say('mouse.move, steps', () => page.mouse.move(1, 2, { steps: 1.5 }));
  await say('mouse.down', () => page.mouse.down(any({ button: 'top' })));
  await say('mouse.click', () => page.mouse.click(1, 2, any({ delay: '1' })));
  await say('mouse.wheel', () => page.mouse.wheel(any('1'), 2));
  await say('keyboard.press', () => page.keyboard.press(any(5)));
  await say('keyboard.type', () => page.keyboard.type(any(5)));
  await say('keyboard.insertText', () => page.keyboard.insertText(any(null)));
  for (const options of [{ type: 'gif' }, { quality: '5', type: 'jpeg' }, { clip: { x: 1 } }, { caret: 'show' }, { animations: 'stop' }, { scale: 'big' }, { fullPage: 'yes' }, { maskColor: 5 }]) await say(`screenshot ${JSON.stringify(options)}`, () => page.screenshot(any(options)));
  await say('screenshot of an element', () => button.screenshot(any({ type: 'gif' })));
  await say('goto', () => page.goto(any(5)));
  await say('goto, waitUntil', () => page.goto('about:blank', any({ waitUntil: 'idle' })));
  await say('setContent', () => page.setContent(any(5)));
  await say('setDefaultTimeout', () => page.setDefaultTimeout(any('5')));
  await say('click after that', () => button.click({ trial: true, timeout: any('5') }));
});
