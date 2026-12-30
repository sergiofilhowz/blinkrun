// Compares the page API and `expect` with Playwright's: runs pages/<name>.mjs on both, in the container (see client.test.sh).
import * as fs from 'node:fs';
import * as module from 'node:module';
import { createRealm } from './realm.ts';
import { addChromium } from './chromium.ts';
import { startServer } from './pages/server.mjs';

const out = process.argv[3], name = process.argv[4], script = `${import.meta.dirname}/pages/${name}.mjs`;
const server = await startServer();
const lines: string[] = [];
if (process.argv[2] === 'playwright') {
  const playwright = module.createRequire(process.env.PLAYWRIGHT_CORE + '/package.json')('./index.js');
  const { expect } = module.createRequire(process.env.PLAYWRIGHT + '/package.json')('./lib/matchers/expect.js');
  await (await import(script)).run(playwright, server.url, (line: string) => lines.push(line), expect);
} else {
  const realm = createRealm({ role: 'worker', argv: ['test'] });
  await addChromium(realm);
  realm.requireModule('blinkrun:node/globals.ts');
  realm.requireModule('blinkrun:node/loader.ts');
  realm.requireModule('blinkrun:client/locators.ts');
  const { playwright } = realm.requireModule('blinkrun:client/browser.ts');
  const { expect } = realm.requireModule('blinkrun:expect/index.ts');
  await (await realm.importModule('file://' + script)).run(playwright, server.url, (line: string) => lines.push(line), expect);
}
fs.writeFileSync(`${out}/${name}.${process.argv[2]}.txt`, lines.join('\n') + '\n');
process.exit(0);
