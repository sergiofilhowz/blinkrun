/** The entry of the library: `blinkrun:main`. Main and workers begin here. */
import './node/globals.ts';
import './node/loader.ts';

const N = globalThis.__blinkrun;

N.onError = (error, kind, promise) => N.requireModule('blinkrun:node/process.ts').reportError(error, kind, promise);
N.asLocator = selector => N.requireModule('blinkrun:client/locators.ts').asLocator(selector);
if (N.role === 'worker') N.requireModule('blinkrun:test/worker.ts').startWorker();
else void N.requireModule('blinkrun:runner/run.ts').main();
