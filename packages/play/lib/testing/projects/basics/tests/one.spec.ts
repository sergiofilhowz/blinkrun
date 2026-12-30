import { test, expect } from '@playwright/test';
import type { TestInfo } from '@playwright/test';

import { Kind } from './kinds';
const order: string[] = [];
test.beforeAll('all before', async () => { order.push('beforeAll'); console.log('beforeAll', process.env.TEST_WORKER_INDEX, process.env.TEST_PARALLEL_INDEX); });
test.beforeEach(async ({}, info: TestInfo) => { order.push('beforeEach ' + info.title); });
test.afterEach(async () => { order.push('afterEach'); });
test('passes', { tag: '@fast' }, async () => { expect(Kind.Two).toBe(2); });
test('fails', async () => { expect({ a: 1, b: [1, 2] }).toEqual({ a: 1, b: [1, 3] }); });
test('throws text', async () => { throw 'just a text'; });
test('throws object', async () => { throw { code: 7, list: ['a'] }; });
test('throws with a cause', async () => { throw new Error('outer\nsecond line', { cause: new TypeError('inner') }); });
test('soft', { tag: ['@fast', '@soft'], annotation: { type: 'issue', description: 'BS-1' } }, async () => {
  expect.soft(1, 'one is two').toBe(2);
  expect.soft('a').toBe('b');
  console.log('still here', test.info().errors.length);
});
test('poll and toPass', async () => {
  let i = 0;
  await expect.poll(() => ++i, { intervals: [10] }).toBe(3);
  await expect(async () => { expect(++i).toBeGreaterThan(5); }).toPass({ intervals: [10] });
  await expect.poll(() => 1, { timeout: 1000, intervals: [10, 10000] }).toBe(2);
});
test('toPass fails', async () => { await expect(() => { expect(1).toBe(2); }).toPass({ timeout: 1000, intervals: [10, 10000] }); });
test('info', async ({}, info) => {
  const { title, titlePath, file, line, column, retry, repeatEachIndex, workerIndex, parallelIndex, expectedStatus, timeout, status, tags, testId } = info;
  console.log(JSON.stringify({ title, titlePath, file: file.split('/').pop(), line, column, retry, repeatEachIndex, workerIndex, parallelIndex, expectedStatus, timeout, status, tags, testId }));
  console.log(info.outputPath('x', 'y.txt').split('/').slice(-3).join('/'), info.snapshotPath('a b.png').split('/').slice(-2).join('/'), info.outputDir.split('/').pop(), info.project.name, info.config.workers);
  await info.attach('text', { body: 'some text' });
  await info.attach('json', { body: JSON.stringify({ a: 1 }), contentType: 'application/json' });
  await test.step('attach inside', async () => { await info.attach('inner', { body: 'inner', contentType: 'text/plain' }); });
  info.attachments.push({ name: 'pushed', contentType: 'text/plain', body: Buffer.from('pushed') });
  info.annotations.push({ type: 'mine', description: 'text' });
  console.error('on stderr');
  process.stdout.write('no newline');
});
test('order', async () => { console.log(order.slice(0, 4).join(', '), order.length); });
test.afterAll(async () => { console.log('afterAll', order.length); });
