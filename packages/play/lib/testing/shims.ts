// Runs a file in the realm with the library's Node in place of the real one: `node --experimental-vm-modules shims.ts file.mjs`
import * as path from 'node:path';
import { createRealm } from './realm.ts';

const file = path.resolve(process.argv[2]);
const realm = createRealm({ role: 'main', argv: [file, ...process.argv.slice(3)] });
realm.requireModule('blinkrun:node/globals.ts');
realm.requireModule('blinkrun:node/loader.ts');
realm.N.onError = (error: any, kind: string, promise: any) => realm.requireModule('blinkrun:node/process.ts').reportError(error, kind, promise);
process.on('exit', code => { const own = realm.requireModule('blinkrun:node/process.ts').default; if (!own._exited) own.emit('exit', own.exitCode ?? code); });
await realm.importModule('file://' + file);
