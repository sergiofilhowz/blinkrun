import { expect, test } from '@playwright/test';

test.describe('Office', () => {
  const paper = 'Thank you for your order';

  test('paper shows what the screen does not', async ({ page }) => {
    await page.goto('/office');
    await expect(page.getByText(paper)).toBeHidden();
    await page.emulateMedia({ media: 'print' });
    await expect(page.getByText(paper)).toBeVisible();
    await page.emulateMedia({ media: 'screen' });
    await expect(page.getByText(paper)).toBeHidden();
  });

  test('it prints on two sheets', async ({ page }) => {
    await page.goto('/office');
    const bytes = await page.pdf({ format: 'A4', printBackground: true }), text = bytes.toString('latin1');
    expect(text.slice(0, 5)).toBe('%PDF-');
    expect(text).toMatch(/\/MediaBox \[0 0 59/);
    expect(text).toContain('/Count 2');
  });

  test('a letter that was not sent holds the page', async ({ page }) => {
    await page.goto('/office');
    await page.getByLabel('Letter').click();
    await page.getByLabel('Letter').pressSequentially('Dear Ada');
    let kind = '';
    page.once('dialog', dialog => { kind = dialog.type(); return dialog.dismiss(); });
    const left = await page.reload({ waitUntil: 'commit', timeout: 1_000 }).then(() => true, () => false);
    expect(kind).toBe('beforeunload');
    expect(left).toBe(false);
    await expect(page.getByLabel('Letter')).toHaveValue('Dear Ada');
  });

  test('a letter is sent without a question', async ({ page }) => {
    await page.goto('/office');
    const asked: string[] = [];
    page.on('dialog', dialog => { asked.push(`${dialog.type()}: ${dialog.message()}`); return dialog.accept(); });
    await page.getByLabel('Letter').fill('Dear Ada');
    await page.getByRole('button', { name: 'Send' }).click();
    await expect(page.getByRole('status')).toHaveText('Sent 8 letters');
    expect(asked).toHaveLength(0);
    await page.getByLabel('Letter').fill('');
    await page.getByRole('button', { name: 'Send' }).click();
    await expect(page.getByRole('status')).toHaveText('Sent 0 letters');
    expect(asked).toEqual(['confirm: Send an empty letter?']);
  });

  test('its help opens here', async ({ page, context }) => {
    await page.goto('/office');
    await page.getByRole('link', { name: 'Help' }).click();
    await expect(page).toHaveURL(/\/help$/);
    expect(context.pages()).toHaveLength(1);
    await context.newPage();
    expect(context.pages()).toHaveLength(2);
    expect(context.pages()[0].url()).toMatch(/\/help$/);
  });

  test('a picture that never comes', async ({ page }) => {
    await page.goto('/office');
    let come = () => {};
    const coming = new Promise<void>(resolve => { come = resolve; });
    await page.route('**/sign.svg', async route => { await coming; await route.fallback(); });
    await page.reload({ waitUntil: 'commit', timeout: 5_000 });
    await expect(page.getByRole('heading', { name: 'Office' })).toBeVisible();
    expect(await page.reload({ waitUntil: 'load', timeout: 300 }).then(() => true, () => false)).toBe(false);
    come();
    await page.waitForLoadState('load');
  });
});

test.describe('The way to the server', () => {
  // It would answer before any route.
  test.use({ serviceWorkers: 'block' });

  test('what was routed comes from the server again, and from the cache', async ({ page, context }) => {
    const session = await context.newCDPSession(page), greeting = page.getByTestId('greeting');
    let cached = 0;
    session.on('Network.requestServedFromCache', () => { cached++; });
    session.on('Network.responseReceived', ({ response }) => { if (response.fromDiskCache) cached++; });
    await session.send('Network.enable');
    await context.route('**/greeting', route => route.fulfill({ body: 'the context' }));
    await page.route('**/greeting', route => route.fulfill({ body: 'the page' }));
    for (const visit of [1, 2]) {
      await page.goto(`/office?${visit}`);
      await expect(greeting).toHaveText('Greeted by the page');
    }
    // Who routes has no cache.
    expect(cached).toBe(0);
    await page.unrouteAll({ behavior: 'ignoreErrors' });
    await page.goto('/office?3');
    await expect(greeting).toHaveText('Greeted by the context');
    expect(cached).toBe(0);
    await context.unrouteAll({ behavior: 'ignoreErrors' });
    for (const visit of [4, 5]) {
      await page.goto(`/office?${visit}`);
      await expect(greeting).toHaveText('Greeted by the server');
    }
    await expect.poll(() => cached).toBeGreaterThan(0);
  });
});

test.describe('Without a helper', () => {
  test.use({ serviceWorkers: 'block' });

  test('a helper is there only where it may be', async ({ page, browser }) => {
    await page.goto('/office');
    await expect(page.getByTestId('helper')).toHaveText('No helper');
    const other = await browser.newContext({ serviceWorkers: 'allow' }), theirs = await other.newPage();
    await theirs.goto('/office');
    await expect(theirs.getByTestId('helper')).toHaveText('A helper is here');
    await theirs.reload();
    await expect(theirs.getByTestId('greeting')).toHaveText('Greeted by the helper');
    await other.close();
  });
});
