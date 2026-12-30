/** What `@playwright/test`, `playwright/test`, `playwright` and `playwright-core` export. */
import { chromium, firefox, playwright, request, selectors, webkit } from './client/browser.ts';
import { TimeoutError } from './client/errors.ts';
import { expect, mergeExpects } from './expect/index.ts';
import { _baseTest, test } from './test/builtin.ts';
import { defineConfig } from './test/config.ts';
import { mergeTests } from './test/type.ts';

let filled = false;
/** The table is read when something asks for a device. */
const ask = (trap: keyof typeof Reflect) => (target: any, ...rest: any[]) => {
  if (!filled) { filled = true; Object.assign(target, playwright.devices); }
  return (Reflect[trap] as any)(target, ...rest);
};
const devices: Record<string, any> = new Proxy({}, { get: ask('get'), has: ask('has'), ownKeys: ask('ownKeys'), getOwnPropertyDescriptor: ask('getOwnPropertyDescriptor') });

export const errors = { TimeoutError };
export { _baseTest, chromium, defineConfig, devices, expect, firefox, mergeExpects, mergeTests, playwright, request, selectors, test, webkit };
export default test;
