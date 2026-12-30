// How streams that write end: whom `end(…, callback)` and `write(…, callback)` call back, when, and with what.
import { Writable, Transform, PassThrough } from 'node:stream';
const rest = ms => new Promise(resolve => setTimeout(resolve, ms)), say = [];
const kinds = { write(c, e, cb) { setTimeout(cb, 5); } };
const watch = (name, w) => { for (const e of ['finish', 'close', 'error']) w.on(e, x => say.push(`${name} ${e} ${x?.message ?? ''} ${w.writableEnded} ${w.writableFinished}`)); return w; };
const back = name => error => say.push(`${name} ${error === undefined ? 'undefined' : error === null ? 'null' : `${error.code} ${error.message}`}`);
{ const w = watch('plain', new Writable(kinds)); say.push(`${w.writableEnded} ${w.writableFinished}`); w.end('x', back('plain back')); w.end(back('second end')); await rest(20); w.end(back('after the end')); w.end('more', back('more after the end')); }
await rest(20); say.push('--');
{ const w = watch('destroyed', new Writable(kinds)); w.end('x', back('destroyed back')); w.destroy(); w.end(back('after destroy')); }
await rest(20); say.push('--');
{ const w = watch('failed', new Writable(kinds)); w.write('x', back('failed write')); w.end(back('failed back')); w.destroy(new Error('mine')); }
await rest(20); say.push('--');
{ const w = watch('failing', new Writable({ write(c, e, cb) { cb(new Error('no')); } })); w.write('x', back('failing write')); w.end('y', back('failing back')); }
await rest(20); say.push('--');
{ const w = watch('unopened', new Writable(kinds)); w.destroy(); w.write('x', back('write when destroyed')); w.end(back('end when destroyed')); }
await rest(20); say.push('--');
{ const w = watch('pass', new PassThrough()); w.on('end', () => say.push('pass end')); w.end('x', back('pass back')); w.resume(); }
await rest(20);
for (const line of say) console.log(line);
