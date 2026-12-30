import { defineConfig } from '@playwright/test';
export default defineConfig({ timeout: 2000, reporter: [['list', { printSteps: true }], ['../dump.mjs']], expect: { timeout: 300 } });
