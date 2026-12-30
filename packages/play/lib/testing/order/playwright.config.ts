import { defineConfig } from '@playwright/test';
export default defineConfig({ outputDir: '/tmp/blinkrun-order', reporter: './begun.ts' });
