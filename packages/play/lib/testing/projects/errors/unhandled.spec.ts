import { test, expect } from '@playwright/test';
test('rejects', async () => { void Promise.reject(new Error('nobody waited')); await new Promise(resolve => setTimeout(resolve, 100)); });
test('throws later', async () => { setTimeout(() => { throw new Error('in a timer'); }, 10); await new Promise(resolve => setTimeout(resolve, 100)); });
test('forgotten expect', async () => { void expect.poll(() => 1, { timeout: 50, intervals: [1000] }).toBe(2); await new Promise(resolve => setTimeout(resolve, 200)); });
test('fine', () => {});
