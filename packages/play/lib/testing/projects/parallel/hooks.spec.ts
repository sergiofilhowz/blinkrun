import { test, expect } from '@playwright/test';
test.beforeAll(({}, info) => { console.log('outer beforeAll', info.title, info.workerIndex); });
test.describe('failing beforeAll', () => {
  test.beforeAll(() => { throw new Error('beforeAll broke'); });
  test.beforeAll(() => { console.log('second beforeAll'); });
  test('never 1', () => {});
  test('never 2', () => {});
  test.afterAll(() => { console.log('afterAll of the failing one'); });
});
test.describe('failing afterAll', () => {
  test('ok', () => {});
  test('ok 2', () => {});
  test.afterAll(() => { throw new Error('afterAll broke'); });
});
test.describe('failing beforeEach', () => {
  test.beforeEach(() => { throw new Error('beforeEach broke'); });
  test.beforeEach(() => { console.log('second beforeEach'); });
  test('never', () => {});
  test.afterEach(() => { console.log('afterEach runs'); });
});
test.describe('failing afterEach', () => {
  test.afterEach(() => { throw new Error('afterEach broke'); });
  test.afterEach(() => { console.log('other afterEach'); });
  test('passes itself', () => {});
});
test.describe('skips in hooks', () => {
  test.beforeAll(() => { test.skip(true, 'from beforeAll'); });
  test('s1', () => { console.log('never'); });
  test('s2', () => { console.log('never'); });
});
test.describe('skip in beforeEach', () => {
  test.beforeEach(() => { test.skip(test.info().title === 's3', 'only s3'); });
  test('s3', () => { console.log('never'); });
  test('s4', () => { console.log('s4 runs'); });
});
test.describe('slow hooks', () => {
  test.beforeAll(async () => { test.setTimeout(100); await new Promise(resolve => setTimeout(resolve, 1000)); });
  test('waits', () => {});
});
test.describe('slow beforeEach', () => {
  test.beforeEach(async () => { await new Promise(resolve => setTimeout(resolve, 5000)); });
  test('waits', () => {});
  test.afterEach(() => { console.log('afterEach after a timeout'); });
});
test('timeout', async () => { await new Promise(resolve => setTimeout(resolve, 5000)); });
test('end', ({}, info) => { console.log('end', info.workerIndex, info.parallelIndex); });
