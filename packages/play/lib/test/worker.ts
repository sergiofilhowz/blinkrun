/** A worker: runs groups of tests of one project, one after another, and tells the main process. After a failure it runs its
 *  afterAll hooks and tears down; the main process starts a new one. The order of things is that of Playwright's worker/workerMain.js. (See NOTICE.) */
import { colors, red } from '../client/colors.ts';
import { closeAll } from '../client/browser.ts';
import type { Config, ConfigLocation, Overrides, Project } from './config.ts';
import { loadConfig } from './config.ts';
import { FixtureRunner, PoolBuilder, sameParameters } from './fixtures.ts';
import { setCurrentTestInfo } from './globals.ts';
import { TestInfo, TestSkipError } from './info.ts';
import type { StepData } from './info.ts';
import { bindToProject, loadSpec, repeat } from './load.ts';
import type { Suite, TestCase } from './suite.ts';
import { limit } from './timeouts.ts';
import type { Runnable, Slot } from './timeouts.ts';
import { deferred, relativeFile, serializeError } from './util.ts';
import type { TestError } from './util.ts';

const N = globalThis.__blinkrun;

/** `N.workerData`. */
export interface WorkerData {
  workerIndex: number; parallelIndex: number; repeatEachIndex: number; projectId: string; artifactsDir: string;
  config: ConfigLocation; overrides: Overrides; metadata: any;
  /** What the main process changed in its environment since it began; null takes a name away. */
  env: Record<string, string | null>;
  /** Does a reporter show steps while they run? */
  live: boolean;
  /** Specs in Kova, which the main process has built. */
  kova?: import('./kova_build.ts').KovaSpec[];
}
export interface RunMessage { method: 'run'; file: string; entries: { testId: string; retry: number }[] }
export interface DoneMessage { fatalErrors: TestError[]; skipTestsDueToSetupFailure: string[]; fatalUnknownTestIds?: string[]; stoppedDueToUnhandledErrorInTestFail: boolean }

let data: WorkerData;
// Messages of steps wait for the next one that matters: a hundred small messages cost more than one of a hundred.
let waiting: [string, any][] = [];
function tell(method: string, params: any, later = false) {
  waiting.push([method, params]);
  if (later && waiting.length < 200) return;
  const list = waiting;
  waiting = [];
  N.send(0, list);
}

limit.tell = (left, text, later) => tell('limit', { left, text }, later);

let config: Config, project: Project, pools: PoolBuilder;
const fixtures = new FixtureRunner();
const bound = new Map<string, Suite>();
/** Failures that belong to no test. */
let fatalErrors: TestError[] = [];
let current: TestInfo | undefined;
let stopped = false, cleaned = false, stoppedByUnhandled = false;
let running = Promise.resolve();
let skipRest: Suite | undefined;
/** Suites whose beforeAll hooks ran and whose afterAll hooks didn't yet, with what their modifiers said. */
let active = new Map<Suite, any[]>();
const lastTests: TestCase[] = [];
let testCount = 0;

function stop(): Promise<void> {
  if (!stopped) { stopped = true; current?._interrupt(); }
  return running;
}
function unhandled(error: any) {
  if (!current) {
    if (!fatalErrors.length) fatalErrors.push(serializeError(error));
    void stop();
    return;
  }
  if (!current._hasUnhandledError) { current._hasUnhandledError = true; current._failWithError(error); }
  // `test.fail()` with an expect that nobody awaited: this worker is as good as before.
  if (current.expectedStatus === 'failed' && error instanceof Error && (error as any).matcherResult) return;
  stoppedByUnhandled = true;
  void stop();
}
async function load() {
  if (config) return;
  const loaded = await loadConfig(data.config, data.overrides, data.metadata), found = loaded.projects.find(p => p.id === data.projectId);
  if (!found) throw new Error(`Project "${data.projectId}" not found in the worker process. Make sure project name does not change.`);
  (loaded as any).artifactsDir = data.artifactsDir;
  project = found;
  config = loaded;
  if (data.kova) N.requireModule('blinkrun:test/kova_build.ts').setKovaSpecs(data.kova);
  pools = new PoolBuilder(project);
  fixtures.workerFixtureTimeout = project.project.timeout;
}

async function run({ file, entries }: RunMessage) {
  const finished = deferred();
  running = finished.promise;
  const left = new Map(entries.map(entry => [entry.testId, entry]));
  let unknown: string[] | undefined;
  try {
    await load();
    let whole = bound.get(file);
    if (!whole) {
      whole = bindToProject(project, await loadSpec(file, config));
      repeat(project, whole, data.repeatEachIndex);
      bound.set(file, whole);
    }
    const tests = whole._clone(test => { if (!left.has(test.id)) return false; test._pool ??= pools.build(test); return true; }).allTests();
    if (tests.length) {
      active = new Map();
      cleaned = false;
      for (let i = 0; i < tests.length && !(stopped && cleaned); i++) {
        const { retry } = left.get(tests[i].id)!;
        left.delete(tests[i].id);
        await runTest(tests[i], retry, tests[i + 1]);
      }
    } else { unknown = [...left.keys()]; void stop(); }
  } catch (error) {
    fatalErrors.push(serializeError(error));
    void stop();
  }
  const skipped = (skipRest?.allTests() ?? []).filter(test => left.has(test.id)).map(test => test.id);
  tell('done', { fatalErrors, skipTestsDueToSetupFailure: skipped, fatalUnknownTestIds: unknown, stoppedDueToUnhandledErrorInTestFail: stoppedByUnhandled } satisfies DoneMessage);
  fatalErrors = [];
  skipRest = undefined;
  finished.resolve();
}

/** Every step is done, whatever failed before it; the first failure counts. */
class Failures {
  first?: { error: any };
  async attempt(run: () => Promise<void>) { try { await run(); } catch (error) { this.first ??= { error }; } }
  raise() { if (this.first) throw this.first.error; }
}
const suitesOf = (test: TestCase | undefined): Suite[] => { const all: Suite[] = []; for (let suite = test?.parent; suite; suite = suite.parent) all.unshift(suite); return all; };

async function runTest(test: TestCase, retry: number, next: TestCase | undefined) {
  const info = new TestInfo(config, project, data, test, retry, {
    step: (begin, payload) => tell(begin ? 'stepBegin' : 'stepEnd', payload, !data.live),
    attach: payload => tell('attach', payload, true),
  });
  const annotate = (annotation: any) => {
    info.annotations.push(annotation);
    if (annotation.type === 'fixme' || annotation.type === 'skip') info.expectedStatus = 'skipped';
    else if (annotation.type === 'fail') { if (info.expectedStatus !== 'skipped') info.expectedStatus = 'failed'; } else if (annotation.type === 'slow') info._timeouts.slow();
  };
  if (!stopped) fixtures.setPool(test._pool);
  const suites = suitesOf(test), inner = [...suites].reverse(), later = new Set(suitesOf(next));
  info._timeouts.setTimeout(test.timeout);
  test.annotations.forEach(annotate);
  for (const suite of suites) active.get(suite)?.forEach(annotate);
  current = info;
  setCurrentTestInfo(info);
  tell('testBegin', { testId: info.testId, startWallTime: info._startTime });

  const isSkipped = info.expectedStatus === 'skipped';
  if (isSkipped && next && !inner.some(suite => active.has(suite) && !later.has(suite) && suite._hooks.some(hook => hook.type === 'afterAll'))) {
    info.status = 'skipped';
    ended(info);
    return;
  }
  testCount++;
  lastTests.push(test);
  if (lastTests.length > 10) lastTests.shift();

  let afterEach = false;
  info._allowSkips = true;
  try {
    const trace = test._pool?.resolve('trace')?.fn;
    if (trace && trace !== 'off') await info._runWithTimeout({ type: 'test' }, async () => { info._trace = N.requireModule('blinkrun:trace/test.ts').traceOf(info, trace); });
    if (stopped || isSkipped) info.status = 'skipped';
    else {
      N.fs.remove(info.outputDir);
      let params: any = null;
      await info._runAsStep({ title: 'Before Hooks', category: 'hook' }, async () => {
        for (const suite of suites) await beforeAll(suite, info);
        afterEach = true;
        await eachHooks(suites, 'beforeEach', info);
        params = await fixtures.params(test.fn, info, 'test', { type: 'test' });
      });
      const { fn } = test;
      if (params) await info._runWithTimeout({ type: 'test' }, async () => { await fn(params, info); });
    }
  } catch (error) { notPassed(info, error); }
  info.duration = info._timeouts.test.elapsed | 0;
  // While its pages are still there, unless it only fails after that.
  let isKept = false;
  const keepJournal = () => { if (!isKept && info._isFailure()) { isKept = true; N.keepJournal?.(`${info.titlePath[0]}:${info.line} › ${info.titlePath.slice(1).join(' › ')}`); } };
  keepJournal();

  const slot: Slot = { timeout: !project.project.timeout || !info.timeout ? 0 : Math.max(project.project.timeout, info.timeout), elapsed: 0 };
  await asHook('After Hooks', info, async failures => {
    await failures.attempt(() => info._runWithTimeout({ type: 'test', slot }, async () => { await info._onTestFunctionEnd?.(); }));
    if (afterEach) await failures.attempt(() => eachHooks(inner, 'afterEach', info, slot));
    await failures.attempt(() => fixtures.tearDownScope('test', info, { type: 'test', slot }));
    for (const suite of inner) if (!later.has(suite) || info._isFailure()) await failures.attempt(() => afterAll(suite, info));
  });
  if (info._isFailure()) stopped = true;
  if (stopped) {
    cleaned = true;
    const slot: Slot = { timeout: project.project.timeout, elapsed: 0 };
    await asHook('Worker Cleanup', info, async failures => {
      await failures.attempt(() => fixtures.tearDownScope('test', info, { type: 'test', slot }));
      for (const suite of inner) await failures.attempt(() => afterAll(suite, info));
      await failures.attempt(() => fixtures.tearDownScope('worker', info, { type: 'teardown', slot }));
    });
  }
  keepJournal();
  await test._after?.(info);
  const trace = info._trace;
  if (trace) await info._runWithTimeout({ type: 'test', slot: { timeout: project.project.timeout, elapsed: 0 } }, () => trace.finish()).catch(() => {});
  info.duration = (info._timeouts.test.elapsed + slot.elapsed) | 0;
  current = undefined;
  setCurrentTestInfo(undefined);
  ended(info);
  const { preserveOutput } = config.config;
  if (preserveOutput !== 'always' && !(preserveOutput === 'failures-only' && info._isFailure())) N.fs.remove(info.outputDir);
}
async function asHook(title: string, info: TestInfo, run: (failures: Failures) => Promise<void>) {
  try { await info._runAsStep({ title, category: 'hook' }, async () => { const failures = new Failures(); await run(failures); failures.raise(); }); } catch (error) { notPassed(info, error); }
}
/** `info` has the errors of the test already. One that it doesn't know is ours, and the test may not have run at all. */
function notPassed(info: TestInfo, error: any) { if (info.status === 'passed') info._failWithError(error); }
function ended(info: TestInfo) {
  limit.deadline = 0;
  tell('testEnd', { testId: info.testId, duration: info.duration, status: info.status, errors: info.errors, hasNonRetriableError: info._hasNonRetriableError, expectedStatus: info.expectedStatus, annotations: info.annotations, timeout: info.timeout });
}

type HookType = 'beforeAll' | 'afterAll' | 'beforeEach' | 'afterEach';
/** Modifiers with a function run as hooks: `test.skip(({ browserName }) => …)`. */
function hooksOf(suite: Suite, type: HookType, info: TestInfo): { title: string; location: any; type: Runnable['type']; fn: any }[] {
  const all: any[] = [];
  if (type === 'beforeAll' || type === 'beforeEach') {
    for (const modifier of suite._modifiers) {
      if ((fixtures.needsOnlyWorkerFixtures(modifier.fn) ? 'beforeAll' : 'beforeEach') !== type) continue;
      const fn = async (params: any) => { const result = await modifier.fn(params); info._modifier(modifier.type, modifier.location!, [!!result, modifier.description]); };
      sameParameters(modifier.fn, fn);
      all.push({ title: `${modifier.type} modifier`, location: modifier.location, type: modifier.type, fn });
    }
  }
  return [...all, ...suite._hooks.filter(hook => hook.type === type)];
}
const stepOf = (hook: any): StepData => ({ title: hook.title, category: 'hook', location: hook.location });
async function beforeAll(suite: Suite, info: TestInfo) {
  if (active.has(suite)) return;
  const said: any[] = [];
  active.set(suite, said);
  await allHooks(suite, info, 'beforeAll', said);
}
async function afterAll(suite: Suite, info: TestInfo) { if (active.delete(suite)) await allHooks(suite, info, 'afterAll'); }
async function allHooks(suite: Suite, info: TestInfo, type: HookType, said?: any[]) {
  const failures = new Failures();
  for (const hook of hooksOf(suite, type, info)) {
    try {
      await info._runAsStep(stepOf(hook), async () => {
        const runnable: Runnable = { type: hook.type, slot: { timeout: project.project.timeout, elapsed: 0 }, location: hook.location }, before = new Set(info.annotations);
        try { await fixtures.run(hook.fn, info, 'all-hooks-only', runnable); } finally {
          said?.push(...info.annotations.filter(annotation => !before.has(annotation)));
          await fixtures.tearDownScope('test', info, runnable);
        }
      });
    } catch (error) {
      failures.first ??= { error };
      if (type !== 'beforeAll') continue;
      if (error instanceof TestSkipError) break;
      skipRest ??= suite;
    }
  }
  failures.raise();
}
async function eachHooks(suites: Suite[], type: HookType, info: TestInfo, slot?: Slot) {
  const failures = new Failures();
  for (const hook of suites.flatMap(suite => hooksOf(suite, type, info))) {
    const runnable: Runnable = { type: hook.type, location: hook.location, slot };
    if (info._timeouts.isExhausted(runnable)) continue;
    try { await info._runAsStep(stepOf(hook), () => fixtures.run(hook.fn, info, 'test', runnable)); } catch (error) {
      failures.first ??= { error };
      if (error instanceof TestSkipError) break;
    }
  }
  failures.raise();
}

/** The end of this worker: what is still up comes down, and errors of that go to the run. */
async function finish() {
  try {
    await stop();
    if (config) {
      const info = new TestInfo(config, project, data, undefined, 0, { attach() {} }), runnable: Runnable = { type: 'teardown' };
      for (const scope of ['test', 'worker'] as const) await fixtures.tearDownScope(scope, info, runnable).catch(() => {});
      await info._runWithTimeout(runnable, closeAll).catch(() => {});
      fatalErrors.push(...info.errors);
    }
  } catch (error) { fatalErrors.push(serializeError(error)); }
  if (fatalErrors.length) {
    nameLastTests(fatalErrors.at(-1)!);
    tell('teardownErrors', { fatalErrors });
  }
  tell('env', changesSince(firstEnv));
  N.process.exit(0);
}
function nameLastTests(error: TestError) {
  if (!lastTests.length) return;
  const count = testCount === 1 ? '1 test' : `${testCount} tests`, name = project.project.name;
  const text = ['', '', red(`Failed worker ran ${count}${lastTests.length < testCount ? `, last ${lastTests.length} tests were` : ''}:`),
    ...lastTests.map(test => `${name ? `[${name}] \u203A ` : ''}${relativeFile(test.location.file)}:${test.location.line}:${test.location.column} \u203A ${test.titlePath().slice(1).join(' \u203A ')}`)].join('\n');
  if (error.message !== undefined) {
    if (error.stack?.includes(error.message)) error.stack = error.stack.replace(error.message, () => error.message + text);
    error.message += text;
  } else if (error.value !== undefined) error.value += text;
}

/** Begins to listen; nothing else, so that a realm can be cloned from here. */
export function startWorker() {
  colors.enabled = true;
  N.onMessage = (_sender, message) => {
    data ??= setUp();
    if (message.method === 'run') void run(message);
    else if (message.method === 'stop') void finish();
  };
}
let firstEnv: Record<string, string> = {};
function changesSince(before: Record<string, string>): Record<string, string | null> {
  const now = globalThis.process.env as Record<string, string>, changes: Record<string, string | null> = {};
  for (const name of Object.keys(now)) if (now[name] !== before[name]) changes[name] = now[name];
  for (const name of Object.keys(before)) if (!(name in now)) changes[name] = null;
  return changes;
}
function setUp(): WorkerData {
  const given: WorkerData = N.workerData, { process } = globalThis;
  for (const name of Object.keys(given.env)) { const value = given.env[name]; if (value === null) delete process.env[name]; else process.env[name] = value; }
  process.env.TEST_WORKER_INDEX = String(given.workerIndex);
  process.env.TEST_PARALLEL_INDEX = String(given.parallelIndex);
  firstEnv = { ...process.env };
  process.on('unhandledRejection', unhandled);
  process.on('uncaughtException', unhandled);
  // Ctrl+C reaches the whole process group; the main process says when to stop.
  process.on('SIGINT', () => {});
  process.on('SIGTERM', () => {});
  N.requireModule('blinkrun:node/process.ts').setOutput((fd: number, chunk: any) => { current?._trace?.output(fd, chunk); tell(fd === 1 ? 'stdOut' : 'stdErr', { chunk }); });
  return given;
}
