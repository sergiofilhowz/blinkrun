import { test, expect } from '@playwright/test';

test.beforeEach(async ({ page }) => {
  await page.setContent(`<h1>Title \${x}</h1><ul><li>One</li><li>Two \`quoted\`</li></ul><a href="/there">Link 12</a><button aria-pressed="true">Back\\slash</button>`);
});
test('empty ones', async ({ page }) => {
  await expect(page.locator('body')).toMatchAriaSnapshot('');
  await expect(page.getByRole('list')).toMatchAriaSnapshot(``);
});

test('others', async ({ page }) => {
  if (page) {
    await expect(page.locator('body')).toMatchAriaSnapshot(`
      - heading "Another" [level=1]
      - list:
        - listitem: One
    `);
  }
  await expect(page.getByRole('link')).toMatchAriaSnapshot("- link \"Link 13\"", { timeout: 500 });
  await expect.soft(page.getByRole('list'), 'a list').toMatchAriaSnapshot(`- list`);
  // far from the others



  await test.step('in a step', async () => { await expect(page.getByRole('button')).toMatchAriaSnapshot(`- button "Next"`); });
});
test('fits', async ({ page }) => {
  await expect(page.getByRole('link')).toMatchAriaSnapshot(`- link /Link \\d+/`);
});
for (const name of ['link', 'button'] as const) test('same place ' + name, async ({ page }) => { await expect(page.getByRole(name)).toMatchAriaSnapshot(`- text: none`, { timeout: 300 }); });
test('in a file', async ({ page }) => { await expect(page.getByRole('list')).toMatchAriaSnapshot({ name: 'list.aria.yml', timeout: 300 }); });
