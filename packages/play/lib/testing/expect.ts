// `expect` for values: Playwright's own on Node, or the library's in its realm. Usage: expect.ts playwright|blinkrun <file for the lines>
import * as fs from 'node:fs';
import * as module from 'node:module';
import { createRealm } from './realm.ts';

const script = import.meta.dirname + '/expect/values.mjs', lines: string[] = [];
process.on('unhandledRejection', () => {});
if (process.argv[2] === 'playwright') {
  const { expect } = module.createRequire(process.env.PLAYWRIGHT + '/package.json')('./lib/matchers/expect.js');
  await (await import(script)).run(expect, (line: string) => lines.push(line));
} else {
  const realm = createRealm({ role: 'worker', argv: ['test'] });
  realm.requireModule('blinkrun:node/globals.ts');
  realm.requireModule('blinkrun:node/loader.ts');
  realm.requireModule('blinkrun:client/colors.ts').colors.enabled = true;
  const { expect } = realm.requireModule('blinkrun:expect/index.ts');
  await (await realm.importModule('file://' + script)).run(expect, (line: string) => lines.push(line));
}
fs.writeFileSync(process.argv[3], lines.join('\n') + '\n');
process.exit(0);
