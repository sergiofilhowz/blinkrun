import { test } from '@playwright/test'; test('breaks', () => { throw new Error('setup broke'); });
