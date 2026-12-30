import { test as base } from '@playwright/test';
const test = base.extend<{}, { thing: number }>({ thing: [async ({}, use) => { await use(1); while (true); }, { scope: 'worker', timeout: 400 }] });
test('leaves a loop behind', ({ thing }) => { void thing; });
