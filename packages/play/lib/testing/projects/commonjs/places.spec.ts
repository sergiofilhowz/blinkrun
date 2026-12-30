import { expect, test, test as renamed } from '@playwright/test';
import {
  mine,
} from './mine';

test('plain', () => {});
  test('indented', () => {});
test.describe('group', () => {
  test('inside', () => {});
  test.skip('skipped', () => {});
});
test
  ('on the next line', () => {});
test ('after a space', () => {});
renamed('renamed', () => {});
mine('from a file', ({ thing }) => { expect(thing).toBe(1); });
const other = test;
other('through a constant', () => {});
test('fails', () => { expect(1).toBe(2); });
