import { expect, test } from '@playwright/test';
test('loops', async ({}, testInfo) => { await testInfo.attach('before', { body: 'x' }); test.setTimeout(400); while (true); });
test('goes on in another worker', ({}, testInfo) => { expect(testInfo.workerIndex).toBeGreaterThan(0); });
test('has a limit beyond timers', () => { test.setTimeout(2147483000); });
test('has no limit', () => { test.setTimeout(0); const end = Date.now() + 1000; while (Date.now() < end); });
