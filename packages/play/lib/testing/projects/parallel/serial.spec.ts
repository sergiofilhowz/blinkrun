import { test, expect } from '@playwright/test';
test.describe.serial('serial', () => {
  test.beforeAll(() => { console.log('serial beforeAll', process.env.TEST_WORKER_INDEX); });
  test('one', () => {});
  test('two', async ({}, info) => { expect(info.retry).toBe(1); });
  test('three', () => { console.log('three'); });
  test.afterAll(() => { console.log('serial afterAll'); });
});
test.describe('configured serial', () => {
  test.describe.configure({ mode: 'serial', retries: 2 });
  test('a', () => {});
  test('b', async ({}, info) => { expect(info.retry).toBe(2); });
  test('c', () => {});
});
test.describe.parallel('parallel in file', () => {
  test('x', () => { console.log('x', process.env.TEST_WORKER_INDEX); });
  test('y', () => { throw new Error('y'); });
  test('z', () => { console.log('z', process.env.TEST_WORKER_INDEX); });
  test.describe('default inside', () => { test.describe.configure({ mode: 'default' }); test('1', () => {}); test('2', () => { throw new Error('2'); }); test('3', () => {}); });
});
test('last', () => { console.log('last', process.env.TEST_WORKER_INDEX); });
