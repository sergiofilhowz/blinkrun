import { test as base, expect, mergeTests } from '@playwright/test';

const log = (text: string) => console.log(text);
const bad = base.extend<{ setupFails: void; teardownFails: void; noUse: void; slowSetup: void; slowTeardown: void; own: void }>({
  setupFails: async ({}, use) => { throw new Error('in setup'); await use(); },
  teardownFails: async ({}, use) => { await use(); throw new Error('in teardown'); },
  noUse: async ({}, use) => { void use; },
  slowSetup: async ({}, use) => { await new Promise(resolve => setTimeout(resolve, 3000)); await use(); },
  slowTeardown: async ({}, use) => { await use(); await new Promise(resolve => setTimeout(resolve, 3000)); },
  own: [async ({}, use) => { await new Promise(resolve => setTimeout(resolve, 3000)); await use(); }, { timeout: 200 }],
});
bad('setup fails', async ({ setupFails }) => { void setupFails; log('never'); });
bad('teardown fails', async ({ teardownFails }) => { void teardownFails; log('ran'); });
bad('teardown fails too', async ({ teardownFails }) => { void teardownFails; throw new Error('test failed'); });
bad('no use', async ({ noUse }) => { void noUse; });
bad('slow setup', async ({ slowSetup }) => { void slowSetup; });
bad('slow teardown', async ({ slowTeardown }) => { void slowTeardown; });
bad('own timeout', async ({ own }) => { void own; });

const merged = mergeTests(base.extend<{ x: string }>({ x: 'x' }), base.extend<{ y: string }>({ y: async ({}, use) => { await use('y'); } }));
merged('merged', async ({ x, y }) => { expect(x + y).toBe('xy'); });
