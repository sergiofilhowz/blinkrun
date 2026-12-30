import { defineConfig } from '@playwright/test';
export default defineConfig({ reporter: [['list'], ['../dump.mjs']], retries: 1, projects: [{ name: 'broken', testMatch: 'broken.ts', teardown: 'cleanup' }, { name: 'cleanup', testMatch: 'cleanup.ts' }, { name: 'main', dependencies: ['broken'], testMatch: 'a.spec.ts' }] });
