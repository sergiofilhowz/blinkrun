import { test } from '@playwright/test';
test('sets up', () => { process.env.FROM_SETUP = 'yes'; console.log('setup'); });
