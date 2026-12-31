// What the comparisons with Playwright and Node can't reach on Node:
//   node --experimental-vm-modules --expose-internals --no-warnings unit.test.ts
import assert from 'node:assert';
import { spawnSync } from 'node:child_process';
import * as fs from 'node:fs';
import * as os from 'node:os';
import vm from 'node:vm';
import { createRealm } from './realm.ts';
import { simulate } from './simulate.ts';

const realm = createRealm({ role: 'main', argv: [] });
for (const name of ['node/globals.ts', 'node/loader.ts']) realm.requireModule('blinkrun:' + name);

// Our engine gives a function's text as it was written, with its types; Node's was compiled.
const { parameterNames } = realm.requireModule('blinkrun:test/fixtures.ts'), pattern = 'First argument must use the object destructuring pattern: page';
for (const [text, names, message] of [
  ['({ page }: any) => {}', 'page'],
  ['async ({ page, context: c }: { page: Page; context: BrowserContext }, use: any) => {}', 'page,context'],
  ['({ page }: Foo<A, B> = {}) => {}', 'page'],
  ["({ a = { x: '}' }, b: { c, d } }: T, testInfo: TestInfo) => {}", 'a,b'],
  ['async function <T>({ page } /* x */ : { page: Page }) {}', 'page'],
  ['async fixture({ page }: { cb: () => void }) {}', 'page'],
  ['() => {}', ''], ['({}) => {}', ''], ['({ }: any, info: TestInfo) => {}', ''],
  ['(page: Page) => {}', '', pattern], ['(page?: Page<{ a: 1 }>) => {}', '', pattern], ['page => {}', '', pattern],
  ['({ ...rest }: any) => {}', '', 'Rest property "...rest" is not supported. List all used fixtures explicitly, separated by comma.'],
] as const) {
  let said: string | undefined;
  const fn = Object.defineProperty(() => {}, 'toString', { value: () => text });
  assert.equal(parameterNames(fn, undefined, (error: any) => { said = error.message; }).join(), names, text);
  assert.equal(said, message, text);
}

// A test whose declaration left no line on the stack still has a place: its file.
const { TestType } = realm.requireModule('blinkrun:test/type.ts'), { Suite } = realm.requireModule('blinkrun:test/suite.ts'), { setLoadingSuite } = realm.requireModule('blinkrun:test/type.ts');
const file = new Suite('x.spec.ts', 'file'), RealmError = vm.runInContext('Error', realm.context), take = RealmError.captureStackTrace;
file.location = realm.toRealm({ file: '/x.spec.ts', line: 0, column: 0 });
setLoadingSuite(file);
RealmError.captureStackTrace = (site: any) => { site.stack = 'Error'; };
const { test } = new TestType([]);
test('one', () => {});
test.describe('group', () => { test('two', () => {}); });
RealmError.captureStackTrace = take;
setLoadingSuite(undefined);
assert.equal(file.allTests().map((each: any) => `${each.title} ${each.location.file}:${each.location.line}`).join(), 'one /x.spec.ts:0,two /x.spec.ts:0');

// The longest groups first; what must follow each other does.
const { longestFirst } = realm.requireModule('blinkrun:runner/order.ts');
const groupOf = (name: string, projectId = '') => ({ name, projectId, tests: [...name].map(id => ({ id })) });
const sorted = (names: string[], times: Record<string, number>) => {
  const groups = names.map(name => groupOf(name, name[0] === 's' ? 'single' : ''));
  longestFirst(groups, { projects: [{ id: '' }, { id: 'single', workers: 1 }] }, new Map(Object.entries(times)));
  return groups.map(group => group.name).join();
};
assert.equal(sorted(['a', 'b', 'c'], {}), 'a,b,c');
assert.equal(sorted(['a', 'b', 'c', 'd'], { a: 5, b: 9, c: 5 }), 'd,b,a,c');
assert.equal(sorted(['ab', 'c', 'de'], { a: 5, b: 1, c: 10, d: 8 }), 'de,c,ab', 'a new test counts as the others of its group');
assert.equal(sorted(['a', 's1', 's2', 's3'], { a: 7, s: 0, 1: 1, 2: 2, 3: 9 }), 's1,s2,s3,a', 'a project with one worker keeps its order');
assert.equal(sorted(['a', 's1', 's2', 's3'], { a: 7, s: 0, 1: 1, 2: 2, 3: 3 }), 'a,s1,s2,s3');

{ // The run ends close to the best there is, and workers aren't changed for it more often than in Playwright's order.
  let seed = 1;
  const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647, sums = { playwright: 0, longest: 0, best: 0, before: 0, started: 0 };
  for (let round = 0; round < 10; round++) {
    const files = Array.from({ length: 120 }, (_, i): [string, number] => [`p${Math.floor(i / 40)}/f${i}`, Math.round(200 * Math.exp(3 * random() * random()) + (random() < 0.05 ? 12000 : 0))]);
    const playwright = await simulate(realm, files, 8, false), longest = await simulate(realm, files, 8, true);
    sums.playwright += playwright.ms; sums.before += playwright.started; sums.longest += longest.ms; sums.started += longest.started;
    sums.best += 300 + Math.max(files.reduce((sum, [, ms]) => sum + ms, 0) / 8, ...files.map(([, ms]) => ms));
  }
  assert(sums.longest < sums.best * 1.06 && sums.longest < sums.playwright * 0.85 && sums.started < sums.before, JSON.stringify(sums));
}

// How many workers when nobody says it, by CPUs and gigabytes.
const { defaultWorkers } = realm.requireModule('blinkrun:test/config.ts'), { advice } = realm.requireModule('blinkrun:runner/advice.ts');
for (const [cpus, gigabytes, workers] of [[4, 10, 12], [1, 2, 3], [2, 1, 2], [2, 0.3, 1], [8, 32, 16], [64, 32, 32], [4, 0.3, 2]]) assert.equal(defaultWorkers({ cpus: { available: cpus }, memory: { available: gigabytes * 2 ** 30 } }), workers, `${cpus} ${gigabytes}`);
{ // Three workers for 30 files are wanted all the time but at the end; 30 for three files never.
  const files = Array.from({ length: 30 }, (_, i): [string, number] => ['p/' + i, 1000]), few = await simulate(realm, files, 3, false), many = await simulate(realm, files.slice(0, 3), 30, false);
  assert(few.full > few.ms * 0.85 && few.full < few.ms, JSON.stringify(few));
  assert.equal(many.full, 0);
}
const run30 = { ms: 30000, full: 28000, cpu: 33600 };
assert.equal(advice(3, 12, 4, run30), '  3 workers (from the config) kept 4 CPUs 28% busy. Without that number blinkrun takes 12: try --workers=12');
assert.equal(advice(1, 3, 1, { ms: 30000, full: 30000, cpu: 6000 }), '  1 worker (from the config) kept 1 CPU 20% busy. Without that number blinkrun takes 3: try --workers=3');
for (const [workers, run] of [[12, run30], [3, { ...run30, full: 20000 }], [3, { ...run30, cpu: 80000 }]] as const) assert.equal(advice(workers, 12, 4, run), undefined);

// What only `blinkrun test` has: the memory of a worker. BLINKRUN: the program, in place of the library on Node.
const program = process.env.BLINKRUN ? [process.env.BLINKRUN] : [process.execPath, '--experimental-vm-modules', '--expose-internals', '--no-warnings', import.meta.dirname + '/host.ts'];
const cache = fs.mkdtempSync(os.tmpdir() + '/blinkrun-unit-');
process.on('exit', () => { for (const folder of [cache, ...['memory', 'order', 'simulated', 'stuck', 'threads'].map(name => '/tmp/blinkrun-' + name)]) fs.rmSync(folder, { recursive: true, force: true }); });
const runIn = (project: string, ...args: string[]) => spawnSync(program[0], [...program.slice(1), 'test', ...args], { cwd: `${import.meta.dirname}/${project}`, encoding: 'utf8', env: { ...process.env, FORCE_COLOR: '0', BLINKRUN_CACHE: cache } });
const run = (...args: string[]) => {
  const { status, stdout, stderr } = runIn('memory', '--reporter=list', ...args);
  return { status, stdout, stderr, counts: [...stdout.matchAll(/^  (\d+ (?:passed|failed|did not run))/gm)].map(each => each[1]).join() };
};
const over = /Error: worker used (\d+) MB \(limit (\d+) MB\)/;
{ // The configuration's limit; the tests after the one that failed run in another worker.
  const { status, stdout, counts } = run(), [, used, limit] = over.exec(stdout) ?? [];
  assert.equal(`${status} ${counts} ${limit}`, '1 1 failed,2 passed 300', stdout);
  assert(+used > 300 && +used < 1200, stdout);
  assert.match(stdout, /1\) memory\.spec\.ts:4:1 › takes much/);
  assert.doesNotMatch(stdout, /exited unexpectedly|Error in reporter/);
}
for (const limit of ['0', '4000']) { const { status, stdout, counts } = run('--worker-memory', limit); assert.equal(`${status} ${counts}`, '0 3 passed', stdout); }
for (const wrong of ['much', '-1', '1.5']) { const { status, stderr } = run('--worker-memory', wrong); assert.equal(status, 1); assert.match(stderr, /--worker-memory must be a number of megabytes, 0 for no limit/); }

// A client of PostgreSQL makes such a key for every connection.
if (process.platform === 'linux') { const { status, stdout } = runIn('threads', '--workers=1'); assert.equal(status, 0, stdout); assert.match(stdout, /3 passed/); }

{ // Each attempt that didn't end as expected keeps its journal once, with its pages if it failed before they went.
  const { stdout } = runIn('stuck', 'journal.spec.ts', '--workers=1', '--config=journal.config.ts'), lines = stdout.split('\n').filter(line => /^(kept|thing gone)/.test(line)).join('\n');
  const twice = (name: string, at: number, isLater = false) => [0, 1].flatMap(retry => { const kept = `kept ${retry} journal.spec.ts:${at} › ${name}`; return isLater ? ['thing gone', kept] : [kept, 'thing gone']; });
  assert.equal(lines, ['thing gone', ...twice('fails', 7), 'kept 0 journal.spec.ts:8 › passes at last', 'thing gone', 'thing gone', ...twice('is late', 9), 'thing gone', ...twice('is meant to fail and passes', 11), 'thing gone', ...twice('after it › fails afterwards', 15, true)].join('\n'), stdout);
}
{ // No test passes when the library itself fails. A worker in a loop without an end is ended after its limit; the tests that it left run in another one. A late answer is none of this.
  const { status, stdout, stderr } = runIn('stuck'), said = "The worker didn't answer any more and was ended: a loop without an end?", all = (stdout + stderr).replace(/\x1b\[\d+m/g, '');
  assert.equal(status, 1, all);
  for (const line of [/✘ .*› loops/, /✘ .*› waits for its hook/, /✓ .*› goes on in another worker/, /✓ .*› has a limit beyond timers/, /✓ .*› has no limit/, /✓ .*› answers late/, /✓ .*› leaves a loop behind/, /✘ .*› a mistake of the library/, /Error: ours/, /3 failed\n/, /5 passed/, /2 errors were not a part of any test/]) assert.match(stdout, line);
  for (const text of ['Test timeout of 400ms exceeded.', '"beforeAll" hook timeout of 400ms exceeded.', 'Fixture "thing" timeout of 400ms exceeded during teardown.']) assert.match(all, new RegExp(`${text.replaceAll('.', '\\.')}\\n *${said.replace('?', '\\?')}`));
}

// The times of earlier runs. The project's reporter tells which worker began a test: 0 got the first group.
const order = (...args: string[]) => { const { status, stdout, stderr } = runIn('order', ...args); assert.equal(status, 0, stdout + stderr); return stdout.trim().split('\n').sort((a, b) => +a.split(' ')[1] - +b.split(' ')[1] || 0); };
const times = () => fs.readdirSync(cache).filter(name => name.startsWith('times-')), keptIn = () => `${cache}/${times()[0]}`, kept = () => Object.values<number>(JSON.parse(fs.readFileSync(keptIn(), 'utf8')));
fs.rmSync(cache, { recursive: true });
assert.equal(order('--workers=2', '--file-order=playwright')[0], 'a 0');
assert(!fs.existsSync(cache) || !times().length, 'nothing is kept');
assert.equal(order('--workers=2')[0], 'a 0', 'nothing is known yet');
assert.equal(kept().length, 4);
assert.equal(Math.max(...kept()) >= 700, true);
assert.equal(order('--workers=2')[0], 'long 0');
assert.equal(order('--workers=2', '--file-order=playwright')[0], 'a 0');
assert.equal(order('--workers=1').join(), 'a 0,b 0,c 0,long 0', 'one worker: as Playwright');
order('--workers=2', 'a.spec.ts');
assert.equal(kept().length, 4, 'a run of one file forgets nothing');
for (const broken of ['', '{"a', 'null', '[1, "x"]', '{"a":"b"}']) { fs.writeFileSync(keptIn(), broken); assert.equal(order('--workers=2')[0], 'a 0', broken); }
assert.equal(order('--workers=2')[0], 'long 0');
assert.equal(times().length, 1, 'no file is left half written');
{ const { status, stderr } = runIn('order', '--file-order=shortest'); assert.equal(status, 1); assert.match(stderr, /Allowed choices are longest, playwright\./); }
// A trace of a test that passed is thrown away, with `on` it isn't.
for (const [mode, zips] of [['off', 0], ['retain-on-failure', 0], ['on', 4]] as const) { runIn('order', '--trace', mode); assert.equal(fs.readdirSync('/tmp/blinkrun-order', { recursive: true }).filter(name => String(name).endsWith('trace.zip')).length, zips, mode); }
fs.chmodSync(keptIn(), 0o400); fs.chmodSync(cache, 0o500);
assert.equal(order('--workers=2')[0], 'long 0', 'a folder that takes no files');
fs.chmodSync(cache, 0o700);
console.log('ok units');
process.exit(0);
