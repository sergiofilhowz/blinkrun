import { test, expect } from '@playwright/test';

test.beforeAll(() => { console.log('before all'); });
test.afterEach(async ({}, info) => { await info.attach('from a hook', { body: 'hook' }); });
test.afterAll(() => {});

// Whose failures are told of where it was called.
const boxed = () => test.step('inner', async () => { expect.soft([1, { a: 2 }]).toEqual([1]); }, { box: true });

test('passes', async () => { await test.step('a step', async () => { expect(1).toBe(1); }); });
test('fails', async ({}, info) => {
  await test.step('outer', async step => {
    await step.attach('in a step', { body: '{"a":1}', contentType: 'application/json' });
    await test.step('middle', () => {});
  });
  expect.soft(1).toBe(2);
  await boxed();
  await info.attach('text', { body: 'some text' });
  info.annotations.push({ type: 'issue', description: 'known' });
  console.error('to stderr');
  await expect.poll(async () => 1, { timeout: 50, message: 'polled' }).toBe(2).catch(() => {});
  throw Object.assign(new Error('the end'), { cause: new TypeError('its cause') });
});
test('at the second try', async ({}, info) => { expect(info.retry).toBeGreaterThan(0); });
test('expected to fail', async () => { test.fail(); expect(1).toBe(2); });
test.skip('skipped', () => {});
test('skips itself', async () => { test.skip(true, 'why'); });
test('too slow', async () => { test.setTimeout(200); await test.step('waits', () => new Promise(resolve => { setTimeout(resolve, 3000); })); });
test('throws no error', async () => { throw 'a string'; });
