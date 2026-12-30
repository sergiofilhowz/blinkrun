// Runs a script or a module in Node with what `krun` gives it:
//   node --stack-size=900 node.cjs file.js|file.mjs
const { AsyncLocalStorage } = require('node:async_hooks')
const store = new AsyncLocalStorage()
const text = (x) => (typeof x === 'symbol' ? 'Symbol' : String(x))
globalThis.print = (...list) => console.log(list.map(text).join(' '))
globalThis.later = (f) => setImmediate(f)
globalThis.getContext = () => store.getStore()
globalThis.setContext = (v) => store.enterWith(v)
process.on('unhandledRejection', () => {})
const file = process.argv[2]
if (file.endsWith('.mjs')) import(require('node:path').resolve(file))
else require('node:vm').runInThisContext(require('node:fs').readFileSync(file, 'utf8'), { filename: file })
