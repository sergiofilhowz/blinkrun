import { test, expect } from '@playwright/test';
test('good', () => {});
test('bad', () => { expect(process.env.GOOD).toBe('1'); });
test.describe('group', () => {
  test('bad too', { tag: '@slow' }, () => { throw new Error('no'); });
  test('fine', () => {});
});
