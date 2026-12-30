import { defineConfig } from '@playwright/test';
export default defineConfig({ outputDir: '/tmp/blinkrun-stuck', workers: 4, retries: 0, testIgnore: 'journal.spec.ts', reporter: 'list' });
