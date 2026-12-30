import { defineConfig, devices } from '@playwright/test';
export default defineConfig({
  testDir: 'tests', timeout: 5000, expect: { timeout: 500, toHaveScreenshot: { animations: 'disabled' } }, reporter: [['list'], ['../dump.mjs']],
  use: { ...devices['Desktop Chrome'], actionTimeout: 700, navigationTimeout: 1500, screenshot: 'only-on-failure', baseURL: 'http://app.test/base/', testIdAttribute: 'data-qa', locale: 'pt-BR' },
});
