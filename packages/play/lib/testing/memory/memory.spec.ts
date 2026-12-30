import { test, expect } from '@playwright/test';

test('before', () => {});
test('takes much', async () => {
  const parts: Uint8Array[] = [];
  for (let i = 0; i < 16; i++) { parts.push(new Uint8Array(32 << 20).fill(i + 1)); await new Promise(resolve => setTimeout(resolve, 60)); }
  expect(parts.reduce((sum, part) => sum + part.length, 0)).toBe(512 << 20);
});
test('after', () => {});
