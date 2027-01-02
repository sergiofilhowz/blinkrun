/** `test` and everything on it. A call belongs to the file that is being loaded, or to the test that runs. (See NOTICE.) */
import { TimeoutError } from '../client/errors.ts';
import { callSite, callerOf, firstPlace } from '../client/stack.ts';
import type { Location } from '../client/stack.ts';
import { expect } from '../expect/index.ts';
import { isModuleFile, readText } from '../node/loader.ts';
import { currentTestInfo, stepZone } from './globals.ts';
import { Suite, TestCase } from './suite.ts';
import type { Annotation, Hook, Modifier } from './suite.ts';
import { raceDeadline } from './util.ts';

const N = globalThis.__blinkrun;

let loading: Suite | undefined;
export function setLoadingSuite(suite: Suite | undefined) { loading = suite; }

/** The function gets the place it was called from before its arguments. */
export function located(run: (location: any, ...args: any[]) => any): any {
  return function called(...args: any[]) { return run(asPlaywright(callerOf(called)), ...args); };
}
/** Files that Playwright makes CommonJS of: their lines and the names they import. Null: an ES module. */
const commonjs = new Map<string, { lines: string[]; imported: Set<string> } | null>();
function readCommonjs(file: string) {
  if (isModuleFile(file)) return null;
  let source = '';
  try { source = readText(file); } catch {} // Code can say that it is of any file.
  return { lines: source.split('\n'), imported: new Set([...source.matchAll(/^\s*import\s([^'"`;()]*?)\sfrom\b/gm)].flatMap(each => each[1].split(/[\s,{}]+/))) };
}
/** CommonJS calls what is imported as `(0, _test.test)(...)`, and the place of that is the end of the name: `x.spec.ts:5:5`, not `5:1`.
 *  Reports show it, and `blinkrun test x.spec.ts:5:5` has to find it. */
function asPlaywright(at: Location | undefined): Location | undefined {
  if (!at) return at;
  let known = commonjs.get(at.file);
  if (known === undefined) commonjs.set(at.file, (known = readCommonjs(at.file)));
  const line = known?.lines[at.line - 1] ?? '', name = /^[\w$]+/.exec(line.slice(at.column - 1))?.[0];
  if (name && known!.imported.has(name) && line[at.column - 2] !== '.') at.column += name.length;
  return at;
}
export const typeOf = Symbol('testType');

function suiteFor(title: string): Suite {
  if (!loading) throw new Error([
    `Playwright Test did not expect ${title} to be called here.`,
    'Most common reasons include:',
    `- You are calling ${title} in a configuration file.`,
    `- You are calling ${title} in a file that is imported by the configuration file.`,
    '- You have two different versions of @playwright/test. This usually happens',
    '  when one of the dependencies in your package.json depends on @playwright/test.',
  ].join('\n'));
  return loading;
}

function detailsOf(details: any, location: Location): { annotations: Annotation[]; tags: string[] } {
  const list = (value: any) => (value === undefined ? [] : Array.isArray(value) ? value : [value]);
  if (typeof details !== 'object' || details === null) throw new Error(`Invalid input: expected object, received ${details === null ? 'null' : typeof details}`);
  const tags = list(details.tag), annotations = list(details.annotation);
  for (const tag of tags) if (typeof tag !== 'string') throw new Error('Invalid input');
  if (!tags.every(tag => tag.startsWith('@'))) throw new Error("Tag must start with '@'");
  for (const annotation of annotations) if (typeof annotation?.type !== 'string') throw new Error('Invalid input');
  return { tags, annotations: annotations.map(({ type, description }: Annotation) => ({ type, description, location })) };
}

/** Reports, filters and errors need a place: a stack without the caller's line gives the next of the user's, or the file. */
const placed = (location: Location | undefined, suite: Suite): Location => location ?? firstPlace(callSite()) ?? suite.location!;
function declareTest(on: TestType, kind: string, location: Location, title: string, fnOrDetails: any, fn?: any) {
  const suite = suiteFor('test()');
  location = placed(location, suite);
  const body = typeof fnOrDetails === 'function' ? fnOrDetails : fn, details = detailsOf(typeof fnOrDetails === 'function' ? {} : fnOrDetails, location);
  const test = new TestCase(title, body, on, location);
  test._requireFile = suite._requireFile;
  test.annotations.push(...details.annotations);
  test._tags = details.tags;
  suite._add(test);
  if (kind.endsWith('only')) test._only = true;
  if (kind !== 'default' && kind !== 'only') test.annotations.push({ type: kind === 'fail.only' ? 'fail' : kind, location });
}
function describe(kind: string, location: Location, titleOrFn: any, fnOrDetails: any, fn: any) {
  const suite = suiteFor('test.describe()');
  location = placed(location, suite);
  const [title, given, body] = typeof titleOrFn === 'function' ? ['', {}, titleOrFn] : typeof fnOrDetails === 'function' ? [titleOrFn, {}, fnOrDetails] : [titleOrFn, fnOrDetails, fn];
  const details = detailsOf(given, location), child = new Suite(title, 'describe');
  child._requireFile = suite._requireFile;
  child.location = location;
  child._staticAnnotations.push(...details.annotations);
  child._tags = details.tags;
  suite._add(child);
  if (kind.endsWith('only')) child._only = true;
  if (kind.startsWith('serial')) child._parallelMode = 'serial';
  if (kind.startsWith('parallel')) child._parallelMode = 'parallel';
  if (kind === 'skip' || kind === 'fixme') child._staticAnnotations.push({ type: kind, location });
  if (child._parallelMode === 'parallel') {
    for (let parent: Suite | undefined = suite; parent; parent = parent.parent) {
      if (parent._parallelMode === 'serial') throw new Error('describe.parallel cannot be nested inside describe.serial');
      if (parent._parallelMode === 'default') throw new Error('describe.parallel cannot be nested inside describe with default mode');
    }
  }
  loading = child;
  body();
  loading = suite;
}
function addHook(type: Hook['type'], location: Location, title: any, fn: any) {
  const suite = suiteFor(`test.${type}()`);
  if (typeof title === 'function') [title, fn] = [`${type} hook`, title];
  suite._hooks.push({ type, fn, title, location });
}
function configure(_location: Location, options: any) {
  const suite = suiteFor('test.describe.configure()');
  if (options.timeout !== undefined) suite._timeout = options.timeout;
  if (options.retries !== undefined) suite._retries = options.retries;
  if (options.mode === undefined) return;
  if (suite._parallelMode !== 'none') throw new Error(`"${suite._parallelMode}" mode is already assigned for the enclosing scope.`);
  suite._parallelMode = options.mode;
  if (options.mode !== 'parallel') return;
  for (let parent = suite.parent; parent; parent = parent.parent) {
    if (parent._parallelMode === 'serial' || parent._parallelMode === 'default') throw new Error(`describe with parallel mode cannot be nested inside describe with ${parent._parallelMode} mode`);
  }
}
function modifier(on: TestType, type: Modifier['type'], location: Location, args: any[]) {
  if (loading) {
    if (type !== 'slow' && typeof args[0] === 'string' && (typeof args[1] === 'function' || (typeof args[1] === 'object' && typeof args[2] === 'function'))) return declareTest(on, type, location, args[0], args[1], args[2]);
    if (typeof args[0] === 'function') loading._modifiers.push({ type, fn: args[0], location, description: args[1] });
    else if (!args.length || args[0]) loading._staticAnnotations.push({ type, description: args[1], location });
    return;
  }
  const info = currentTestInfo();
  if (!info) throw new Error(`test.${type}() can only be called inside test, describe block or fixture`);
  if (typeof args[0] === 'function') throw new Error(`test.${type}() with a function can only be called inside describe block`);
  info._modifier(type, location, args);
}
async function runStep(kind: 'pass' | 'skip', called: any, title: string, body: any, options: any = {}) {
  const info = currentTestInfo();
  if (!info) throw new Error('test.step() can only be called from a test');
  const step = info._addStep({ category: 'test.step', title, location: options.location, box: options.box, site: callSite(called) });
  return stepZone.run(step, async () => {
    try {
      let late = false;
      const outcome = await raceDeadline(async () => {
        try { return await step.info._runBody(kind === 'skip', body, step.location); } catch (error) { if (late) info._failWithError(error); throw error; }
      }, options.timeout ? N.now() + options.timeout : 0);
      if (outcome.timedOut) { late = true; throw new TimeoutError(`Step timeout of ${options.timeout}ms exceeded.`); }
      step.complete({});
      return outcome.result;
    } catch (error) {
      step.complete({ error });
      throw error;
    }
  });
}

export class TestType {
  fixtures: { fixtures: any; location?: Location }[];
  test: any;
  constructor(fixtures: TestType['fixtures']) {
    this.fixtures = fixtures;
    const on: TestType = this;
    const declare = (kind: string) => located((location, title, fnOrDetails, fn) => declareTest(on, kind, location, title, fnOrDetails, fn));
    const group = (kind: string) => located((location, title, fnOrDetails, fn) => describe(kind, location, title, fnOrDetails, fn));
    const hook = (type: Hook['type']) => located((location, title, fn) => addHook(type, location, title, fn));
    const change = (type: Modifier['type']) => located((location, ...args) => modifier(on, type, location, args));
    const step = (kind: 'pass' | 'skip') => function called(title: string, body: any, options?: any) { return runStep(kind, called, title, body, options); };
    const test = declare('default');
    test[typeOf] = this;
    test.expect = expect;
    test.only = declare('only');
    test.describe = group('default');
    for (const kind of ['only', 'fixme', 'skip', 'parallel', 'serial']) test.describe[kind] = group(kind);
    test.describe.parallel.only = group('parallel.only');
    test.describe.serial.only = group('serial.only');
    test.describe.configure = located(configure);
    for (const type of ['beforeEach', 'afterEach', 'beforeAll', 'afterAll'] as const) test[type] = hook(type);
    for (const type of ['skip', 'fixme', 'fail', 'slow'] as const) test[type] = change(type);
    test.fail.only = declare('fail.only');
    test.setTimeout = (timeout: number) => {
      if (loading) { loading._timeout = timeout; return; }
      const info = currentTestInfo();
      if (!info) throw new Error('test.setTimeout() can only be called from a test');
      info.setTimeout(timeout);
    };
    test.step = step('pass');
    test.step.skip = step('skip');
    test.use = located((location, given) => { suiteFor('test.use()')._use.push({ fixtures: given, location }); });
    test.extend = located((location, given) => {
      if (given[typeOf]) throw new Error('test.extend() accepts fixtures object, not a test object.\nDid you mean to call mergeTests()?');
      return new TestType([...on.fixtures, { fixtures: given, location }]).test;
    });
    test.info = () => {
      const info = currentTestInfo();
      if (!info) throw new Error('test.info() can only be called while test is running');
      return info;
    };
    this.test = test;
  }
}
export const rootTestType = new TestType([]);
export function mergeTests(...tests: any[]): any {
  let merged = rootTestType;
  for (const test of tests) {
    const type: TestType = test[typeOf];
    if (!type) throw new Error('mergeTests() accepts "test" functions as parameters.\nDid you mean to call test.extend() with fixtures instead?');
    merged = new TestType([...merged.fixtures, ...type.fixtures.filter(theirs => !merged.fixtures.some(ours => ours.fixtures === theirs.fixtures))]);
  }
  return merged.test;
}
