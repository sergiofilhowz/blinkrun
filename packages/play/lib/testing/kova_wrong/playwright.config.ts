import { defineConfig } from '@playwright/test';

// Everything that can go wrong with a spec in Kova. testing/kova.test.sh says what has to come of it.
export default defineConfig({ testDir: 'src', testIgnore: '**/apart/**', timeout: 2_000, expect: { timeout: 300 }, workers: 1, use: { screenshot: 'only-on-failure', trace: 'retain-on-failure' } });
