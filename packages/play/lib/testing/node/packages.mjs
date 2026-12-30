// Packages that specs often use, on the shims. They come from tools/project, or from BLINKRUN_PACKAGES; PGURL: a database to try pg on.
import { createRequire } from 'node:module';
import * as crypto from 'node:crypto';
import { inspect } from 'node:util';
const from = process.env.BLINKRUN_PACKAGES;
if (!from) { console.log('skipped'); process.exit(0); }
const require = createRequire(from + '/package.json');
const load = async name => (await import(import.meta.resolve ? 'file://' + require.resolve(name) : name));
const dotenv = await load('dotenv');
console.log(Object.keys(dotenv.default).sort(), dotenv.default.parse('A=1\n# c\nB="x\\ny"\nexport C=\'z\'\nD=`q`'));
const Y = require('yjs');
const a = new Y.Doc(), b = new Y.Doc();
a.clientID = 1; b.clientID = 2;
a.getText('t').insert(0, 'hello'); a.getMap('m').set('k', new Y.Array()); a.getMap('m').get('k').push([1, { x: 2 }, new Uint8Array([1, 2])]);
Y.applyUpdate(b, Y.encodeStateAsUpdate(a)); b.getText('t').insert(5, ' world'); Y.applyUpdate(a, Y.encodeStateAsUpdate(b, Y.encodeStateVector(a)));
console.log(a.getText('t').toString(), a.getMap('m').toJSON(), Buffer.from(Y.encodeStateAsUpdate(a)).toString('hex'));
const jwt = (await load('jsonwebtoken')).default;
const token = jwt.sign({ sub: 'u', iat: 1700000000 }, 'secret', { expiresIn: '100y' });
console.log(token, jwt.verify(token, 'secret'), jwt.decode(token, { complete: true }).header);
try { jwt.verify(token, 'other'); } catch (e) { console.log(e.name, e.message); }
const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
console.log(jwt.verify(jwt.sign({ a: 1, iat: 1 }, privateKey, { algorithm: 'RS256' }), publicKey));
await new Promise(r => jwt.sign({ cb: 1, iat: 5 }, 'secret', (e, t) => { console.log(e, t); r(); }));
const pg = (await load('pg')).default;
console.log(Object.keys(pg).sort().join(), typeof pg.Client);
if (process.env.PGURL) {
  const client = new pg.Client({ connectionString: process.env.PGURL });
  await client.connect();
  console.log((await client.query('select $1::int as n, $2::text as t, now() > $3 as late, $4::jsonb as j, $5::bytea as b', [5, 'é', new Date(0), { a: [1] }, Buffer.from('raw')])).rows);
  console.log((await client.query('select i, repeat(\'x\', 1000) as x from generate_series(1, 3000) i')).rows.length);
  await client.query('nope').catch(e => console.log(e.name, e.code, e.message, e.position));
  await client.end();
  const pool = new pg.Pool({ connectionString: process.env.PGURL, max: 3 });
  console.log((await Promise.all([1, 2, 3, 4, 5].map(n => pool.query('select $1::int * 2 as n', [n])))).map(r => r.rows[0].n));
  await pool.end();
  console.log(inspect(await new pg.Client({ host: '127.0.0.1', port: 1 }).connect().catch(e => e.code)));
}
