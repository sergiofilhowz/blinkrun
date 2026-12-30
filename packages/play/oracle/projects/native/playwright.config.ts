import { defineConfig } from '@playwright/test';

// What the native half answers, printed line by line beside what Chromium does: errors, logs, downloads, dialogs, DevTools.
export default defineConfig({ testDir: 'tests', reporter: 'list', timeout: 15000 });
