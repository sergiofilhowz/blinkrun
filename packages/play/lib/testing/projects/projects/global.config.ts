import { defineConfig } from '@playwright/test';
export default defineConfig({ reporter: [['list'], ['../dump.mjs']], testMatch: 'global.ts', globalSetup: './global-setup.ts', globalTeardown: './global-teardown.ts' });
