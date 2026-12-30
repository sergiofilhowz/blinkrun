import { expect, test } from '@playwright/test';
import path from 'node:path';
import repl from 'node:repl';
import old, { called, file } from 'old';
import whole, { both, named } from './given';
import { own } from './declared';
// What Babel's CommonJS has in a file that is written with `import`.
test('names of CommonJS', () => {
  console.log(path.basename(__filename), path.relative(process.cwd(), __dirname) || 'here', path.basename(path.join(__dirname, 'mine.ts')));
  console.log(typeof require, typeof module, typeof exports, module.exports === exports, path.basename(module.filename), path.basename(require.resolve('./mine')), require('./package.json').name, require('path') === path);
  console.log(JSON.stringify(whole), named, both(2), own);
});
test('a package of CommonJS, and a module that few have', () => { console.log(old, called, file, typeof repl); });
test('the place of an error', () => { expect(__dirname, 'a line and a column').toBe(''); });
