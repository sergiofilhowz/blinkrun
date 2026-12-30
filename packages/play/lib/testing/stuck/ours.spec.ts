import { test } from '@playwright/test';
test('a mistake of the library', () => { (globalThis as any).__blinkrun.limitScripts = () => { throw new Error('ours'); }; });
