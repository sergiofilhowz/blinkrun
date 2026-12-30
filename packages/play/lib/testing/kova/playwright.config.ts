import { defineConfig, devices } from '@playwright/test';

// One configuration for both kinds: `orders_spec.kova` counts as `orders.spec.ts`. Playwright itself runs the TypeScript ones.
const port = Number(process.env.PORT ?? 5394);
process.env.SHOP = `http://127.0.0.1:${port}`;

export default defineConfig({
  testMatch: ['src/**/*.spec.ts', 'twins/**/*.spec.ts'],
  timeout: 15_000,
  expect: { timeout: 3_000 },
  fullyParallel: false,
  use: { baseURL: process.env.SHOP, trace: 'retain-on-failure', screenshot: 'only-on-failure' },
  projects: [{ name: 'desktop', use: { ...devices['Desktop Chrome'] } }],
  webServer: { command: 'node server.mjs', url: process.env.SHOP, env: { PORT: String(port), FAULT: process.env.FAULT ?? '0' } },
});
