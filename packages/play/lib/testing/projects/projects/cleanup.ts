import { test } from '@playwright/test';
test('cleans up', () => { console.log('cleanup', process.env.FROM_SETUP); });
