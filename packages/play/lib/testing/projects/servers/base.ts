import { defineConfig } from '@playwright/test';
export const serve = (webServer: any, more: any = {}) => defineConfig({ testDir: './tests', reporter: [['list'], ['../dump.mjs']], workers: 1, ...more, webServer });
