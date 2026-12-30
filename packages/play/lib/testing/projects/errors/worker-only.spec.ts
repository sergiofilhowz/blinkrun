import { test } from '@playwright/test';
// The runner loads it well, the worker doesn't.
if (process.env.TEST_WORKER_INDEX) throw new Error('only in a worker');
test('one', () => {});
test.describe('group', () => {
  test('two', () => {});
});
