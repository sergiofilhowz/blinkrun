/** `testInfo`: the running test, its steps, its output files and its errors. (See NOTICE.) */
import type { Call } from '../client/api.ts';
import { framesOf, firstPlace, callSite, stackLines } from '../client/stack.ts';
import type { Frame, Location, Site } from '../client/stack.ts';
import { mimeOf, withQuotes } from '../client/strings.ts';
import * as path from '../node/path.ts';
import { stepZone } from './globals.ts';
import type { TestCase } from './suite.ts';
import { TestTimeoutError, Timeouts, never } from './timeouts.ts';
import type { Runnable } from './timeouts.ts';
import { located } from './type.ts';
import { makeFolder, sanitize, serializeError, sha1, shortName, trimLong } from './util.ts';
import type { TestError } from './util.ts';

const N = globalThis.__blinkrun;

export class TestSkipError extends Error {}
class StepSkipError extends Error {}
const failedStep = Symbol('step');

export interface StepData { category: string; title: string; shortTitle?: string; apiName?: string; params?: any; group?: string; location?: Location; site?: Site; box?: boolean; infectParentStepsWithError?: boolean; parent?: Step; call?: Call }
class Step {
  id: string;
  category: string;
  title: string;
  shortTitle?: string;
  apiName?: string;
  group?: string;
  location?: Location;
  infects?: boolean;
  boxedStack?: Frame[];
  /** Where a step of the test was opened, for a box within it. */
  site?: Site;
  parent?: Step;
  steps: Step[] = [];
  error?: TestError;
  ended = false;
  info: StepInfo;
  constructor(test: TestInfo, id: string, data: StepData, parent: Step | undefined) {
    this.id = id;
    this.category = data.category;
    this.title = data.title;
    this.shortTitle = data.shortTitle;
    this.apiName = data.apiName;
    this.group = parent?.group ?? data.group;
    this.infects = data.infectParentStepsWithError;
    this.parent = parent;
    this.boxedStack = parent?.boxedStack;
    this.location = data.location;
    if (data.category === 'test.step') this.site = data.site;
    if (!this.boxedStack && data.box) {
      this.boxedStack = framesOf(data.site!).slice(1);
      // The step around it waits for it: with V8 it is the next frame.
      if (!this.boxedStack.length && parent?.site) this.boxedStack = framesOf(parent.site).slice(0, 1);
      const [first] = this.boxedStack; this.location ??= first && { file: first.file, line: first.line, column: first.column };
    }
    this.info = new StepInfo(test, this);
  }
  complete(result: { error?: any; suggestedRebaseline?: string }) {
    if (this.ended) return;
    this.ended = true;
    this.info._test._stepEnded(this, result);
  }
}
export class StepInfo {
  _test: TestInfo;
  _step: Step;
  annotations: any[] = [];
  skip = located((location, ...args) => {
    if (args.length && !args[0]) return;
    this.annotations.push({ type: 'skip', description: args[1], location });
    throw new StepSkipError(args[1]);
  });
  constructor(test: TestInfo, step: Step) { this._test = test; this._step = step; }
  async _runBody(skip: boolean, body: any, location?: Location) {
    if (skip) { this.annotations.push({ type: 'skip', location }); return; }
    try { return await body(this); } catch (error) { if (!(error instanceof StepSkipError)) throw error; }
  }
  _attachToStep(attachment: any) { this._test._attach(attachment, this._step); }
  async attach(name: string, options?: any) { this._attachToStep(saveAttachment(this._test.outputPath(), name, options)); }
  get titlePath(): string[] { return [...(this._step.parent?.info ?? this._test).titlePath, this._step.title]; }
}

function saveAttachment(folder: string, name: string, options: any = {}): any {
  const { path: from, body } = options;
  if (from === undefined && body === undefined) return { name, contentType: 'text/plain' };
  if (from !== undefined && body !== undefined) throw new Error('Exactly one of "path" and "body" must be specified');
  if (body !== undefined) return { name, contentType: options.contentType ?? (typeof body === 'string' ? 'text/plain' : 'application/octet-stream'), body: typeof body === 'string' ? Buffer.from(body) : body };
  if (typeof name !== 'string') throw new Error('"name" should be string.');
  const to = path.join(folder, 'attachments', `${sanitize(name)}-${sha1(from)}${path.extname(from)}`);
  makeFolder(path.dirname(to));
  try { N.fs.copyFile(path.resolve(from), to); } catch (failure: any) { throw Object.assign(new Error(`${failure.code}: no such file or directory, copyfile '${from}' -> '${to}'`), { code: failure.code, syscall: 'copyfile', path: from, dest: to }); }
  return { name, contentType: options.contentType ?? (mimeOf(from) || 'application/octet-stream'), path: to };
}

/** What the worker is told while a test runs. */
export interface Reports { step?(begin: boolean, payload: any): void; attach(payload: any): void }

export class TestInfo {
  testId: string;
  title: string;
  titlePath: string[];
  file: string;
  line: number;
  column: number;
  tags: string[];
  fn: any;
  expectedStatus: string;
  status = 'passed';
  duration = 0;
  retry: number;
  repeatEachIndex: number;
  workerIndex: number;
  parallelIndex: number;
  annotations: any[] = [];
  attachments: any[] = [];
  errors: TestError[] = [];
  snapshotSuffix = '';
  outputDir: string;
  snapshotDir: string;
  project: any;
  config: any;
  _config: any;
  _projectInternal: any;
  _reports: Reports;
  _requireFile: string;
  _timeouts: Timeouts;
  _startTime = Date.now();
  _steps: Step[] = [];
  /** Hooks and fixtures that began and have not ended: calls without a step of their own belong to the last. */
  _open: Step[] = [];
  _lastStep = 0;
  _interrupted = false;
  _allowSkips = false;
  _hasNonRetriableError = false;
  _hasUnhandledError = false;
  _snapshots = { last: 0, named: {} as Record<string, number> };
  _ariaSnapshots = { last: 0, named: {} as Record<string, number> };
  _onTestFunctionEnd?: () => Promise<void>;
  /** While `use.trace` records. */
  _trace?: import('../trace/test.ts').TestTrace;
  skip = located((location, ...args) => this._modifier('skip', location, args));
  fixme = located((location, ...args) => this._modifier('fixme', location, args));
  fail = located((location, ...args) => this._modifier('fail', location, args));
  slow = located((location, ...args) => this._modifier('slow', location, args));

  constructor(config: any, project: any, worker: any, test: TestCase | undefined, retry: number, reports: Reports) {
    this._config = config;
    this.config = config.config;
    this._projectInternal = project;
    this.project = project.project;
    this._reports = reports;
    this._requireFile = test?._requireFile ?? '';
    this.testId = test?.id ?? '';
    this.title = test?.title ?? '';
    this.titlePath = test?.titlePath() ?? [];
    this.file = test?.location.file ?? '';
    this.line = test?.location.line ?? 0;
    this.column = test?.location.column ?? 0;
    this.tags = test?.tags ?? [];
    this.fn = test?.fn ?? (() => {});
    this.expectedStatus = test?.expectedStatus ?? 'skipped';
    this.retry = retry;
    this.repeatEachIndex = worker.repeatEachIndex;
    this.workerIndex = worker.workerIndex;
    this.parallelIndex = worker.parallelIndex;
    this._timeouts = new Timeouts(this.project.timeout);
    const file = path.relative(this.project.testDir, this._requireFile), spec = file.replace(/\.((spec|test)\.(js|ts|jsx|tsx|mjs|mts|cjs|cts)|kova)$/, '').replaceAll('/', '-');
    this.outputDir = path.join(this.project.outputDir, trimLong(`${spec}-${sanitize(this.titlePath.slice(1).join(' '))}`, shortName) + (project.id ? '-' + sanitize(project.id) : '') + (retry ? '-retry' + retry : '') + (this.repeatEachIndex ? '-repeat' + this.repeatEachIndex : ''));
    this.snapshotDir = path.join(this.project.snapshotDir, file + '-snapshots');
    Object.defineProperty(this.attachments, 'push', { configurable: true, writable: true, enumerable: false, value: (...list: any[]) => { for (const each of list) this._attach(each, this._parentStep()); return this.attachments.length; } });
  }
  get error() { return this.errors[0]; }
  set error(error) { if (error === undefined) throw new Error('Cannot assign testInfo.error undefined value!'); this.errors[0] = error; }
  get timeout() { return this._timeouts.test.timeout; }
  /** Read only, as Playwright's: `setTimeout` changes it. */
  set timeout(_timeout) {}
  setTimeout(timeout: number) { this._timeouts.setTimeout(timeout); }

  _deadlineForMatcher(timeout: number) {
    const own = timeout ? N.now() + timeout : never, test = this._timeouts.deadline() - 250;
    return { deadline: Math.min(own, test), timeoutMessage: test < own ? `Test timeout of ${this.timeout}ms exceeded` : `Timeout ${timeout}ms exceeded while waiting on the predicate` };
  }
  _modifier(type: string, location: Location, args: any[]) {
    if (typeof args[1] === 'function') throw new Error(['It looks like you are calling test.skip() inside the test and pass a callback.', 'Pass a condition instead and optional description instead:', "test('my test', async ({ page, isMobile }) => {", "  test.skip(isMobile, 'This test is not applicable on mobile');", '});'].join('\n'));
    if (args.length && !args[0]) return;
    this.annotations.push({ type, description: args[1], location });
    if (type === 'slow') this._timeouts.slow();
    else if (type === 'fail') { if (this.expectedStatus !== 'skipped') this.expectedStatus = 'failed'; } else {
      this.expectedStatus = 'skipped';
      throw new TestSkipError('Test is skipped: ' + (args[1] || ''));
    }
  }

  // ---- steps
  _parentStep(): Step | undefined { return stepZone.getStore() ?? this._open.at(-1); }
  _addStep(data: StepData): Step {
    const structural = data.category === 'hook' || data.category === 'fixture', parent = data.parent ?? (structural ? this._open.at(-1) : this._parentStep());
    const step = new Step(this, `${data.category}@${++this._lastStep}`, data, parent);
    (parent?.steps ?? this._steps).push(step);
    if (structural) this._open.push(step);
    if (data.category === 'test.step') step.location ??= firstPlace(data.site!);
    this._trace?.begin(step, data);
    if (!step.group && this._reports.step) {
      if (data.site) step.location ??= firstPlace(data.site);
      this._reports.step(true, { testId: this.testId, stepId: step.id, parentStepId: parent?.id, title: step.title, category: step.category, wallTime: Date.now(), location: step.location });
    }
    return step;
  }
  _stepEnded(step: Step, { error, suggestedRebaseline }: any) {
    if (step.category === 'hook' || step.category === 'fixture') { const at = this._open.lastIndexOf(step); if (at >= 0) this._open.splice(at, 1); }
    if (error) {
      if (typeof error === 'object' && !error[failedStep]) try { Object.defineProperty(error, failedStep, { value: step, configurable: true }); } catch {}
      if (!step.group || step.boxedStack || this._trace) step.error = serializeError(error);
      if (step.boxedStack) step.error!.stack = `${step.error!.message}\n${stackLines(step.boxedStack).join('\n')}`;
    } else for (const child of step.steps) if (child.error && child.infects) { step.error = child.error; step.infects = true; break; }
    this._trace?.end(step);
    if (!step.group) this._reports.step?.(false, { testId: this.testId, stepId: step.id, wallTime: Date.now(), error: step.error, suggestedRebaseline, annotations: step.info.annotations });
  }
  async _runAsStep(data: StepData, run: () => Promise<void>) {
    const step = this._addStep(data);
    try { await run(); step.complete({}); } catch (error) { step.complete({ error }); throw error; }
  }

  // ---- running
  _interrupt() {
    this._interrupted = true;
    this._timeouts.interrupt();
    if (this.status === 'passed') this.status = 'interrupted';
  }
  _failWithError(error: any) {
    if (this.status === 'passed' || this.status === 'skipped') this.status = error instanceof TestTimeoutError ? 'timedOut' : 'failed';
    const serialized = serializeError(error), step: Step | undefined = typeof error === 'object' ? error?.[failedStep] : undefined;
    if (step?.boxedStack) serialized.stack = `${error.name}: ${error.message}\n${stackLines(step.boxedStack).join('\n')}`;
    this.errors.push(serialized);
    this._trace?.failed(serialized);
  }
  async _runWithTimeout(runnable: Runnable, run: () => Promise<void>) {
    let known = false;
    try {
      await this._timeouts.run(runnable, async () => {
        try { await run(); } catch (error) {
          known = true;
          if (!(this._allowSkips && error instanceof TestSkipError)) this._failWithError(error);
          else if (this.status === 'passed') this.status = 'skipped';
          throw error;
        }
      });
    } catch (error) {
      // What is neither late nor of the test is a mistake of ours, and no test passes with one.
      if (error instanceof TestTimeoutError ? !this._interrupted : !known) this._failWithError(error);
      throw error;
    }
  }
  _isFailure() { return this.status !== 'skipped' && this.status !== this.expectedStatus; }
  _currentHook(): string | undefined { const type = this._timeouts.type(); return /^(before|after)/.test(type) ? type : undefined; }

  // ---- files
  async attach(name: string, options: any = {}) {
    const step = this._addStep({ title: `Attach ${withQuotes(name, '"')}`, category: 'test.attach', site: callSite(this.attach) });
    this._attach(saveAttachment(this.outputPath(), name, options), step);
    step.complete({});
  }
  _attach(attachment: any, step: Step | undefined) {
    Array.prototype.push.call(this.attachments, attachment);
    this._trace?.attached(attachment, step?.group ? undefined : step);
    this._reports.attach({ testId: this.testId, name: attachment.name, contentType: attachment.contentType, path: attachment.path, body: attachment.body, stepId: step?.group ? undefined : step?.id });
  }
  outputPath(...segments: string[]): string { const file = this._getOutputPath(...segments); makeFolder(this.outputDir); return file; }
  _getOutputPath(...segments: string[]): string {
    const joined = path.join(...segments), file = path.resolve(this.outputDir, joined);
    if (file === this.outputDir || file.startsWith(this.outputDir + '/')) return file;
    throw new Error(`The outputPath is not allowed outside of the parent directory. Please fix the defined path.\n\n\toutputPath: ${joined}`);
  }
  _resolveSnapshotPaths(kind: 'snapshot' | 'screenshot' | 'aria', name: string | string[] | undefined, update: 'updateSnapshotIndex' | 'dontUpdateSnapshotIndex', anonymousExtension?: string) {
    const names = kind === 'aria' ? this._ariaSnapshots : this._snapshots, count = update === 'updateSnapshotIndex';
    const extension = (file: string) => (kind === 'aria' && file.endsWith('.aria.yml') ? '.aria.yml' : path.extname(file));
    const clean = (text: string, ext: string) => sanitize(text.slice(0, text.length - ext.length)) + ext;
    let given: string, output: string, ext: string;
    if (!name) {
      const index = names.last + 1;
      if (count) names.last = index;
      const title = [...this.titlePath.slice(1), index].join(' ');
      ext = anonymousExtension ?? { aria: '.aria.yml', screenshot: '.png', snapshot: '.txt' }[kind];
      given = clean(trimLong(title) + ext, ext);
      output = clean(trimLong(title, shortName) + ext, ext);
    } else {
      if (Array.isArray(name)) { given = output = path.join(...name); ext = extension(given); } else { ext = extension(name); given = clean(name, ext); output = clean(trimLong(name, shortName), ext); }
      const index = (names.named[output] || 0) + 1;
      if (count) names.named[output] = index;
      if (index > 1) { const last = path.extname(output); output = `${output.slice(0, output.length - last.length)}-${index - 1}${last}`; }
    }
    const { expect, snapshotPathTemplate } = this._projectInternal, plain = `{snapshotDir}/{testFileDir}/{testFileName}-snapshots/{arg}${kind === 'aria' ? '' : '{-projectName}{-snapshotSuffix}'}{ext}`;
    const template = (kind === 'screenshot' ? expect?.toHaveScreenshot?.pathTemplate : kind === 'aria' ? expect?.toMatchAriaSnapshot?.pathTemplate : '') || snapshotPathTemplate || plain;
    return { absoluteSnapshotPath: this._applyTemplate(template, path.join(path.dirname(given), path.basename(given, ext)), ext), relativeOutputPath: output };
  }
  _applyTemplate(template: string, arg: string, ext: string): string {
    const file = path.relative(this.project.testDir, this._requireFile), parts = path.parse(file);
    const always: Record<string, string> = { testDir: this.project.testDir, snapshotDir: this.project.snapshotDir, testFileDir: parts.dir, platform: N.process.platform, testName: sanitize(trimLong(this.titlePath.slice(1).join(' '))), testFileName: parts.base, testFilePath: file, arg };
    // These go away together with the character before them.
    const maybe: Record<string, string> = { snapshotSuffix: this.snapshotSuffix, projectName: sanitize(this.project.name), ext };
    const text = template.replace(/\{(.)?(testDir|snapshotDir|snapshotSuffix|testFileDir|platform|projectName|testName|testFileName|testFilePath|arg|ext)\}/g, (_, before = '', key) => (key in always ? before + always[key] : maybe[key] ? before + maybe[key] : ''));
    return path.normalize(path.resolve(this._config.configDir, text));
  }
  snapshotPath(...args: any[]): string {
    const options = args.at(-1) && typeof args.at(-1) === 'object' ? args.pop() : {}, kind = options.kind ?? 'snapshot';
    if (!['snapshot', 'screenshot', 'aria'].includes(kind)) throw new Error(`testInfo.snapshotPath: unknown kind "${kind}", must be one of "snapshot", "screenshot" or "aria"`);
    return this._resolveSnapshotPaths(kind, args.length <= 1 ? args[0] : args, 'dontUpdateSnapshotIndex').absoluteSnapshotPath;
  }
}
