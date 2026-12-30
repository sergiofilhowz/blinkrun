import { defineConfig } from '@playwright/test';
export default defineConfig({
  reporter: [['list'], ['../dump.mjs']],
  projects: [
    { name: 'setup', testMatch: 'setup.ts', teardown: 'cleanup' }, { name: 'cleanup', testMatch: 'cleanup.ts' },
    { name: 'main', dependencies: ['setup'], testMatch: '*.spec.ts', testIgnore: '**/ignored*', grep: /first|second/, grepInvert: /not/ },
    { name: 'more', dependencies: ['main'], testMatch: ['{more,most}.spec.ts'], repeatEach: 2, outputDir: 'more-results', snapshotDir: 'shots', metadata: { a: 1 } },
  ],
});
