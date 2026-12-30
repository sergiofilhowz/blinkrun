/** Every reporter of the run behind one, as Playwright's internalReporter, multiplexer and wrapper do: one that throws doesn't stop the others,
 *  errors come with a piece of their source, and what happens before `onBegin` waits for it. (See NOTICE.) */
import { codeFrame } from '../../client/codeframe.ts';
import * as path from '../../node/path.ts';
import { pathToFileURL } from '../../node/url.ts';
import type { Config } from '../../test/config.ts';
import { Suite } from '../../test/suite.ts';
import type { TestCase } from '../../test/suite.ts';
import type { TestError } from '../../test/util.ts';
import { Html } from './html.ts';
import { Json, JUnit } from './files.ts';
import { splitStack } from './base.ts';
import { Dot, GitHub, Line, List, Listing } from './terminal.ts';

const N = globalThis.__blinkrun;
const sources = new Map<string, string>();

export function addSnippet(config: any, error: TestError, file?: string) {
  if (error.stack && !error.location) error.location = splitStack(error.stack).location;
  const { location } = error;
  if (!location || error.snippet) return;
  try {
    let source = sources.get(location.file);
    if (source === undefined) sources.set(location.file, (source = N.text.decode(N.fs.readFile(location.file), 'utf8')));
    const frame = codeFrame(source, location.line, location.column);
    error.snippet = file && N.fs.realpath(file) === location.file ? frame : `\x1b[90m   at \x1b[39m${path.relative(config.rootDir, location.file)}:${location.line}\n\n${frame}`;
  } catch {}
}

/** A reporter with Playwright's public interface: `onBegin(config, suite)`. */
class Custom {
  _reporter: any;
  _config: any;
  _before: (() => void)[] | null = [];
  constructor(reporter: any) { this._reporter = reporter; }
  onConfigure(config: any) { this._config = config; }
  onBegin(suite: Suite) { this._reporter.onBegin?.(this._config, suite); const before = this._before ?? []; this._before = null; for (const run of before) run(); }
  onTestBegin(test: any, result: any) { this._reporter.onTestBegin?.(test, result); }
  onTestEnd(test: any, result: any) { this._reporter.onTestEnd?.(test, result); }
  onStepBegin(test: any, result: any, step: any) { this._reporter.onStepBegin?.(test, result, step); }
  onStepEnd(test: any, result: any, step: any) { this._reporter.onStepEnd?.(test, result, step); }
  onStdOut(...args: any[]) { this._later(() => this._reporter.onStdOut?.(...args)); }
  onStdErr(...args: any[]) { this._later(() => this._reporter.onStdErr?.(...args)); }
  onError(error: any) { this._later(() => this._reporter.onError?.(error)); }
  onEnd(result: any) { return this._reporter.onEnd?.(result); }
  onExit() { return this._reporter.onExit?.(); }
  printsToStdio() { return this._reporter.printsToStdio ? this._reporter.printsToStdio() : true; }
  _later(run: () => void) { if (this._before) this._before.push(run); else run(); }
}

export class Reporters {
  all: any[];
  /** Someone looks at steps while they run: they must come at once. */
  live: boolean;
  rebaselines: { location: any; text: string }[] = [];
  _config: any;
  _begun = false;
  _startTime = new Date();
  _start = N.now();
  constructor(all: any[], live: boolean) { this.all = all; this.live = live; }
  _each(name: string, ...args: any[]) { for (const reporter of this.all) try { reporter[name]?.(...args); } catch (error) { console.error('Error in reporter', error); } }
  /** Someone reads a summary in the terminal. */
  get summed() { return this.all.some(each => each instanceof List || each instanceof Line || each instanceof Dot); }
  onConfigure(config: any) { this._config = config; this._each('onConfigure', config); }
  onBegin(suite: Suite) { this._begun = true; this._each('onBegin', suite); }
  onTestBegin(test: TestCase, result: any) { this._each('onTestBegin', test, result); }
  onTestEnd(test: TestCase, result: any) { for (const error of result.errors) addSnippet(this._config, error, test.location.file); this._each('onTestEnd', test, result); }
  onStepBegin(test: TestCase, result: any, step: any) { this._each('onStepBegin', test, result, step); }
  onStepEnd(test: TestCase, result: any, step: any) { if (step.error) addSnippet(this._config, step.error, test.location.file); this._each('onStepEnd', test, result, step); }
  onStdOut(chunk: any, test?: TestCase, result?: any) { this._each('onStdOut', chunk, test, result); }
  onStdErr(chunk: any, test?: TestCase, result?: any) { this._each('onStdErr', chunk, test, result); }
  onError(error: TestError) { addSnippet(this._config, error); this._each('onError', error); }
  /** A reporter may change the status. */
  async onEnd(status: string): Promise<string> {
    if (!this._begun) this.onBegin(new Suite('', 'root'));
    const result = { status, startTime: this._startTime, duration: N.now() - this._start };
    for (const reporter of this.all) try { const said = await reporter.onEnd?.(result); if (said?.status) result.status = said.status; } catch (error) { console.error('Error in reporter', error); }
    return result.status;
  }
  async onExit() { for (const reporter of this.all) try { await reporter.onExit?.(); } catch (error) { console.error('Error in reporter', error); } }
}

export async function createReporters(config: Config, mode: 'test' | 'list'): Promise<Reporters> {
  const list = mode === 'list', { env } = globalThis.process, general = { configDir: config.configDir, _mode: mode, _commandHash: '' }, all: any[] = [];
  const given: [string, any?][] = [...config.config.reporter];
  if (env.PW_TEST_REPORTER) given.push([env.PW_TEST_REPORTER]);
  let live = false;
  for (const [name, own] of given) {
    const options = { ...general, ...own };
    if (name === 'list') { all.push(list ? new Listing(options) : new List(options)); live ||= !list; } else if (name === 'line') { all.push(list ? new Listing(options) : new Line(options)); live ||= !list; } else if (name === 'dot') all.push(list ? new Listing(options) : new Dot(options));
    else if (name === 'json') all.push(new Json(options));
    else if (name === 'junit') all.push(new JUnit(options));
    else if (name === 'html') { if (!list) all.push(new Html(options)); } else if (name === 'github') all.push(new GitHub(options));
    else if (name === 'null') all.push({ printsToStdio: () => false });
    else if (name === 'blob') throw new Error('Blinkrun has no blob reporter: use "json", "junit" or "html"');
    else {
      let Class = await N.importModule(pathToFileURL(name).href);
      for (let i = 0; i < 2; i++) if (Class && typeof Class === 'object' && 'default' in Class) Class = Class.default;
      if (typeof Class !== 'function') throw new Error(`${path.relative(N.process.cwd(), name)}: reporter must export a single class`);
      const reporter = new Class(options);
      let ours = false;
      try { ours = reporter.version?.() === 'v2'; } catch {}
      all.push(ours ? reporter : new Custom(reporter));
      live ||= !!(reporter.onStepBegin || reporter.onStepEnd);
    }
  }
  if (all.length && !all.some(reporter => (reporter.printsToStdio ? reporter.printsToStdio() : true))) all.unshift(list ? new Listing(general) : env.CI ? new Dot(general) : new Line(general));
  return new Reporters(all, live);
}
