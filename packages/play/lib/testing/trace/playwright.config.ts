import { defineConfig } from '@playwright/test';
export default defineConfig({ outputDir: 'results', reporter: 'line', workers: 1, timeout: 8000, use: { trace: 'on', viewport: { width: 640, height: 480 }, baseURL: 'http://app.test' } });
