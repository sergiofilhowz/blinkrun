import { test } from '@playwright/test';
test.afterEach(() => { console.log('after it'); });
test('answers late', () => { test.setTimeout(300); const end = Date.now() + 2000; while (Date.now() < end); });
