import type { FullConfig } from '@playwright/test';
export default async function setup(config: FullConfig) { console.log('global setup', config.projects.length, config.workers); process.env.FROM_GLOBAL = 'global'; return () => { console.log('returned teardown'); }; }
