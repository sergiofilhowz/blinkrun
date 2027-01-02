/** Gives groups of tests to workers, as Playwright's runner/dispatcher.js: a worker is used again while its fixtures fit, never after a failure;
 *  what a failed worker left goes to the next one, together with what is tried again. (See NOTICE.) */
import { otherEvents } from '../client/context.ts';
import { red } from '../client/colors.ts';
import * as path from '../node/path.ts';
import { wrap } from '../node/buffer.ts';
import type { Config, Project } from '../test/config.ts';
import type { Suite, TestCase } from '../test/suite.ts';
import { deferred, makeFolder } from '../test/util.ts';
import type { DoneMessage, WorkerData } from '../test/worker.ts';
import type { Group } from './collect.ts';
import type { Reporters } from './reporters/all.ts';

const N = globalThis.__blinkrun;

/** What decides about the run as a whole. */
export class Failures {
  count = 0;
  workerErrors = false;
  root?: Suite;
  _config: Config;
  constructor(config: Config) { this._config = config; }
  get most(): number { return this._config.config.maxFailures; }
  onTestEnd(test: TestCase) { if (test.outcome() === 'unexpected' && test.results.length > test.retries) this.count++; }
  get reached() { return this.most > 0 && this.count >= this.most; }
  result(): 'passed' | 'failed' {
    const tests = this.root?.allTests() ?? [];
    return this.workerErrors || this.reached || tests.some(test => !test.ok() || (this._config.failOnFlakyTests && test.outcome() === 'flaky')) ? 'failed' : 'passed';
  }
}

/** For a worker past its limit to say so, in ms: on a busy machine that takes a while. */
const PATIENCE = 5000;
let workerCount = 0;
const workers = new Map<number, Worker>();
const megabytes = (bytes: number) => Math.round(bytes / 1048576);
otherEvents.workerexit = (id, { code, signal, memory }) => { const worker = workers.get(id); workers.delete(id); worker?._exited(memory ? `worker used ${megabytes(memory.used)} MB (limit ${megabytes(memory.limit)} MB)` : `worker process exited unexpectedly (code=${code}, signal=${signal})`); };
N.onMessage = (sender, messages) => { const worker = workers.get(sender); if (worker) for (const [method, params] of messages) worker._message(method, params); };
/** The end of the run, whatever still runs. */
export const killWorkers = () => { for (const id of workers.keys()) N.killWorker(id); };

class Worker {
  id: number;
  index = workerCount++;
  slot: number;
  hash: string;
  projectId: string;
  failed = false;
  stopping = false;
  job?: Job;
  env: Record<string, string | null> = {};
  _artifacts: string;
  _dispatcher: Dispatcher;
  _gone = deferred();
  _timer = 0;
  /** It didn't answer any more: what the test would have said. */
  _stuck?: string;
  constructor(dispatcher: Dispatcher, group: Group, slot: number, project: Project, extraEnv: Record<string, string | null>) {
    this._dispatcher = dispatcher;
    this.slot = slot;
    this.hash = group.workerHash;
    this.projectId = group.projectId;
    this._artifacts = path.join(project.project.outputDir, `.playwright-artifacts-${this.index}`);
    makeFolder(this._artifacts);
    const { config } = dispatcher, { reporter, ...overrides } = config.overrides;
    void reporter;
    const data: WorkerData = {
      workerIndex: this.index, parallelIndex: slot, repeatEachIndex: group.repeatEachIndex, projectId: group.projectId, artifactsDir: this._artifacts,
      config: { file: config.config.configFile, dir: config.configDir }, overrides, metadata: JSON.parse(JSON.stringify(config.config.metadata)),
      env: { FORCE_COLOR: '1', DEBUG_COLORS: '1', ...changedEnv(), ...extraEnv }, live: dispatcher.reporters.live,
      kova: config.kova,
    };
    this.id = N.spawnWorker(data, { memory: Math.round(config.workerMemory * 1048576) });
    workers.set(this.id, this);
  }
  run(job: Job) { this.job = job; N.send(this.id, { method: 'run', file: job.group.file, entries: job.group.tests.map(test => ({ testId: test.id, retry: test.results.length })) }); }
  stop(failed = false): Promise<void> {
    if (failed) this.failed = true;
    if (!this.stopping) { this.stopping = true; N.send(this.id, { method: 'stop' }); }
    return this._gone.promise;
  }
  /** A worker whose test, hook or fixture is late tells its end or another limit at once. One that doesn't is caught, in a loop without an end of the test's own
   *  or of ours, and would hold up the run for good. Its after hooks and artifacts are lost. */
  _limit({ left, text }: { left?: number; text: string }) {
    if (this._timer) N.clearTimer(this._timer);
    this._timer = 0;
    if (left === undefined || left > 1e9) return; // Timers take no more than 2^31 ms.
    // In two halves: when this process was the busy one, what the worker said meanwhile is read between them.
    const end = () => { this._stuck = text; N.killWorker(this.id); };
    this._timer = N.setTimer(() => { this._timer = N.setTimer(end, PATIENCE / 2, false); }, Math.max(0, left) + PATIENCE / 2, false);
  }
  _exited(how: string) {
    this._limit({ text: '' });
    N.fs.remove(this._artifacts);
    this._dispatcher._workerGone(this);
    const { job, _stuck: stuck } = this;
    this.job = undefined;
    if (stuck) {
      const message = `${stuck}\nThe worker didn't answer any more and was ended: a loop without an end?`;
      if (job?.running) job.running.result.duration = Date.now() - job.running.result.startTime.getTime();
      if (job) job.done({ fatalErrors: [], skipTestsDueToSetupFailure: [], stoppedDueToUnhandledErrorInTestFail: false }, { message }, 'timedOut');
      else { this._dispatcher.failures.workerErrors = true; this._dispatcher.reporters.onError({ message }); }
      this._gone.resolve();
      return;
    }
    job?.done({ fatalErrors: [], skipTestsDueToSetupFailure: [], stoppedDueToUnhandledErrorInTestFail: false }, this.stopping ? undefined : { message: 'Error: ' + how });
    this._gone.resolve();
  }
  _message(method: string, params: any) {
    if (this._stuck) return; // Too late: it is being ended.
    if (method === 'testEnd' || method === 'done') this._limit({ text: '' });
    const { reporters, failures } = this._dispatcher;
    if (method === 'stdOut' || method === 'stdErr') {
      const chunk = typeof params.chunk === 'string' ? params.chunk : wrap(params.chunk), running = this.failed ? undefined : this.job?.running;
      running?.result[method === 'stdOut' ? 'stdout' : 'stderr'].push(chunk);
      reporters[method === 'stdOut' ? 'onStdOut' : 'onStdErr'](chunk, running?.test, running?.result);
    } else if (method === 'teardownErrors') {
      failures.workerErrors = true;
      for (const error of params.fatalErrors) reporters.onError(error);
    } else if (method === 'env') this.env = params;
    else if (method === 'limit') this._limit(params);
    else if (method === 'done') { const { job } = this; this.job = undefined; job?.done(params); } else (this.job as any)?.[method]?.(params);
  }
}
/** What this process changed in its environment: global setup and the configuration file do. */
export function changedEnv(): Record<string, string | null> {
  const before = N.process.env, now = globalThis.process.env as Record<string, string>, changes: Record<string, string | null> = {};
  for (const name of Object.keys(now)) if (before[name] !== now[name]) changes[name] = now[name];
  for (const name of Object.keys(before)) if (!(name in now)) changes[name] = null;
  return changes;
}

interface Slot { busy: boolean; worker?: Worker }

export class Dispatcher {
  config: Config;
  reporters: Reporters;
  failures: Failures;
  /** What workers of a project left in their environment: for the projects that depend on it. */
  produced = new Map<string, Record<string, string | null>>();
  _slots: Slot[] = [];
  _queue: Group[] = [];
  /** Groups that wait or run, by what they ask of a worker. */
  _counts = new Map<string, number>();
  _env = new Map<string, Record<string, string | null>>();
  /** What the groups take, when the longest come first, and the sum of those that wait. */
  _times?: Map<Group, number>;
  _waiting = 0;
  _stopped = true;
  _finished = deferred();
  /** For how long every worker was busy while tests waited, in ms. */
  full = 0;
  _fullSince?: number;
  constructor(config: Config, reporters: Reporters, failures: Failures) { this.config = config; this.reporters = reporters; this.failures = failures; }
  async run(groups: Group[], env: Map<string, Record<string, string | null>>, times?: Map<Group, number>) {
    this._queue = groups;
    this._times = times;
    for (const group of groups) this._waiting += this._known(group);
    this._env = env;
    for (const group of groups) this._count(group.workerHash, 1);
    this._stopped = false;
    if (this.failures.reached) void this.stop();
    for (let i = 0; i < this.config.config.workers; i++) this._slots.push({ busy: false });
    for (let i = 0; i < this._slots.length && this._queue.length; i++) this._schedule();
    this._measure();
    this._check();
    await this._finished.promise;
  }
  async stop() {
    if (this._stopped) return;
    this._stopped = true;
    await Promise.all(this._slots.map(slot => slot.worker?.stop()));
    this._check();
  }
  _known(group: Group) { const time = this._times?.get(group) ?? 0; return time === Infinity ? 0 : time; }
  _count(hash: string, change: number) { this._counts.set(hash, (this._counts.get(hash) ?? 0) + change); }
  _check() { if ((!this._queue.length || this._stopped) && !this._slots.some(slot => slot.busy)) this._finished.resolve(); }
  _schedule() {
    if (this._stopped) return;
    const may = (group: Group) => {
      const most = this.config.projects.find(p => p.id === group.projectId)!.workers;
      return !most || this._slots.filter(slot => slot.busy && slot.worker?.projectId === group.projectId).length < most;
    }, ready = (group: Group) => this._slots.find(s => !s.busy && s.worker?.hash === group.workerHash && !s.worker.stopping);
    let next = this._queue.findIndex(may);
    if (next < 0) return;
    // One worker in place of another costs its start, some 300 ms: one that is there goes on with what fits it while the longest group can wait without being the end of the run.
    if (this._times && this._times.get(this._queue[next])! <= this._waiting / this._slots.length + 300) next = Math.max(next, this._queue.findIndex(group => !!ready(group) && may(group)));
    const group = this._queue[next], slot = ready(group) ?? this._slots.find(s => !s.busy);
    if (!slot) return;
    this._queue.splice(next, 1);
    this._waiting -= this._known(group);
    slot.busy = true;
    void this._runJob(slot, new Job(group, this)).then(() => { slot.busy = false; this._check(); this._schedule(); this._measure(); });
  }
  _measure() {
    const now = N.now();
    if (this._fullSince !== undefined) this.full += now - this._fullSince;
    this._fullSince = !this._stopped && this._queue.length && this._slots.every(slot => slot.busy) ? now : undefined;
  }
  async _runJob(slot: Slot, job: Job) {
    const { group } = job;
    if (job.skipAll()) return;
    if (slot.worker && (slot.worker.hash !== group.workerHash || slot.worker.stopping)) {
      await slot.worker.stop();
      if (this._stopped) return;
    }
    const worker = (slot.worker ??= new Worker(this, group, this._slots.indexOf(slot), this.config.projects.find(p => p.id === group.projectId)!, this._env.get(group.projectId) ?? {}));
    job.worker = worker;
    worker.run(job);
    const { failed, rest } = await job.result.promise;
    this._count(group.workerHash, -1);
    if (failed) void worker.stop(true);
    else if (this._slots.filter(s => s.worker && !s.worker.stopping && s.worker.hash === worker.hash).length > this._counts.get(worker.hash)!) void worker.stop();
    if (!this._stopped && rest) { this._queue.unshift(rest); this._count(rest.workerHash, 1); }
  }
  _workerGone(worker: Worker) {
    this.produced.set(worker.projectId, { ...this.produced.get(worker.projectId), ...worker.env });
    const slot = this._slots.find(each => each.worker === worker);
    if (slot) slot.worker = undefined;
  }
}

interface Running { test: TestCase; result: any; steps: Map<string, any> }

/** One group in one worker, and what is left of it. Its methods are the worker's messages. */
class Job {
  group: Group;
  worker?: Worker;
  result = deferred<{ failed: boolean; rest?: Group }>();
  running?: Running;
  _dispatcher: Dispatcher;
  _left: Map<string, TestCase>;
  _open = new Map<string, Running>();
  _failed = new Set<TestCase>();
  _final = new Set<TestCase | Suite>();
  constructor(group: Group, dispatcher: Dispatcher) {
    this.group = group;
    this._dispatcher = dispatcher;
    this._left = new Map(group.tests.map(test => [test.id, test]));
  }
  testBegin({ testId, startWallTime }: any) {
    const test = this._left.get(testId);
    if (!test) return;
    const result = test._appendResult();
    this._open.set(testId, (this.running = { test, result, steps: new Map() }));
    result.parallelIndex = this.worker!.slot;
    result.workerIndex = this.worker!.index;
    result.startTime = new Date(startWallTime);
    this._dispatcher.reporters.onTestBegin(test, result);
  }
  testEnd(params: any) {
    const { failures } = this._dispatcher, open = this._open.get(params.testId);
    if (failures.reached) { params.status = 'interrupted'; params.errors = []; }
    if (!open) return;
    this._open.delete(params.testId);
    this._left.delete(params.testId);
    const { test, result } = open;
    result.duration = params.duration;
    result.errors = params.errors;
    result.status = params.status;
    result.annotations = params.annotations;
    test.annotations = [...params.annotations];
    test.expectedStatus = params.expectedStatus;
    test.timeout = params.timeout;
    if (result.status !== 'skipped' && result.status !== test.expectedStatus) this._failed.add(test);
    if (params.hasNonRetriableError) { this._final.add(test); for (let suite: Suite | undefined = test.parent; suite; suite = suite.parent) if (suite._parallelMode === 'serial') this._final.add(suite); }
    this._report(test, result);
    this.running = undefined;
  }
  stepBegin({ testId, stepId, parentStepId, title, category, wallTime, location }: any) {
    const open = this._open.get(testId);
    if (!open) return;
    const parent = parentStepId ? open.steps.get(parentStepId) : undefined;
    const step = { title, titlePath: (): string[] => [...parent?.titlePath() ?? [], title], parent, category, startTime: new Date(wallTime), duration: -1, steps: [], attachments: [], annotations: [], location };
    open.steps.set(stepId, step);
    (parent ?? open.result).steps.push(step);
    this._dispatcher.reporters.onStepBegin(open.test, open.result, step);
  }
  stepEnd({ testId, stepId, wallTime, error, annotations, suggestedRebaseline }: any) {
    const open = this._open.get(testId), step = open?.steps.get(stepId);
    if (!open || !step) return;
    step.duration = wallTime - step.startTime.getTime();
    if (error) step.error = error;
    if (suggestedRebaseline) this._dispatcher.reporters.rebaselines.push({ location: step.location, text: suggestedRebaseline });
    step.annotations = annotations;
    this._dispatcher.reporters.onStepEnd(open.test, open.result, step);
  }
  attach({ testId, stepId, name, contentType, path, body }: any) {
    const open = this._open.get(testId);
    if (!open) return;
    const attachment = { name, path, contentType, body: body === undefined ? undefined : wrap(body) };
    open.result.attachments.push(attachment);
    if (stepId) open.steps.get(stepId)?.attachments.push(attachment);
  }
  _report(test: TestCase, result: any) {
    const { reporters, failures } = this._dispatcher, before = failures.reached;
    reporters.onTestEnd(test, result);
    failures.onTestEnd(test);
    if (!failures.reached) return;
    this._dispatcher.stop().catch(() => {});
    if (!before) reporters.onError({ message: red(`Testing stopped early after ${failures.most} maximum allowed failures.`) });
  }
  _fail(test: TestCase, errors: any[], status = errors.length ? 'failed' : 'skipped') {
    let result = this._open.get(test.id)?.result;
    if (!result) { result = test._appendResult(); this._dispatcher.reporters.onTestBegin(test, result); }
    result.errors = [...errors];
    result.status = status;
    this._report(test, result);
    this._failed.add(test);
  }
  /** The first of them takes the errors; without tests they are the run's. */
  _skip(ids: Iterable<string>, errors: any[], status?: string) {
    const { failures, reporters } = this._dispatcher, given = new Set(ids);
    for (const test of [...this._left.values()]) {
      if (!given.has(test.id)) continue;
      if (!failures.reached) { this._fail(test, errors, status); errors = []; status = undefined; }
      this._left.delete(test.id);
    }
    if (errors.length) failures.workerErrors = true;
    for (const error of errors) reporters.onError(error);
  }
  done(params: DoneMessage, exit?: { message: string }, status?: string) {
    const { fatalErrors, skipTestsDueToSetupFailure: skipped, fatalUnknownTestIds: unknown } = params;
    if (!this._left.size && !this._failed.size && !fatalErrors.length && !skipped.length && !unknown && !exit && !params.stoppedDueToUnhandledErrorInTestFail) { this.result.resolve({ failed: false }); return; }
    for (const id of unknown ?? []) {
      const test = this._left.get(id);
      if (test) { this._left.delete(id); this._fail(test, [{ message: 'Test not found in the worker process. Make sure test title does not change.' }]); }
    }
    if (fatalErrors.length) this._skip(this._left.keys(), fatalErrors);
    this._skip(skipped, []);
    if (exit) this._skip(this.running ? [this.running.test.id] : [...this._left.keys()], [exit], status);
    // Again: what failed, with the whole of the outermost serial suite around it.
    const again = new Set<TestCase>(), serial = new Set<Suite>();
    for (const test of this._failed) {
      if (this._final.has(test)) continue;
      again.add(test);
      let outermost: Suite | undefined;
      for (let suite: Suite | undefined = test.parent; suite; suite = suite.parent) if (suite._parallelMode === 'serial') outermost = suite;
      if (outermost && !this._final.has(outermost)) serial.add(outermost);
    }
    this._skip([...this._left.values()].filter(test => { let suite: Suite | undefined = test.parent; while (suite && !serial.has(suite)) suite = suite.parent; return !!suite; }).map(test => test.id), []);
    for (const suite of serial) for (const test of suite.allTests()) again.add(test);
    const rest = [...this._left.values(), ...[...again].filter(test => test.results.length < test.retries + 1)];
    this.result.resolve({ failed: true, rest: rest.length ? { ...this.group, tests: rest } : undefined });
  }
  /** Tests that are known to be skipped need no worker. */
  skipAll(): boolean {
    if (this._dispatcher.failures.reached || !this.group.tests.every(test => test.expectedStatus === 'skipped')) return false;
    for (const test of this.group.tests) {
      const result = test._appendResult();
      this._dispatcher.reporters.onTestBegin(test, result);
      result.annotations = [...test.annotations];
      this._report(test, result);
    }
    return true;
  }
}
