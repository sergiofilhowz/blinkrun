import { defineConfig } from '@playwright/test';
export default defineConfig({ testDir: 'tests', timeout: 3000, reporter: [['list'], ['../dump.mjs']], expect: { timeout: 400 }, tag: '@all', metadata: { version: 1 } });
