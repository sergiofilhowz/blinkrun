/** `blinkrun test`: from the command line to the exit code. Tasks and their order are those of Playwright's runner/tasks.js. (See NOTICE.) */
import { red } from '../client/colors.ts';
import * as path from '../node/path.ts';
import { pathToFileURL } from '../node/url.ts';
import type { Config, ConfigLocation, Project } from '../test/config.ts';
import { defaultWorkers, loadConfig } from '../test/config.ts';
import type { Suite } from '../test/suite.ts';
import { errorWithFile, exists, serializeError, writeFile } from '../test/util.ts';
import { help, parseArguments, UsageError } from './args.ts';
import type { Arguments } from './args.ts';
import { collect, createGroups, selectProjects } from './collect.ts';
import type { Group } from './collect.ts';
import { Dispatcher, Failures, killWorkers } from './dispatcher.ts';
import { createReporters } from './reporters/all.ts';
import type { Reporters } from './reporters/all.ts';
import { keepTimes, longestFirst, readTimes } from './order.ts';
import { err, line, readScreen } from './reporters/base.ts';
import { killServers, webServers } from './webserver.ts';

const N = globalThis.__blinkrun;

export async function main() {
  const [command, ...rest] = N.process.argv;
  let code = 0;
  try {
    if (command === 'test') { if (rest.some(arg => arg === '--help' || arg === '-h')) line(help()); else code = await test(rest); } else if (command === '--version' || command === '-V') line(`Blinkrun ${N.version} (Playwright 1.58.2)`);
    else if (command === 'kova-library' && rest.length < 2 && !rest[0]?.startsWith('-')) line(N.requireModule('blinkrun:test/kova_library.ts').writeLibrary(rest[0]));
    // Scripts that prepare a machine for Playwright run this before the tests.
    else if (command === 'install' || command === 'install-deps') line('Blinkrun is its own browser: there is nothing to install.');
    else { line(help()); code = command && command !== '--help' && command !== '-h' ? 1 : 0; }
  } catch (error: any) {
    err(error instanceof UsageError ? error.message + '\n' : failureText(error));
    code = 1;
  }
  killWorkers();
  killServers();
  globalThis.process.exit(code);
}

/** Of a wrong configuration the user's own lines matter; of a mistake of ours, all. */
function failureText(error: any): string {
  if (error instanceof SyntaxError && 'line' in error) return error.stack + '\n';
  const ours = error instanceof Error && error.constructor === Error && !globalThis.process.env.BLINKRUN_DEBUG ? serializeError(error) : undefined;
  return (ours?.stack ?? N.requireModule('blinkrun:node/inspect.ts').inspect(error)) + '\n';
}
/** From the command line, or the folder we are in. */
function findConfig(given?: string): ConfigLocation {
  const at = path.resolve(given ?? '.');
  if (!exists(at)) throw new Error(`${at} does not exist`);
  if ((N.fs.stat(at, true)!.mode & 0o170000) !== 0o040000) return { file: at, dir: path.dirname(at) };
  for (const ext of ['.ts', '.js', '.mts', '.mjs', '.cts', '.cjs']) { const file = path.join(at, 'playwright.config' + ext); if (exists(file)) return { file, dir: at }; }
  return { dir: at };
}
async function test(argv: string[]): Promise<number> {
  globalThis.process.env.PLAYWRIGHT_TEST = '1';
  readScreen();
  const given = parseArguments(argv), config = await loadConfig(findConfig(given.options.config), given.overrides);
  if (given.options.noDeps) for (const p of config.projects) { p.deps = []; p.teardown = undefined; }
  const status = await new Run(config, given).run();
  return status === 'interrupted' ? 130 : status === 'passed' ? 0 : 1;
}

interface Task { title: string; setup?(errors: any[]): unknown; teardown?(): unknown }
type Status = 'passed' | 'failed' | 'interrupted' | 'timedout';
interface Phase { dispatcher: Dispatcher; projects: { project: Project; suite: Suite; groups: Group[] }[] }

class Run {
  _config: Config;
  _given: Arguments;
  _reporters!: Reporters;
  _failures: Failures;
  _root?: Suite;
  _phases: Phase[] = [];
  _selected: Project[];
  /** When the tests began, and the CPU time until then. */
  _began?: { at: number; cpu: number };
  constructor(config: Config, given: Arguments) {
    this._config = config;
    this._given = given;
    this._failures = new Failures(config);
    this._selected = selectProjects(config.projects, given.options.project);
  }
  async run(): Promise<string> {
    const { _config: config, _given: { options } } = this, { globalTimeout } = config.config, list = !!options.list, servers = list ? [] : webServers(config, options.serve, options.proxy);
    const reporters = (this._reporters = await createReporters(config, list ? 'list' : 'test'));
    const last = path.join(this._selected[0].project.outputDir, '.last-run.json');
    let only: Set<string> | undefined;
    if (options.lastFailed) try { only = new Set(JSON.parse(N.text.decode(N.fs.readFile(last), 'utf8')).failedTests); } catch {}
    const load: Task = {
      title: 'load tests',
      setup: async errors => {
        this._failures.root = this._root = await collect(config, { args: this._given.files, grep: options.grep, grepInvert: options.grepInvert, projects: options.project, only, passWithNoTests: options.passWithNoTests }, list, errors);
      },
    };
    const begin: Task = { title: 'report begin', setup: () => reporters.onBegin(this._root!) };
    const tasks: Task[] = list ? [load, begin] : [
      { title: 'apply rebaselines', teardown: () => { if (reporters.rebaselines.length) N.requireModule('blinkrun:runner/rebase.ts').applyRebaselines(config, this._selected[0].project.outputDir, reporters); } },
      { title: 'clear output', setup: () => { for (const p of this._selected) N.fs.remove(p.project.outputDir); } },
      ...servers.map((server): Task => ({ title: 'plugin setup', setup: () => server.setup(config, reporters), teardown: () => server.teardown() })),
      ...config.globalTeardowns.map((file): Task => ({ title: `global teardown${config.globalTeardowns.length > 1 ? ` (${file})` : ''}`, teardown: async () => { await (await hook(file))(config.config); } })).reverse(),
      ...config.globalSetups.map((file): Task => {
        let after: any;
        return { title: `global setup${config.globalSetups.length > 1 ? ` (${file})` : ''}`, setup: async () => { after = await (await hook(file))(config.config); }, teardown: async () => { if (typeof after === 'function') await after(); } };
      }),
      load,
      { title: 'create phases', setup: () => this._createPhases() },
      begin,
      { title: 'test suite', setup: () => this._runPhases(), teardown: async () => { for (const { dispatcher } of this._phases.reverse()) await dispatcher.stop(); } },
    ];
    reporters.onConfigure(config.config);
    const deadline = globalTimeout ? N.now() + globalTimeout : 0, { status: ran, cleanup } = await this._tasks(tasks, deadline, globalTimeout, false), after = await cleanup();
    let status: string = ran === 'passed' ? after : ran;
    if (status === 'passed') status = this._failures.result();
    if (!list) {
      if (config.fileOrder === 'longest') keepTimes(config, this._root?.allTests() ?? []);
      reporters.all.push({ onEnd: (result: any) => writeFile(last, JSON.stringify({ status: result.status, failedTests: this._root?.allTests().filter(each => !each.ok()).map(each => each.id) ?? [] }, undefined, 2)) });
    }
    const hint = this._hint(status);
    status = await reporters.onEnd(status);
    if (hint && reporters.summed) line(hint);
    await reporters.onExit();
    return status;
  }
  /** One after another until one fails, Ctrl+C or the time is up; then their teardowns from the last to the first. */
  async _tasks(tasks: Task[], deadline: number, globalTimeout: number, isTeardown: boolean): Promise<{ status: Status; cleanup: () => Promise<Status> }> {
    const teardowns: Task[] = [];
    let title = '', over = false, failed = false, how: 'signal' | 'timeout' | 'end' = 'end';
    const loop = async (): Promise<'end'> => {
      for (const task of tasks) {
        title = task.title;
        if (over) break;
        const errors: any[] = [];
        try {
          teardowns.unshift({ title: `teardown for ${task.title}`, setup: task.teardown });
          await task.setup?.(errors);
        } catch (error) { errors.push(serializeError(error)); }
        for (const error of errors) this._reporters.onError(error);
        if (errors.length) { failed = true; if (!isTeardown) over = true; }
      }
      return 'end';
    };
    let timer = 0;
    const signal = interruption();
    how = await Promise.race([
      deadline && deadline <= N.now() ? Promise.resolve('timeout' as const) : new Promise<'timeout'>(resolve => { if (deadline) timer = N.setTimer(() => resolve('timeout'), deadline - N.now(), false); }),
      loop(), signal.promise,
    ]);
    if (timer) N.clearTimer(timer);
    signal.disarm();
    over = true;
    let status: Status = failed ? 'failed' : 'passed';
    if (signal.came()) status = 'interrupted';
    else if (how === 'timeout') { this._reporters.onError({ message: red(`Timed out waiting ${globalTimeout / 1000}s for the ${title} to run`) }); status = 'timedout'; }
    return { status, cleanup: async () => (await this._tasks(teardowns, deadline, globalTimeout, true)).status };
  }
  /** Projects that wait for others come in later phases; a teardown after all that depends on its setup. */
  _createPhases() {
    const { config } = this._config, suites = new Map<Project, Suite>(this._root!.suites.map(suite => [suite._fullProject, suite])), all = [...suites.keys()], done = new Set<Project>();
    const before = new Map<Project, Project[]>();
    for (const p of all) before.set(p, [...p.deps]);
    for (const p of all) {
      if (!p.teardown) continue;
      const users = new Set<Project>(), visit = (each: Project) => { if (users.has(each)) return; users.add(each); for (const user of all) if (user.deps.includes(each)) visit(user); };
      visit(p);
      users.delete(p.teardown);
      before.get(p.teardown)?.push(...users);
    }
    let most = 0;
    while (done.size < all.length) {
      const ready = all.filter(p => !done.has(p) && before.get(p)!.every(each => done.has(each) || !suites.has(each)));
      if (!ready.length) break;
      const phase: Phase = { dispatcher: new Dispatcher(this._config, this._reporters, this._failures), projects: [] };
      let count = 0;
      for (const project of ready) {
        done.add(project);
        const suite = suites.get(project)!, groups = createGroups(suite, config.workers);
        phase.projects.push({ project, suite, groups });
        count += Math.min(project.workers ?? Infinity, groups.length);
      }
      this._phases.push(phase);
      most = Math.max(most, count);
    }
    config.metadata.actualWorkers = Math.min(config.workers, most);
  }
  /** Workers have ended, so their CPU time is known. */
  _hint(status: string): string | undefined {
    const { _began: began, _config: config } = this;
    if (!began || !config.ownWorkers || status === 'interrupted' || N.now() - began.at < 20000) return;
    const run = { ms: N.now() - began.at, full: this._phases.reduce((sum, { dispatcher }) => sum + dispatcher.full, 0), cpu: cpuTime() - began.cpu };
    return N.requireModule('blinkrun:runner/advice.ts').advice(config.config.workers, defaultWorkers(), N.process.cpus.available, run);
  }
  async _runPhases() {
    this._began = { at: N.now(), cpu: cpuTime() };
    // With one worker a spec can see the order.
    const times = this._config.fileOrder === 'longest' && this._config.config.workers > 1 ? readTimes(this._config) : undefined;
    const good = new Set<Project>(), env = new Map<string, Record<string, string | null>>(), setups = this._phases.flatMap(phase => phase.projects.map(each => each.project)).filter(p => p.teardown);
    for (const { dispatcher, projects } of this._phases) {
      const groups: Group[] = [], ready = (p: Project) => p.deps.every(dep => good.has(dep));
      for (const { project, groups: own } of projects) {
        env.set(project.id, Object.assign({}, ...[...project.deps, ...setups.filter(p => p.teardown === project)].map(p => env.get(p.id))));
        if (ready(project)) groups.push(...own);
      }
      if (groups.length) {
        await dispatcher.run(groups, env, times && longestFirst(groups, this._config, times));
        await dispatcher.stop();
        for (const [id, produced] of dispatcher.produced) env.set(id, { ...env.get(id), ...produced });
      }
      if (!this._failures.workerErrors) for (const { project, suite } of projects) if (ready(project) && suite.allTests().every(each => each.ok())) good.add(project);
    }
  }
}

/** Of this process and those below it that have ended, in ms. */
const cpuTime = () => { const { userCpu, systemCpu, childrenCpu } = N.process.usage(); return (userCpu + systemCpu + childrenCpu) / 1000; };
async function hook(file: string): Promise<(config: any) => any> {
  let run = await N.importModule(pathToFileURL(file).href);
  for (let i = 0; i < 2; i++) if (run && typeof run === 'object' && 'default' in run) run = run.default;
  if (typeof run !== 'function') throw errorWithFile(file, 'file must export a single function.');
  return run;
}
/** Ctrl+C. The same press reaches us more than once through npm and shells: for a second, others are the same. */
let ignore = false;
function interruption() {
  let came = false, resolve!: (how: 'signal') => void;
  const { process } = globalThis, promise = new Promise<'signal'>(yes => { resolve = yes; });
  const handler = () => {
    if (ignore) return;
    ignore = true;
    const quiet = () => {};
    process.on('SIGINT', quiet);
    N.setTimer(() => { ignore = false; process.off('SIGINT', quiet); }, 1000, false);
    process.off('SIGINT', handler);
    came = true;
    resolve('signal');
  };
  process.on('SIGINT', handler);
  return { promise, came: () => came, disarm: () => process.off('SIGINT', handler) };
}
