import { test } from '@playwright/test'; test('sees it', () => { console.log(process.env.FROM_GLOBAL); }); test('slow', async () => { await new Promise(resolve => setTimeout(resolve, 5000)); });
