import { defineConfig } from '@playwright/test';
export default defineConfig({ timeout: 1500, reporter: [['list'], ['../dump.mjs']] });
