import { test } from '@playwright/test';
test('long', () => new Promise(resolve => setTimeout(resolve, 700)));
