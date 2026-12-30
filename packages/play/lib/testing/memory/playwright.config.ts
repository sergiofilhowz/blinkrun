import { defineConfig } from '@playwright/test';
// `workerMemory` is ours: Playwright reads past it.
export default defineConfig({ workers: 1, outputDir: '/tmp/blinkrun-memory', ...{ workerMemory: 300 } });
