import { test, expect } from '@playwright/test';
export async function helper() { await test.step('in a helper', async () => { expect([1, 2]).toContain(3); }); }
export async function boxed() { await test.step('boxed step', async () => { throw new Error('in the box'); }, { box: true }); }
