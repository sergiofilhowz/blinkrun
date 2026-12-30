import { test } from '@playwright/test';
import { say } from './say';

test('nobody listens', async ({ page }) => {
  await say('alert', () => page.evaluate(() => alert('a')));
  await say('confirm', () => page.evaluate(() => confirm('a')));
  await say('prompt', () => page.evaluate(() => prompt('a', 'b')));
});

test('answers', async ({ page }) => {
  const heard: string[] = [];
  let answer: [boolean, string?] = [true];
  page.on('dialog', async dialog => { heard.push(`${dialog.type()} ${JSON.stringify(dialog.message())} ${JSON.stringify(dialog.defaultValue())}`); await (answer[0] ? dialog.accept(answer[1]) : dialog.dismiss()); });
  await say('alert', () => page.evaluate(() => alert('one\ntwo')));
  await say('confirm', () => page.evaluate(() => confirm('sure?')));
  answer = [false];
  await say('confirm no', () => page.evaluate(() => confirm()));
  await say('prompt no', () => page.evaluate(() => prompt('name', 'x')));
  answer = [true];
  await say('prompt default', () => page.evaluate(() => prompt('name', 'x')));
  answer = [true, 'é'];
  await say('prompt text', () => page.evaluate(() => prompt()));
  await page.setContent(`<button onclick="document.title = String(confirm('go?')); setTimeout(() => document.title += '!')">Go</button>`);
  await page.getByText('Go').click();
  await page.waitForFunction(() => document.title.endsWith('!'));
  await say('title', () => page.title());
  await say('heard', () => heard);
});

test('late answers', async ({ page }) => {
  const [dialog] = await Promise.all([page.waitForEvent('dialog'), page.evaluate(() => { setTimeout(() => { document.title = String(prompt('later')); }, 0); })]);
  await new Promise(done => setTimeout(done, 50));
  await dialog.accept('now');
  await say('twice', () => dialog.accept());
  await page.waitForFunction(() => document.title);
  await say('title', () => page.title());
});

test('beforeunload', async ({ page }) => {
  await page.route('http://site.test/**', route => route.fulfill({ contentType: 'text/html', body: `<title>${new URL(route.request().url()).pathname}</title><button>b</button><script>addEventListener('beforeunload', e => { e.preventDefault(); e.returnValue = 'x'; })</script>` }));
  await page.goto('http://site.test/one');
  await say('without a gesture', async () => { await page.goto('http://site.test/two'); return page.title(); });
  await page.getByRole('button').click();
  const heard: string[] = [];
  let accept = false;
  page.on('dialog', dialog => { heard.push(`${dialog.type()} ${JSON.stringify(dialog.message())}`); return accept ? dialog.accept() : dialog.dismiss(); });
  await say('stays', async () => { await page.goto('http://site.test/three', { timeout: 1000 }); return page.title(); });
  await say('title', () => page.title());
  accept = true;
  await say('leaves', async () => { await page.goto('http://site.test/four'); return page.title(); });
  await say('heard', () => heard);
});
