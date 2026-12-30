import { test, expect } from '@playwright/test';

test.describe('modifiers', () => {
  test.skip('static skip', async () => {});
  test.fixme('static fixme', async () => {});
  test.fail('static fail', async () => { expect(1).toBe(2); });
  test.fail('fail that passes', async () => {});
  test('dynamic skip', async () => { test.skip(true, 'because'); throw new Error('never'); });
  test('dynamic skip without condition', async () => { test.skip(); });
  test('dynamic fixme', async () => { test.fixme(1 > 0, 'later'); });
  test('dynamic fail', async () => { test.fail(true, 'broken'); expect(1).toBe(2); });
  test('slow', async () => { test.slow(); console.log(test.info().timeout); });
  test('setTimeout', async () => { test.setTimeout(150); await new Promise(resolve => setTimeout(resolve, 1000)); });
});
test.describe('group @tagged', { tag: '@group', annotation: { type: 'epic', description: 'E' } }, () => {
  test.describe.configure({ timeout: 700, retries: 1 });
  test.skip(({ browserName }) => browserName === 'firefox', 'not there');
  test('configured', async () => { console.log(test.info().timeout, test.info().project.retries); });
  test('fails once', async ({}, info) => { console.log('try', info.retry); expect(info.retry).toBe(1); });
  test.describe('inner', () => {
    test.beforeEach(() => { test.info().annotations.push({ type: 'hook' }); });
    test('deep', () => {});
  });
});
test.describe('all skipped by condition', () => {
  test.skip(true, 'whole group');
  test.beforeAll(() => { console.log('must not run'); });
  test('a', () => {});
  test('b', () => {});
});
test.describe('fixture condition', () => {
  test.skip(({ headless }) => headless === true, 'headless here');
  test('c', () => {});
});
test.describe(() => { test('no title', () => {}); });
test.describe.skip('skipped describe', () => { test('d', () => {}); });
test.describe.fixme('fixme describe', () => { test('e', () => {}); });
