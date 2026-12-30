import { test, expect } from '@playwright/test';
test('in a test', async () => {
  for (const [name, run] of Object.entries({
    test: () => test('inner', () => {}), describe: () => test.describe('inner', () => {}), beforeAll: () => test.beforeAll(() => {}), use: () => test.use({}), configure: () => test.describe.configure({ mode: 'serial' }),
    extendInvalid: () => (test as any).extend({ a: [async () => {}, { scope: 'nope' }] }), attach: () => test.info().attach('x', {}),
    softConfigure: () => expect.configure({ soft: true })(1).toBe(1), stepNoTitle: () => (test as any).step(), notMatcher: () => (expect(1) as any).toBeNothing(),
  })) {
    try { await (run as any)(); console.log(name, 'fine'); } catch (error: any) { console.log(name, error.message); }
  }
});
