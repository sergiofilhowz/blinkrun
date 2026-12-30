import { defineConfig } from '@playwright/test';

export default defineConfig({ testDir: '.', reporter: 'line', timeout: 20000, workers: 1 });
