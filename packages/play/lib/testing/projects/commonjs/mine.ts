import { test } from '@playwright/test';
export const mine = test.extend<{ thing: number }>({ thing: 1 });
mine.beforeEach(() => {});
