import { test, expect } from '@playwright/test';
test('not this', () => {});
test.only('this one', () => { expect('<a & "b">').toBe("]]> '"); });
test.describe.only('and these', () => { test('p', () => {}); test('q', async () => { test.info().annotations.push({ type: 'x', description: 'y' }); console.log('to junit'); }); });
