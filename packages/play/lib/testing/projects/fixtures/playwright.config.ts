import { defineConfig } from '@playwright/test';
export default defineConfig<{ colour: string; list: number[] }>({ timeout: 1000, reporter: [['list'], ['../dump.mjs']], use: { colour: 'from config' }, projects: [{ name: 'one' }, { name: 'two', testMatch: /options/, use: { colour: 'from project', list: [7] } }] });
