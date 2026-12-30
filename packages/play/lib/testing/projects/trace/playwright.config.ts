import { defineConfig } from '@playwright/test';
// Several projects for the forms of the option.
const use: Record<string, any> = { plain: undefined, old: 'retry-with-trace', little: { mode: 'on', sources: false, attachments: false, snapshots: false }, kept: { mode: 'retain-on-failure' } };
export default defineConfig({ workers: 1, projects: Object.entries(use).map(([name, trace]) => ({ name, use: trace ? { trace } : {} })) });
