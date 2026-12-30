import { defineConfig } from '@playwright/test'

// The page, tested by the program it is about: ../kova-out/release/blinkrun test
export default defineConfig({
  testMatch: 'site.spec.ts',
  reporter: 'list',
  expect: { timeout: 15_000 },
  use: { baseURL: 'http://localhost:4179', viewport: { width: 1280, height: 900 } },
  webServer: { command: 'python3 -m http.server 4179 --bind 127.0.0.1', url: 'http://localhost:4179', stderr: 'ignore' },
})
