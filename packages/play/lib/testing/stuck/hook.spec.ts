import { test } from '@playwright/test';
test.beforeAll(() => { test.setTimeout(400); while (true); });
test('waits for its hook', () => {});
