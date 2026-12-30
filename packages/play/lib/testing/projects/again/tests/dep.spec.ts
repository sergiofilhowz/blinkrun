import { test } from '@playwright/test';
test('after', () => { throw new Error('dependent'); });
