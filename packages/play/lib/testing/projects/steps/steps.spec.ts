import { test, expect } from '@playwright/test';
import { helper, boxed } from './helper';

test('nested', async () => {
  const value = await test.step('outer', async step => {
    await test.step('inner', async () => { expect(1).toBe(1); });
    await step.attach('a file', { body: 'body' });
    step.info?.();
    return 5;
  }).catch(error => { console.log(error.message); return 6; });
  console.log(value);
  await expect(Promise.resolve(3)).resolves.toBe(3);
  expect.soft(2).not.toBe(3);
  await expect.poll(() => 1).toBe(1);
  await expect(async () => { expect(2).toBe(2); }).toPass();
});
test('error in a step', async () => { await test.step('outer', async () => { await test.step('inner', async () => { throw new Error('inside'); }); }); });
test('error that is caught', async () => { await test.step('caught', async () => { expect(1).toBe(2); }).catch(() => {}); });
test('a helper', async () => { await helper(); });
test('boxed', async () => { await boxed(); });
test('box option', async () => { await test.step('box', async () => { expect(1).toBe(2); }, { box: true }); });
test('own location', async () => { await test.step('elsewhere', async () => {}, { location: { file: import.meta.filename, line: 3, column: 7 } }); });
test('step skip', async () => { await test.step.skip('not now', async () => { throw new Error('never'); }); });
test('step.skip() inside', async () => { await test.step('half', async step => { step.skip(true, 'reason'); throw new Error('never'); }); });
test('step timeout', async () => { await test.step('slow step', async () => { await new Promise(resolve => setTimeout(resolve, 1000)); }, { timeout: 100 }); });
test('step result', async () => { const x: number = await test.step('gives', () => 4); expect(x).toBe(4); });
test('parallel steps', async () => { await Promise.all([test.step('one', async () => { await new Promise(resolve => setTimeout(resolve, 20)); expect(1).toBe(1); }), test.step('two', async () => { expect(2).toBe(2); })]); });
test('expect with a message', async () => { expect(1, 'the number').toBe(1); await expect.poll(() => 2, { message: 'polled' }).toBe(2); expect(1, { message: 'object' }).toBe(2); });
