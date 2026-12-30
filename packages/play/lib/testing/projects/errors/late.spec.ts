import { test, expect } from '@playwright/test';
test.fail('expected failure that times out', async () => { await new Promise(resolve => setTimeout(resolve, 5000)); });
test('interval', async () => { const timer = setInterval(() => {}, 10); await new Promise(resolve => setTimeout(resolve, 30)); clearInterval(timer); expect(1).toBe(1); });
test('forgets a step', async () => { void test.step('goes on', async () => { await new Promise(resolve => setTimeout(resolve, 300)); }); });
test.afterEach(async () => { console.log(test.info().status, test.info().expectedStatus); });
