import { test } from '@playwright/test';
test.afterEach(() => { console.log('after each'); });
test.afterAll(() => { console.log('after all'); });
test('first', () => {});
test('interrupts', async () => { process.kill(process.ppid, 'SIGINT'); await new Promise(resolve => setTimeout(resolve, 5000)); });
test('never', () => {});
