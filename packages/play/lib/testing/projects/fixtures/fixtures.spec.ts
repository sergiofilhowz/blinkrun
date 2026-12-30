import { test as base, expect } from '@playwright/test';

const log = (text: string) => console.log(text);
const test = base.extend<{ a: number; b: string; auto: void; titled: number; boxed: number; override: string }, { w: string; workerAuto: void }>({
  w: [async ({}, use, info) => { log('w setup ' + info.workerIndex); await use('worker'); log('w teardown'); }, { scope: 'worker' }],
  workerAuto: [async ({ w }, use) => { log('workerAuto setup ' + w); await use(); log('workerAuto teardown'); }, { scope: 'worker', auto: true }],
  a: async ({ w }, use) => { log('a setup ' + w); await use(1); log('a teardown'); },
  b: async ({ a }, use, info) => { log('b setup ' + a + info.title); await use('b' + a); log('b teardown ' + info.status); },
  auto: [async ({}, use) => { log('auto setup'); await use(); log('auto teardown'); }, { auto: true }],
  titled: [async ({}, use) => { await use(2); }, { title: 'my fixture' }],
  boxed: [async ({ a }, use) => { await use(a); }, { box: true }],
  override: async ({}, use) => { await use('base'); },
});
test.beforeAll(async ({ w }) => { log('beforeAll ' + w); });
test.beforeEach(async ({ a }) => { log('beforeEach ' + a); });
test('uses b', async ({ b, titled, boxed }) => { expect(b).toBe('b1'); expect(titled + boxed).toBe(3); });
test('uses nothing', async () => {});
test('fails', async ({ b }) => { expect(b).toBe('x'); });
test('after a failure', async ({ b }) => { expect(b).toBe('b1'); });
test.afterEach(async ({ a }) => { log('afterEach ' + a); });
test.afterAll(async ({ w }) => { log('afterAll ' + w); });

const over = test.extend({ override: async ({ override }, use) => { await use(override + '+more'); }, a: 5 });
over('overridden', async ({ override, a, b }) => { log(`${override} ${a} ${b}`); });
over.describe('use', () => { over.use({ override: 'used', b: async ({ a }, use) => { await use('own ' + a); } }); over('in use', async ({ override, b }) => { log(`${override} ${b}`); }); });
