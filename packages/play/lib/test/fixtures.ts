/** Fixtures: what `extend` and `use` registered, checked and put in order (pools), and their life in a worker (runner).
 *  Rules and messages are those of Playwright's common/fixtures.js and worker/fixtureRunner.js. (See NOTICE.) */
import type { Location } from '../client/stack.ts';
import { withQuotes } from '../client/strings.ts';
import type { Suite, TestCase } from './suite.ts';
import { deferred, formatLocation } from './util.ts';

export interface Registration {
  id: string; name: string; location?: Location; scope: 'test' | 'worker'; fn: any; auto: boolean | 'all-hooks-included'; option: boolean; timeout?: number; customTitle?: string; box?: boolean | 'self';
  deps: string[]; super?: Registration; optionOverride: boolean;
}
type OnError = (error: { message: string; location?: Location }) => void;

/** Ours: a fixture that is only a function of others. It has no `use`, no step and no time of its own. */
const derived = Symbol('derived'), signature = Symbol('signature');
export function derive(names: string[], compute: (values: any) => any): any { (compute as any)[derived] = true; (compute as any)[signature] = names; return compute; }

const isTuple = (value: any) => Array.isArray(value) && typeof value[1] === 'object';

// The same function (or value) over the same base has the same id, wherever it is registered.
const knownIds = new Map<string, Map<any, string>>();
let lastId = 0;
function idFor(name: string, over: Registration | undefined, fn: any): string {
  const key = `${name}@@@${over?.id ?? ''}`;
  let ids = knownIds.get(key);
  if (!ids) knownIds.set(key, (ids = new Map()));
  let id = ids.get(fn);
  if (!id) ids.set(fn, (id = String(lastId++)));
  return id;
}

export class FixturePool {
  registrations: Map<string, Registration>;
  /** The worker fixtures: two tests with the same can share a worker. */
  digest: string;
  _onError: OnError;
  _auto?: Registration[];
  constructor(lists: { fixtures: any; location?: Location }[], onError: OnError, parent?: FixturePool, inDescribe = false, overrides?: { values: any; location: Location }) {
    this.registrations = new Map(parent?.registrations);
    this._onError = onError;
    for (const list of lists) {
      this._append(list.fixtures, list.location, inDescribe, false);
      if (!overrides) continue;
      for (const name of Object.keys(list.fixtures)) {
        const value = list.fixtures[name];
        if (isTuple(value) && value[1].option && Object.hasOwn(overrides.values, name)) this._append({ [name]: [overrides.values[name], value[1]] }, overrides.location, inDescribe, true);
      }
    }
    this._validate();
    let digest = '';
    for (const name of [...this.registrations.keys()].sort()) { const r = this.registrations.get(name)!; if (r.scope === 'worker') digest += r.id + ';'; }
    this.digest = digest;
  }
  _append(fixtures: any, location: Location | undefined, inDescribe: boolean, optionOverride: boolean) {
    for (const name of Object.keys(fixtures)) {
      let fn = fixtures[name], options: any;
      const previous = this.registrations.get(name), wrong = (message: string) => this._onError({ message, location });
      if (isTuple(fn)) {
        const given = fn[1];
        options = { auto: given.auto ?? false, scope: given.scope || 'test', option: !!given.option, timeout: given.timeout, customTitle: given.title, box: given.box };
        fn = fn[0];
        if (previous && previous.scope !== options.scope) { wrong(`Fixture "${name}" has already been registered as a { scope: '${previous.scope}' } fixture defined in ${formatLocation(previous.location)}.`); continue; }
        if (previous && previous.auto !== options.auto) { wrong(`Fixture "${name}" has already been registered as a { auto: '${previous.scope}' } fixture defined in ${formatLocation(previous.location)}.`); continue; }
      } else options = previous ? { auto: previous.auto, scope: previous.scope, option: previous.option, timeout: previous.timeout, customTitle: previous.customTitle } : { auto: false, scope: 'test', option: false };
      if (options.scope !== 'test' && options.scope !== 'worker') { wrong(`Fixture "${name}" has unknown { scope: '${options.scope}' }.`); continue; }
      if (options.scope === 'worker' && inDescribe) { wrong(`Cannot use({ ${name} }) in a describe group, because it forces a new worker.\nMake it top-level in the test file or put in the configuration file.`); continue; }
      // `undefined` for an option: back to what it was before the config.
      if (fn === undefined && options.option && previous) { let original = previous; while (!original.optionOverride && original.super) original = original.super; fn = original.fn; }
      this.registrations.set(name, { id: idFor(name, previous, fn), name, location, ...options, fn, deps: parameterNames(fn, location, this._onError), super: previous, optionOverride });
    }
  }
  _validate() {
    const state = new Map<Registration, 'visiting' | 'visited'>(), stack: Registration[] = [];
    let failed = false;
    const wrong = (message: string, location?: Location) => { failed = true; this._onError({ message, location }); };
    const visit = (r: Registration, boxedOnly: boolean) => {
      state.set(r, 'visiting');
      stack.push(r);
      for (const name of r.deps) {
        const dep = this.resolve(name, r);
        if (!dep) wrong(name === r.name ? `Fixture "${name}" references itself, but does not have a base implementation.` : `Fixture "${r.name}" has unknown parameter "${name}".`, r.location);
        else if (r.scope === 'worker' && dep.scope === 'test') wrong(`${r.scope} fixture "${r.name}" cannot depend on a ${dep.scope} fixture "${name}" defined in ${formatLocation(dep.location)}.`, r.location);
        else if (!state.has(dep)) visit(dep, boxedOnly);
        else if (state.get(dep) === 'visiting') {
          const circle = stack.slice(stack.indexOf(dep)).filter(each => !boxedOnly || !each.box);
          wrong(`Fixtures ${circle.map(each => `"${each.name}"`).join(' -> ')} -> "${dep.name}" form a dependency cycle: ${circle.map(each => formatLocation(each.location)).join(' -> ')} -> ${formatLocation(dep.location)}`, dep.location);
        }
      }
      state.set(r, 'visited');
      stack.pop();
    };
    const all = [...this.registrations.keys()].sort().map(name => this.registrations.get(name)!);
    for (const r of all) if (!r.box) visit(r, true);
    if (!failed) for (const r of all) if (r.box) visit(r, false);
  }
  check(fn: any, what: string, location?: Location) {
    for (const name of parameterNames(fn, location, this._onError)) if (!this.registrations.has(name)) this._onError({ message: `${what} has unknown parameter "${name}".`, location });
  }
  resolve(name: string, from?: Registration): Registration | undefined { return name === from?.name ? from.super : this.registrations.get(name); }
  /** Those of the worker first. */
  auto(): Registration[] {
    return (this._auto ??= [...this.registrations.values()].filter(r => r.auto !== false).sort((a, b) => (a.scope === 'worker' ? 0 : 1) - (b.scope === 'worker' ? 0 : 1)));
  }
}

/** The names in `({ page, context: c }) => …`. */
export function parameterNames(fn: any, location: Location | undefined, onError: OnError): string[] {
  if (typeof fn !== 'function') return [];
  return (fn[signature] ??= readNames(fn, message => onError({ message, location })));
}
export function sameParameters(from: any, to: any) { to[signature] = from[signature]; }
function readNames(fn: any, wrong: (message: string) => void): string[] {
  const text: string = String(fn), parts: string[] = [], stack: string[] = [];
  // Only the parameters are read: test bodies can be long.
  let i = 0, part = '', opened = false, pattern: string | undefined;
  for (; i < text.length; i++) {
    const c = text[i];
    if (c === '/' && (text[i + 1] === '/' || text[i + 1] === '*')) { const end = text[i + 1] === '/' ? text.indexOf('\n', i) : text.indexOf('*/', i + 2) + 1; if (end <= 0) break; i = end; continue; }
    if (!opened) {
      if (c === '(') { opened = true; part = ''; } else if (c === '=' && text[i + 1] === '>') { parts.push(part.replace(/^\s*async\s/, '').trim()); break; } else part += c;
      continue;
    }
    if (c === '"' || c === "'" || c === '`') { for (i++; i < text.length && text[i] !== c; i++) if (text[i] === '\\') i++; part += c + c; continue; }
    if (!stack.length && (c === ',' || c === ')')) { if (part.trim()) parts.push(part.trim()); if (c === ')') break; part = ''; continue; }
    if (c === '{' || c === '[' || c === '(') stack.push(c); else if (c === '}' || c === ']' || c === ')') stack.pop();
    part += c;
    // The text is the one that was written: a type or a default value may follow the pattern.
    if (c === '}' && !stack.length && !parts.length && part.trimStart()[0] === '{') pattern ??= part.trim();
  }
  const first = pattern ?? parts[0];
  if (!first) return [];
  if (first[0] !== '{') { wrong('First argument must use the object destructuring pattern: ' + first.replace(/\s*\??\s*:[^]*$/, '')); return []; }
  const names: string[] = [];
  let depth = 0, start = 1;
  for (let k = 1; k < first.length; k++) {
    const c = first[k];
    if ((c === ',' && !depth) || k === first.length - 1) {
      const property = first.slice(start, k).trim();
      start = k + 1;
      if (!property) continue;
      if (property.startsWith('...')) { wrong(`Rest property "${property}" is not supported. List all used fixtures explicitly, separated by comma.`); return []; }
      names.push(/^[^\s:=]+/.exec(property)![0]);
    } else if (c === '{' || c === '[' || c === '(') depth++; else if (c === '}' || c === ']' || c === ')') depth--;
  }
  return names;
}

/** The pools of tests: one for each kind of test, and one more for each `test.use`. */
export class PoolBuilder {
  _pools = new Map<any, Map<any, FixturePool>>();
  _project: any;
  _errors?: any[];
  constructor(project?: any, errors?: any[]) { this._project = project; this._errors = errors; }
  _onError: OnError = error => {
    if (!this._errors) throw new Error(`${formatLocation(error.location)}: ${error.message}`);
    this._errors.push(error);
  };
  _of(testType: any, suite: Suite | undefined): FixturePool {
    let pools = this._pools.get(testType);
    if (!pools) this._pools.set(testType, (pools = new Map()));
    let pool = pools.get(suite);
    if (pool) return pool;
    if (!suite) pool = new FixturePool(testType.fixtures, this._onError, undefined, false, { values: this._project?.project?.use ?? {}, location: { file: `project#${this._project?.id}`, line: 1, column: 1 } });
    else {
      pool = this._of(testType, suite.parent);
      if (suite._use.length) pool = new FixturePool(suite._use, this._onError, pool, suite._type === 'describe');
      for (const hook of suite._hooks) pool.check(hook.fn, hook.type + ' hook', hook.location);
      for (const modifier of suite._modifiers) pool.check(modifier.fn, modifier.type + ' modifier', modifier.location);
    }
    pools.set(suite, pool);
    return pool;
  }
  build(test: TestCase): FixturePool {
    const pool = this._of(test._testType, test.parent);
    pool.check(test.fn, 'Test', test.location);
    return pool;
  }
}

// ------------------------------------------------------------------------------------------------------- in the worker

class Fixture {
  runner: FixtureRunner;
  registration: Registration;
  value: any = null;
  failed = false;
  _needs = new Set<Fixture>();
  _users = new Set<Fixture>();
  _step?: any;
  _setup: any;
  _teardown: any;
  _finish?: ReturnType<typeof deferred<void>>;
  _finished?: Promise<void>;
  constructor(runner: FixtureRunner, r: Registration) {
    this.runner = runner;
    this.registration = r;
    const title = r.customTitle || r.name;
    if (r.box !== 'self') this._step = { title: `Fixture ${withQuotes(title, '"')}`, category: 'fixture', location: r.location, group: r.box ? (r.location ? 'configuration' : 'internal') : undefined };
    this._setup = { title, phase: 'setup', location: r.location, slot: r.timeout !== undefined ? { timeout: r.timeout, elapsed: 0 } : r.scope === 'worker' ? { timeout: runner.workerFixtureTimeout, elapsed: 0 } : undefined };
    this._teardown = { ...this._setup, phase: 'teardown' };
  }
  async setUp(info: any, runnable: any) {
    const { registration: r } = this;
    this.runner.instances.set(r.id, this);
    if (typeof r.fn !== 'function') { this.value = r.fn; return; }
    if (r.fn[derived]) { const params = this._params(); if (params) this.value = r.fn(params); return; }
    const run = () => info._runWithTimeout({ ...runnable, fixture: this._setup }, () => this._start(info));
    await (this._step ? info._runAsStep(this._step, run) : run());
  }
  _params(): any {
    const params: any = {};
    for (const name of this.registration.deps) {
      const dep = this.runner.instances.get(this.runner.pool!.resolve(name, this.registration)!.id);
      if (!dep) { this.failed = true; return null; }
      dep._users.add(this);
      this._needs.add(dep);
      params[name] = dep.value;
      if (dep.failed) { this.failed = true; return null; }
    }
    return params;
  }
  async _start(info: any) {
    const params = this._params(), { registration: r } = this;
    if (!params) return;
    const started = deferred();
    const use = async (value: any) => {
      if (started.done) throw new Error('Cannot provide fixture value for the second time');
      started.done = true;
      this.value = value;
      this._finish = deferred();
      started.resolve();
      await this._finish.promise;
    };
    const given = r.scope === 'worker' ? { config: info.config, parallelIndex: info.parallelIndex, workerIndex: info.workerIndex, project: info.project } : info;
    this._finished = (async () => {
      try {
        await r.fn(params, use, given);
        if (!started.done) throw new Error(`use() was not called in fixture "${r.name}"`);
      } catch (error) {
        this.failed = true;
        if (started.done) throw error;
        started.reject(error);
      }
    })();
    await started.promise;
  }
  async tearDown(info: any, runnable: any) {
    try {
      // A step also for a plain value of the user's: Playwright shows it.
      if (!this._finish && !(this._step && this.registration.location)) return;
      const mine = { ...runnable, fixture: this._teardown };
      if (info._timeouts.isExhausted(mine)) return;
      const run = () => info._runWithTimeout(mine, async () => { const { _finish } = this; this._finish = undefined; if (_finish) { _finish.resolve(); await this._finished; } });
      await (this._step ? info._runAsStep(this._step, run) : run());
    } finally {
      for (const need of this._needs) need._users.delete(this);
      this.runner.instances.delete(this.registration.id);
    }
  }
  /** Who uses it goes first. */
  _order(scope: string, all: Set<Fixture>) {
    if (this.registration.scope !== scope) return;
    for (const user of this._users) user._order(scope, all);
    all.add(this);
  }
}

export class FixtureRunner {
  pool?: FixturePool;
  instances = new Map<string, Fixture>();
  workerFixtureTimeout = 0;
  _clean = true;
  setPool(pool: FixturePool) {
    if (!this._clean) throw new Error('Did not teardown test scope');
    if (this.pool && pool.digest !== this.pool.digest) throw new Error(['Playwright detected inconsistent test.use() options.', 'Most common mistakes that lead to this issue:', '  - Calling test.use() outside of the test file, for example in a common helper.', '  - One test file imports from another test file.'].join('\n'));
    this.pool = pool;
  }
  _collect(r: Registration, all: Set<Registration>) {
    if (all.has(r)) return;
    for (const name of r.deps) this._collect(this.pool!.resolve(name, r)!, all);
    all.add(r);
  }
  async tearDownScope(scope: 'test' | 'worker', info: any, runnable: any) {
    const all = new Set<Fixture>();
    for (const fixture of [...this.instances.values()].reverse()) fixture._order(scope, all);
    let failure: { error: any } | undefined;
    for (const fixture of all) try { await fixture.tearDown(info, runnable); } catch (error) { failure ??= { error }; }
    if (scope === 'test') this._clean = true;
    if (failure) throw failure.error;
  }
  /** null when one of them failed. */
  async params(fn: any, info: any, auto: 'test' | 'all-hooks-only', runnable: any): Promise<any> {
    const all = new Set<Registration>(), names = parameterNames(fn, undefined, fail);
    for (const r of this.pool!.auto()) if (auto === 'test' || r.scope === 'worker' || r.auto === 'all-hooks-included') this._collect(r, all);
    for (const name of names) this._collect(this.pool!.resolve(name)!, all);
    for (const r of all) {
      if (r.scope === 'test') this._clean = false;
      if (!this.instances.has(r.id)) await new Fixture(this, r).setUp(info, runnable);
    }
    const params: any = {};
    for (const name of names) {
      const fixture = this.instances.get(this.pool!.resolve(name)!.id);
      if (!fixture || fixture.failed) return null;
      params[name] = fixture.value;
    }
    return params;
  }
  async run(fn: any, info: any, auto: 'test' | 'all-hooks-only', runnable: any) {
    const params = await this.params(fn, info, auto, runnable);
    if (params) await info._runWithTimeout(runnable, () => fn(params, info));
  }
  needsOnlyWorkerFixtures(fn: any): boolean { return parameterNames(fn, undefined, fail).every(name => this.pool!.resolve(name)!.scope === 'worker'); }
}
const fail: OnError = error => { throw new Error(`${formatLocation(error.location)}: ${error.message}`); };
