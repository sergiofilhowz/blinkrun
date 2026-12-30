import { defineConfig } from '@playwright/test';
export default defineConfig({ testDir: './tests', reporter: [['list'], ['../dump.mjs']], workers: 2, projects: [{ name: 'one' }, { name: 'two', dependencies: ['one'], testMatch: /dep/ }] });
