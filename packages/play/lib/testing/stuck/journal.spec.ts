import { test as base } from '@playwright/test';
// Which attempts keep their journal, and that they do so while their fixtures are still there.
const test = base.extend<{ thing: void }>({ thing: [async ({}, use) => { await use(); console.log('thing gone'); }, { auto: true }] });
test.describe.configure({ retries: 1 });
test.beforeEach(() => { (globalThis as any).__blinkrun.keepJournal = (name: string) => console.log(`kept ${test.info().retry} ${name}`); });
test('passes', () => {});
test('fails', () => { throw new Error('once'); });
test('passes at last', () => { if (!test.info().retry) throw new Error('once'); });
test('is late', async () => { test.setTimeout(50); await new Promise(() => {}); });
test('is meant to fail', () => { test.fail(); throw new Error('meant'); });
test('is meant to fail and passes', () => { test.fail(); });
test('is skipped', () => { test.skip(); });
test.describe('after it', () => {
  test.afterEach(() => { throw new Error('later'); });
  test('fails afterwards', () => {});
});
