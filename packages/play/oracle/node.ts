// Runs an ES module in the realm with the library's Node around it, as `node file.mjs` would:
//     realm file://…/node.ts file.mjs
const N = (globalThis as any).__blinkrun;
N.requireModule('blinkrun:node/globals.ts');
N.requireModule('blinkrun:node/loader.ts');
N.onError = (error: any, kind: string, promise: any) => N.requireModule('blinkrun:node/process.ts').reportError(error, kind, promise);
const [, file, ...rest] = N.process.argv;
process.argv = [process.execPath, file, ...rest];
await N.importModule('file://' + file);
