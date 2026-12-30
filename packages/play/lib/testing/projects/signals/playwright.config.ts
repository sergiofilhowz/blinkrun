import { defineConfig } from '@playwright/test';
export default defineConfig({ testDir: './tests', reporter: [['list'], ['../dump.mjs']], workers: 1, globalTeardown: './teardown.ts' });
