import { defineConfig } from '@playwright/test';
export default defineConfig({ outputDir: '/tmp/blinkrun-stuck', testMatch: 'journal.spec.ts', reporter: 'list' });
