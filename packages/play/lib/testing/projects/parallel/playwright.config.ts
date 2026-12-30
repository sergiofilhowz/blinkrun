import { defineConfig } from '@playwright/test';
export default defineConfig({ timeout: 1500, reporter: [['list'], ['../dump.mjs']], projects: [{ name: 'p1' }, { name: 'p2', use: { locale: 'de' }, testMatch: /hooks/ }] });
