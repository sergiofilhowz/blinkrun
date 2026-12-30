// The kernels in Node: `node [--jitless] node.js [name…]` prints the nanoseconds of an operation.
const { performance } = require('node:perf_hooks');
(0, eval)(require('node:fs').readFileSync(`${__dirname}/kernels.js`, 'utf8'));
const wanted = process.argv.slice(2);
for (const name of Object.keys(kernels)) {
  if (wanted.length && !wanted.includes(name)) continue;
  let best = Infinity;
  for (let i = 0; i < 7; i++) {
    const start = performance.now();
    const count = kernels[name]();
    best = Math.min(best, ((performance.now() - start) * 1e6) / count);
  }
  console.log(`${name}\t${best.toFixed(1)}\t${sink}`);
}
