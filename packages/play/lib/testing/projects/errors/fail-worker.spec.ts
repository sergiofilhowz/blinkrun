import { test as base } from '@playwright/test';
const test = base.extend<{}, { broken: void }>({ broken: [async ({}, use) => { await use(); throw new Error('worker teardown broke'); }, { scope: 'worker', auto: true }] });
test('one', () => {});
test('two', () => {});
