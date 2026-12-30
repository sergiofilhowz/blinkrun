import { expect, test } from '@playwright/test';
import { say } from './say';

const html = `<p>one</p><p>two</p><div id=box>text</div><input id=text value=a><input type=checkbox id=check><input type=date id=date><input type=number id=number>
  <select id=select><option value=1>One</option><option value=2>Two</option></select><button disabled>Off</button><button style="display:none">Hidden</button><a href="#x">Link</a>`;

test('actions on what does not take them', async ({ page }) => {
  await page.setContent(html);
  const short = { timeout: 500 };
  for (const [name, act] of Object.entries<any>({ click: (l: any) => l.click(short), fill: (l: any) => l.fill('x', short), text: (l: any) => l.textContent(short), check: (l: any) => l.check(short), select: (l: any) => l.selectOption('1', short), evaluate: (l: any) => l.evaluate((e: any) => e.id, null, short), focus: (l: any) => l.focus(short), press: (l: any) => l.press('a', short), hover: (l: any) => l.hover(short), wait: (l: any) => l.waitFor(short), visible: (l: any) => l.isVisible(), enabled: (l: any) => l.isEnabled(short), checked: (l: any) => l.isChecked(short), editable: (l: any) => l.isEditable(short), value: (l: any) => l.inputValue(short), files: (l: any) => l.setInputFiles([], short) })) {
    await say(name + ' p', () => act(page.locator('p')));
    await say(name + ' div', () => act(page.locator('#box')));
    await say(name + ' none', () => act(page.locator('#none')));
  }
  await say('fill check', () => page.locator('#check').fill('x', short));
  await say('fill date', () => page.locator('#date').fill('x', short));
  await say('fill number', () => page.locator('#number').fill('x', short));
  await say('select missing', () => page.locator('#select').selectOption('9', short));
  await say('click disabled', () => page.getByText('Off').click(short));
  await say('click hidden', () => page.getByText('Hidden').click(short));
  await say('press unknown', () => page.locator('#text').press('Nokey', short));
});

test('selectors that are none', async ({ page }) => {
  await page.setContent(html);
  for (const selector of ['p >', 'xpath=//[', '..', 'text=', 'nope=1', 'internal:role=x[y=1]', 'p:nope', ':has-text(1)', '//p[1', 'iframe >> internal:control=enter-frame >> p']) {
    await say(selector, () => page.locator(selector).count());
    await say(selector + ' click', () => page.locator(selector).click({ timeout: 500 }));
  }
});

test('assertions', async ({ page }) => {
  await page.setContent(html);
  const soon = { timeout: 500 };
  await say('strict', () => expect(page.locator('p')).toBeVisible(soon));
  await say('strict text', () => expect(page.locator('p')).toHaveText('one', soon));
  await say('focused', () => expect(page.locator('#text')).toBeFocused(soon));
  await page.locator('#text').focus();
  await say('focused now', () => expect(page.locator('#text')).toBeFocused(soon));
  await say('not focused', () => expect(page.locator('#text')).not.toBeFocused(soon));
  await say('focused button', () => expect(page.locator('a')).toBeFocused(soon));
  await say('none', () => expect(page.locator('#none')).toBeFocused(soon));
  await say('checked', () => expect(page.locator('#box')).toBeChecked(soon));
  await say('value', () => expect(page.locator('#box')).toHaveValue('x', soon));
  await say('values', () => expect(page.locator('#text')).toHaveValues(['x'], soon));
  await say('count', () => expect(page.locator('p')).toHaveCount(3, soon));
  await say('texts', () => expect(page.locator('p')).toHaveText(['one', 'three'], soon));
  await say('css', () => expect(page.locator('#box')).toHaveCSS('color', 'red', soon));
  await say('title', () => expect(page).toHaveTitle('x', soon));
  await say('url', () => expect(page).toHaveURL('http://x/', soon));
  await say('disabled', () => expect(page.getByText('Off')).toBeEnabled(soon));
  await say('editable', () => expect(page.locator('#box')).toBeEditable(soon));
  await say('empty', () => expect(page.locator('#box')).toBeEmpty(soon));
  await say('viewport', () => expect(page.locator('#box')).not.toBeInViewport(soon));
  await say('role', () => expect(page.locator('a')).toHaveRole('button', soon));
  await say('name', () => expect(page.locator('a')).toHaveAccessibleName('x', soon));
});
