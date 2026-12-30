import { test as base, expect } from '@playwright/test';
const test = base.extend<{ colour: string; list: number[]; shown: string }>({ colour: ['default', { option: true }], list: [[1, 2], { option: true }], shown: async ({ colour, list }, use) => { await use(`${colour} ${list}`); } });
test('options', async ({ shown, viewport, baseURL, locale, actionTimeout }) => { console.log(shown, JSON.stringify(viewport), baseURL, locale, actionTimeout); });
test.describe('changed', () => { test.use({ colour: 'changed', list: [3], viewport: { width: 10, height: 20 }, locale: 'de' }); test('used', async ({ shown, viewport, locale }) => { console.log(shown, JSON.stringify(viewport), locale); }); });
test.describe('back to default', () => { test.use({ colour: undefined }); test('undefined', async ({ shown }) => { console.log(shown); expect(shown).toContain('default'); }); });
