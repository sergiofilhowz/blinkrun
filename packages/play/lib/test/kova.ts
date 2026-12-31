/** Specs in Kova, in a worker: a test runs in a program beside it, and its calls are made here, on the same pages, locators and `expect` that a
 *  TypeScript spec has. So both kinds wait, fail and report alike. docs/KOVA_TESTS.md has the whole of it. */
import { buffers } from '../client/api.ts';
import { calledFrom, stackLines } from '../client/stack.ts';
import type { Frame, Location, Site } from '../client/stack.ts';
import { urlMatches } from '../client/strings.ts';
import { expect } from '../expect/index.ts';
import { AsyncResource, bindContext } from '../node/async_hooks.ts';
import { spawn } from '../node/child_process.ts';
import * as path from '../node/path.ts';
import { StringDecoder } from '../node/string_decoder.ts';
import { test as given } from './builtin.ts';
import { derive } from './fixtures.ts';
import type { TestInfo } from './info.ts';
import type { KovaSpec } from './kova_build.ts';
import { Suite, TestCase } from './suite.ts';
import { typeOf } from './type.ts';
import { deferred, serializeError } from './util.ts';

const N = globalThis.__blinkrun;
/** What a test may still take for itself when its time is over, in ms, before its program is ended. */
const GRACE = 3000;
const testType = given[typeOf];
const plain = (text: string) => text.replace(/\x1b\[[0-9;]*m/g, '');

// ---- the suite of a file ------------------------------------------------------------------------------------------------------

/** Where a block or a step stands: the program can't say it, but its text has the words. */
interface Place extends Location { words: RegExp }
class Source {
  file: string;
  tests: Place[];
  steps: Place[];
  /** Before the first test. */
  _head: string;
  /** A function for `before_each` gets all of `t`. */
  _before: boolean;
  _lines: string[];
  _name: string;
  constructor(file: string) {
    const text = N.text.decode(N.fs.readFile(file), 'utf8');
    this.file = file;
    this._lines = text.split('\n');
    // Not that of a `begin` in the same file.
    this._name = new RegExp(`^pub fn ${path.basename(file, '_spec.kova')}\\(\\s*(\\w+): blinkrun::Test\\b`, 'm').exec(text)?.[1] ?? 't';
    this.tests = this._find('it');
    this.steps = this._find('step');
    this._head = this._text(1, this.tests[0]?.line ?? Infinity);
    this._before = new RegExp(`\\b${this._name}\\.before_each\\(`).test(text);
  }
  _text(from: number, to: number) { return this._lines.slice(from - 1, to - 1).join('\n'); }
  _find(call: string): Place[] {
    const found: Place[] = [], text = this._lines.join('\n');
    for (const at of text.matchAll(new RegExp(`\\b${this._name}\\.${call}\\(\\s*"((?:[^"\\\\]|\\\\.)*)"`, 'g'))) {
      const before = text.slice(0, at.index), line = before.split('\n').length;
      const words = at[1].split(/\$\{[^}]*\}/).map(part => { try { part = JSON.parse(`"${part}"`); } catch {} return part.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); }).join('.*');
      found.push({ file: this.file, line, column: before.length - before.lastIndexOf('\n'), words: new RegExp(`^${words}$`, 's') });
    }
    return found;
  }
  /** Names in the text come before names that are computed. */
  place(title: string, taken: Set<Place>): Location {
    const fit = this.tests.filter(place => place.words.test(title)), found = fit.find(place => !place.words.source.includes('.*') && !taken.has(place)) ?? fit[0];
    if (found) taken.add(found);
    return found ? { file: found.file, line: found.line, column: found.column } : { file: this.file, line: 1, column: 1 };
  }
  _end(line: number) { return this.tests.find(place => place.line > line)?.line ?? Infinity; }
  step(test: number, title: string): Location | undefined { const end = this._end(test), found = this.steps.find(place => place.line >= test && place.line < end && place.words.test(title)); return found && { file: found.file, line: found.line, column: found.column }; }
  /** Fixtures are made before the test begins. Only a block that uses nothing of `t` but what needs no page of its own goes without one. */
  fixtures(line: number): string[] {
    if (this._before) return ['browser', 'context', 'page', 'request'];
    const text = `${this._head}\n${this._text(line, this._end(line))}`.replace(new RegExp(`\\b${this._name}: blinkrun::Test\\b`), '');
    const page = new RegExp(`(?<!')\\b${this._name}\\b(?!\\.(it|describe|browser|request|expect|poll|tries|step|skip|save|with_options|serial|parallel|retries|tag|set_timeout)\\b)`).test(text);
    // A function that gets `t` may ask for anything.
    const request = new RegExp(`(?<!')\\b${this._name}(\\.request\\b|\\b(?!\\.))`).test(text);
    return ['browser', ...(page ? ['context', 'page'] : []), ...(request ? ['request'] : [])];
  }
}

export function kovaSuite(suite: Suite, spec: KovaSpec) {
  const { broken, file } = spec;
  if (broken) {
    const test = new TestCase(broken.title, derive([], () => { const error = new Error(broken.message); error.stack = `${error.message}${broken.line ? `\n    at ${file}:${broken.line}:${broken.column}` : ''}`; throw error; }), testType, { file, line: broken.line ?? 1, column: broken.column ?? 1 });
    test._requireFile = file;
    test._always = true;
    suite._retries = 0;
    suite._add(test);
    return;
  }
  const source = new Source(file), taken = new Set<Place>(), runs = new Runs(spec, source);
  let group = suite, title = '';
  for (const told of spec.told) {
    if (told.describe !== undefined) {
      title = told.describe;
      group = new Suite(title, 'describe');
      group._requireFile = file;
      group.location = { file, line: 1, column: 1 };
      suite._add(group);
    }
    if (told.use) group._use.push({ fixtures: told.use, location: { file, line: 1, column: 1 } });
    if (told.mode) group._parallelMode = told.mode;
    if (told.retries !== undefined) group._retries = told.retries;
    if (told.timeout !== undefined) group._timeout = told.timeout;
    if (told.tag) group._tags.push(told.tag);
    if (told.test === undefined) continue;
    const location = source.place(told.test, taken), at = title, name = told.test;
    const run = derive(source.fixtures(location.line), (fixtures: any, info: TestInfo) => runs.play(at, name, location, fixtures, info) as any);
    const test = new TestCase(name, run, testType, location);
    test._requireFile = file;
    test._after = info => runs.explain(info);
    if (group._type === 'describe' && group.location!.line === 1) group.location = location;
    group._add(test);
  }
  if (!spec.given) return;
  const at = { file, line: 1, column: 1 }, uses = spec.asks ? ['browser', 'request'] : ['browser'];
  suite._hooks.push({ type: 'beforeAll', title: 'begin', location: at, fn: derive(uses, (fixtures: any, info: TestInfo) => runs.begin(fixtures, info) as any) });
  suite._hooks.push({ type: 'afterAll', title: 'end', location: at, fn: derive(uses, (fixtures: any, info: TestInfo) => runs.end(fixtures, info) as any) });
}

// ---- its tests ----------------------------------------------------------------------------------------------------------------

/** The programs that run in this worker. One plays all the files of its package. */
const programs = new Map<string, Program>();

class Runs {
  spec: KovaSpec;
  source: Source;
  /** What the tests share, as the program said it last. */
  saved?: string;
  /** The failure whose places the program tells when it ends. */
  _failed?: { error: any; site?: Site };
  constructor(spec: KovaSpec, source: Source) { this.spec = spec; this.source = source; }

  _program(): Program {
    let program = programs.get(this.spec.program);
    if (!program || program.gone) programs.set(this.spec.program, (program = new Program(this.spec)));
    return program;
  }
  async _obey(order: any, at: Location, fixtures: any, info: TestInfo) {
    const program = this._program();
    try { await program.obey({ ...order, file: this.spec.path }, new Turn(this, at, fixtures, info)); } catch (error) { this._failed ??= { error, site: program.sites.get(error) }; throw error; }
  }
  play(group: string, title: string, at: Location, fixtures: any, info: TestInfo) { return this._obey({ do: 'play', group, title }, at, fixtures, info); }
  async begin(fixtures: any, info: TestInfo) {
    this.saved = undefined;
    try { await this._obey({ do: 'begin' }, { file: this.spec.file, line: 1, column: 1 }, fixtures, info); } finally { await programs.get(this.spec.program)?.clear(); }
  }
  async end(fixtures: any, info: TestInfo) {
    // Waiting for a test that doesn't stop is not of the time that clearing away may take.
    const last = programs.get(this.spec.program);
    if (last?.busy && info.timeout) info.setTimeout(info.timeout + GRACE + 500);
    await last?.settle();
    // A new program knows what the last one has said. With nothing said, there is nothing to clear away that anybody knows of.
    const isNew = !programs.get(this.spec.program) || programs.get(this.spec.program)!.gone;
    if (isNew && this.saved === undefined) return;
    await this._obey({ do: 'end', saved: isNew ? this.saved : '' }, { file: this.spec.file, line: 1, column: 1 }, fixtures, info);
  }

  /** After a test and its hooks. The places that a failure passed come with the end of the program; the error is with the test already. */
  async explain(info: TestInfo) {
    const program = programs.get(this.spec.program);
    // A test that was ended from outside fails only now.
    await program?.settle();
    const failed = this._failed;
    this._failed = undefined;
    await program?.clear();
    if (!failed || !info._isFailure()) return;
    const frames = program?.sites.has(failed.error) || !program?.fatal ? await program?.quit() : program.fatal.frames, given = serializeError(failed.error);
    if (!frames?.length) return;
    if (failed.site) failed.site.frames = frames;
    for (const error of info.errors) if (error.message === given.message) error.stack = `${error.message}\n${stackLines(frames).join('\n')}`;
  }
}

/** One order to the program: a test, or what comes before or after all of them. */
class Turn {
  runs: Runs;
  at: Location;
  fixtures: any;
  info: TestInfo;
  /** The step that is open: what the program asks for belongs to it. */
  _step?: { at: Location; run: (what: () => any) => any; end: ReturnType<typeof deferred<void>>; done: Promise<any> };
  _run = bindContext((what: () => any) => what());
  /** The round of `t.tries()` that goes on: its calls belong to `toPass`, and end with its time. */
  round?: Tries;
  constructor(runs: Runs, at: Location, fixtures: any, info: TestInfo) { this.runs = runs; this.at = at; this.fixtures = fixtures; this.info = info; }
  site(): Site { const { file, line, column } = this._step?.at ?? this.at; return { stack: '', frames: [{ file, line, column }] }; }
  /** Makes a call as if it stood in the spec. */
  call(site: Site, what: () => any) { return (this.round?.run ?? this._step?.run ?? this._run)(() => calledFrom(site, what)); }
  async step(title: string) {
    await this.close();
    const end = deferred(), at = this.runs.source.step(this.at.line, title) ?? this.at, { file, line, column } = at;
    let run = this._run;
    const done = this._run(() => calledFrom({ stack: '', frames: [{ file, line, column }] }, () => given.step(title, () => { run = AsyncResource.bind((what: () => any) => what()); return end.promise; })));
    done.catch(() => {});
    this._step = { at, run, end, done };
  }
  async close(error?: any) {
    const step = this._step;
    this._step = undefined;
    if (!step) return;
    if (error === undefined) step.end.resolve(); else step.end.reject(error);
    await step.done.catch(() => {});
  }
}

// ---- the program --------------------------------------------------------------------------------------------------------------

class Program {
  gone = false;
  /** Of a panic, or of a program that was ended: what it said, and where. */
  fatal?: { message: string; frames: Frame[] };
  /** Where the calls stood whose errors the program has got. */
  sites = new Map<any, Site>();
  _spec: KovaSpec;
  _child: any;
  _errors: any[] = [undefined];
  _handles: any[] = [undefined];
  /** The contexts that a test opened beside its own. */
  _contexts: any[] = [];
  /** What lets go the requests that a test holds. */
  _held: (() => void)[] = [];
  /** The loops of a test, by their number in it. */
  _loops = new Map<number, Polled | Tries>();
  _routes = new Map<number, ReturnType<typeof deferred<any>>>();
  _routed = 0;
  _turn?: { number: number; turn: Turn; done: ReturnType<typeof deferred<void>> };
  _number = 0;
  _out = { rest: '', decoder: new StringDecoder('utf8') };
  _closed = deferred();
  /** Its last words: they are no output of the test. */
  _last: string | undefined;
  _err = new StringDecoder('utf8');

  constructor(spec: KovaSpec) {
    this._spec = spec;
    // In a group of its own, Ctrl+C reaches only us: what was begun is ended first.
    const child = this._child = spawn(spec.program, [], { stdio: ['pipe', 'pipe', 'pipe'], detached: true });
    child.stdout.on('data', (chunk: any) => this._hear(this._out.decoder.write(chunk)));
    child.stderr.on('data', (chunk: any) => this._complaint(this._err.write(chunk)));
    child.on('error', (error: any) => this._end(`${spec.program} can't be started: ${error.message}`));
    child.on('close', (code: number | null, signal: string | null) => this._end(this._last?.trim() || `the program ended (${signal ?? `exit ${code}`})`));
  }

  get busy() { return !!this._turn && !this.gone; }
  async obey(order: any, turn: Turn) {
    await this.settle();
    if (this.gone) throw this._lost();
    const number = ++this._number, done = deferred();
    // Each test counts its own from 1.
    this._loops.clear();
    this._turn = { number, turn, done };
    this._send({ ...order, number });
    try { await done.promise; } catch (error) { await turn.close(error); throw error; } finally { if (this._turn?.number === number) this._turn = undefined; }
    await turn.close();
  }
  /** A test whose time is over may still run: its calls have failed by now, and its waits are told to end. */
  async settle() {
    const running = this._turn;
    if (!running || this.gone) return;
    const goesOn = async (ms: number) => {
      let timer: any;
      const late = new Promise<boolean>(resolve => { timer = setTimeout(() => resolve(true), ms); });
      try { return await Promise.race([running.done.promise.then(() => false, () => false), late]); } finally { clearTimeout(timer); }
    };
    // A call that failed with its page ends the test by itself, and says more than the end of the time does.
    if (!await goesOn(500)) return;
    this._send({ do: 'over', number: running.number });
    if (!await goesOn(GRACE)) return;
    this._last ??= `The test went on ${GRACE} ms after its time was over, and its program was ended: a loop without an end?`;
    this._child.kill('SIGKILL');
    await this._closed.promise;
  }
  /** After a test, when its pictures and its trace are there: what it opened is closed, and what it held is let go. */
  async clear() {
    const open = this._contexts;
    this._contexts = [];
    this._handles = [undefined];
    this.letGo();
    await Promise.all(open.map(context => context.close().catch(() => {})));
  }
  /** At the end of a test, after its pictures and before its pages close: a request that is held then would never be answered. */
  hold(release: () => void) {
    const { info } = this._turn!.turn, last = info._onTestFunctionEnd;
    if (!this._held.length) info._onTestFunctionEnd = async () => { await last?.(); this.letGo(); };
    this._held.push(release);
  }
  letGo() { for (const release of this._held.splice(0)) release(); }
  /** Ends it, and gives the places that the last failure passed, the innermost first. */
  async quit(): Promise<Frame[]> {
    this._last = '';
    this._send({ do: 'quit' });
    this._child.stdin.end();
    await this._closed.promise;
    return this.fatal?.frames ?? [];
  }
  _send(message: any) { if (!this.gone) this._child.stdin.write(JSON.stringify(message) + '\n'); }
  _lost() { const error: any = new Error(this.fatal!.message); error.stack = [error.message, ...stackLines(this.fatal!.frames)].join('\n'); return error; }
  _end(last: string) {
    if (this.gone) return;
    this.gone = true;
    this.fatal = { message: `The program of this test ended: ${last.split(/\n(?: +in |error trace:)/, 1)[0].replace(/^panic: /, '')}`, frames: this._frames(last) };
    this._closed.resolve();
    this._turn?.done.reject(this._lost());
  }
  /** Of `error trace:` and of a panic, those in the package of the spec. */
  _frames(text: string): Frame[] {
    const frames: Frame[] = [];
    for (const line of text.split('\n')) {
      const at = /^\s+(\S+\.kova):(\d+):(\d+) in (.+?)(?: \((?:try|returned)\))?$/.exec(line) ?? /^\s+in (.+?)\s+(\S+\.kova):(\d+):(\d+)$/.exec(line);
      if (!at) continue;
      const [file, row, column, name] = at[1].endsWith('.kova') ? [at[1], at[2], at[3], at[4]] : [at[2], at[3], at[4], at[1]];
      if (file.startsWith('src/')) frames.push({ file: path.join(this._spec.root, file), line: +row, column: +column, function: name.replace(/^\w+::/, '') });
    }
    return frames;
  }

  _hear(text: string) {
    const out = this._out, lines = (out.rest + text).split('\n');
    out.rest = lines.pop()!;
    for (const line of lines) {
      const at = line.indexOf('\x1e');
      if (at) globalThis.process.stdout.write(at < 0 ? line + '\n' : line.slice(0, at));
      if (at >= 0) this._take(parse(line.slice(at + 1)));
    }
  }
  _complaint(text: string) {
    if (this._last === undefined) { const at = text.search(/^panic: /m); if (at < 0) { globalThis.process.stderr.write(text); return; } if (at) globalThis.process.stderr.write(text.slice(0, at)); this._last = ''; text = text.slice(at); }
    this._last += text;
  }
  _take(message: any) {
    const now = this._turn;
    if (message.id !== undefined) { void this._answer(message); return; }
    if (message.routed !== undefined) { this._routes.get(message.routed)?.resolve(message); return; }
    if ('saved' in message) { if (now && message.saved !== null) now.turn.runs.saved = JSON.stringify(message.saved); return; }
    if (!('done' in message) || !now) return;
    if (message.done) now.done.resolve(); else now.done.reject(this._errors[message.cause] ?? new Error(message.message));
  }

  // ---- calls
  async _answer(message: any) {
    const turn = this._turn?.turn;
    if (!turn) { this._send({ id: message.id, failure: { message: 'No test runs' } }); return; }
    const site = turn.site();
    try { this._send({ id: message.id, value: this._told(await this._do(message, turn, site, turn.round)) ?? null }); } catch (error: any) {
      this.sites.set(error, site);
      this._send({ id: message.id, failure: { message: plain(String(error?.message ?? error)), cause: this._errors.push(error) - 1 } });
    }
  }
  async _do(message: any, turn: Turn, site: Site, round?: Tries): Promise<any> {
    if (message.again) return this._loops.get(message.again)?.again() ?? true;
    if (message.tries) {
      let tries = this._loops.get(message.tries) as Tries;
      if (!tries) this._loops.set(message.tries, (tries = new Tries(turn, body => turn.call(site, () => expect(body).toPass(message.timeout ? { timeout: message.timeout } : undefined)))));
      return tries.again();
    }
    if (message.tried) return (this._loops.get(message.tried) as Tries).ended(message.failure && (this._errors[message.failure.cause] ?? new Error(message.failure.message)));
    // Its time may end while a call of the round still waits.
    return round ? Promise.race([this._make(message, turn, site), round.over]) : this._make(message, turn, site);
  }
  async _make(message: any, turn: Turn, site: Site): Promise<any> {
    const { call } = message, args = message.args.map((arg: any) => this._meant(arg, turn));
    if ('expect' in message) {
      const received = this._meant(message.expect, turn), { timeout, poll, every, inner } = message;
      if (inner) args.push({ useInnerText: true });
      if (poll) { let polled = this._loops.get(poll) as Polled; if (!polled) this._loops.set(poll, (polled = new Polled())); return polled.check(received, value => turn.call(site, () => this._matchers(expect.poll(value, { ...(timeout && { timeout }), ...(every && { intervals: [every] }) }), message)[call](...args))); }
      return turn.call(site, () => this._matchers((timeout ? expect.configure({ timeout }) : expect)(received), message)[call](...args));
    }
    if (message.on[0][0] === 'test') {
      if (call === 'step') return turn.step(args[0]);
      if (call === 'skip') return turn.call(site, () => turn.info.skip(...args));
      if (call === 'testId') return turn.info.testId;
      if (call === 'outputPath') return turn.info.outputPath(...args);
      return turn.info.setTimeout(args[0]);
    }
    const target = this._at(message.on, turn);
    if (call === '$routeTo') return turn.call(site, () => target.route(args[0], (route: any) => this._route(message.id, route)));
    if (call === '$routeSocket') {
      const sockets = new Sockets(args[1], (url, text) => this._ask(message.id, { message: { url, text } }));
      await turn.call(site, () => target.routeWebSocket(args[0], (socket: any) => sockets.take(socket)));
      // A route hears nothing of a page that is closed, as with Playwright.
      target.once('close', () => sockets.end());
      return this.keep(sockets);
    }
    if (call === '$answerEvent') return void target.on(args[0], (event: any) => this._event(message.id, target, args[0], event));
    if (call[0] === '$') return turn.call(site, () => (special as any)[call](target, args, this));
    return turn.call(site, () => target[call](...args));
  }
  /** The program has the handler; it is known there by the number of the call that gave it. */
  async _route(handler: number, route: any) {
    const request = route.request(), said = await this._ask(handler, { request: toldOf(request, await request.allHeaders()) });
    if (said?.failure !== undefined) throw new Error(`The handler of a route failed for ${request.method()} ${request.url()}: ${said.failure}`);
    return said?.answer ? route.fulfill(said.answer) : route.fallback();
  }
  /** What the handler of an event of a CDP session says is sent on that session. */
  async _event(handler: number, session: any, name: string, event: any) {
    const said = await this._ask(handler, { event });
    if (said?.failure !== undefined) throw new Error(`The handler of ${name} failed: ${said.failure}`);
    // A session may end meanwhile, as its page does, and so may the request that was paused: nobody waits for this answer.
    if (said?.answer) await session.send(said.answer.method, said.answer.params).catch((error: any) => { if (!/closed|detached|Invalid InterceptionId/i.test(error.message)) throw error; });
  }
  /** Undefined when the program has ended. */
  async _ask(handler: number, what: any): Promise<any> {
    const number = ++this._routed, answer = deferred<any>();
    this._routes.set(number, answer);
    this._send({ do: 'route', handler, number, ...what });
    try { return await Promise.race([answer.promise, this._closed.promise]); } finally { this._routes.delete(number); }
  }
  _matchers(all: any, message: any) { return message.not ? all.not : all; }
  /** `[["page"],["getByRole","button"],["$name","Save"],["first"]]`: the calls that lead to something. */
  _at(way: any[], turn: Turn): any {
    let at: any;
    for (let i = 0; i < way.length; i++) {
      const [name, ...given] = way[i];
      if (name === '$handle') { at = this._handles[given[0]]; if (!at) throw new Error('What this call is on is not there any more'); continue; }
      if (!at) { at = turn.fixtures[name]; if (!at) throw new Error(`There is no ${name} here: \`begin\` and \`end\` have \`t.browser\` only`); continue; }
      if (parts.includes(name)) { at = at[name.slice(1)]; continue; }
      const args = given.map((arg: any) => this._meant(arg, turn));
      let options: any;
      for (; way[i + 1]?.[0] === '$name' || way[i + 1]?.[0] === '$exact'; i++) (options ??= {})[way[i + 1][0].slice(1)] = this._meant(way[i + 1][1], turn);
      at = at[name](...args, ...(options ? [options] : []));
    }
    return at;
  }
  _meant(value: any, turn: Turn): any {
    if (typeof value !== 'object' || value === null) return value;
    if (Array.isArray(value)) return value.map(each => this._meant(each, turn));
    if ('$at' in value) return this._at(value.$at, turn);
    if ('$regex' in value) return new RegExp(value.$regex, value.flags);
    if ('$script' in value) return scriptOf(value.$script);
    if ('$whole' in value) return BigInt(value.$whole);
    if ('$bytes' in value) return buffers().Buffer.from(value.$bytes, 'base64');
    if ('$like' in value) return like(value.$like, this._meant(value.of, turn));
    const out: any = {};
    for (const key of Object.keys(value)) out[key] = this._meant(value[key], turn);
    return out;
  }
  keep(value: any, more: any = {}) { return new Kept({ $handle: this._handles.push(value) - 1, ...more }); }
  _told(value: any): any {
    if (value instanceof Kept) return value.told;
    if (value instanceof Uint8Array) return buffers().wrap(value).toString('base64');
    switch (typeof value === 'object' && value !== null ? value.constructor?.name : '') {
      case 'Response': return this.keep(value, { url: value.url(), status: value.status(), method: value.request().method() }).told;
      case 'APIResponse': return this.keep(value, { url: value.url(), status: value.status(), headers: value.headers() }).told;
      case 'Download': return this.keep(value, { url: value.url(), suggestedFilename: value.suggestedFilename() }).told;
      case 'FileChooser': return this.keep(value, { multiple: value.isMultiple() }).told;
      case 'BrowserContext': this._contexts.push(value); return this.keep(value).told;
      case 'Page': case 'CDPSession': return this.keep(value).told;
    }
    return value;
  }
}
/** In TypeScript a function goes to the page as its text. Here is only the text; an expression stays one. */
function scriptOf(text: string): any {
  if (!/^\s*(?:async\s+)?(?:function\b|\([^)]*\)\s*=>|[\w$]+\s*=>|\(\s*[{[][\s\S]*?\)\s*=>)/.test(text)) return text;
  return Object.defineProperty(() => {}, 'toString', { value: () => text });
}
/** A number of JSON is a double here: two ids of 64 bits that differ in the last digit would be equal. In what is expected they stay whole. The digits of a fraction or of an exponent are none. */
function parse(text: string): any {
  if (!/\d{16}/.test(text) || !text.includes('"expect":')) return JSON.parse(text);
  return JSON.parse(text.replace(/"(?:[^"\\]|\\.)*"|(?<![\d.eE+-])-?\d{16,}(?![\d.eE])/g, part => (part[0] === '"' ? part : `{"$whole":"${part}"}`)));
}
const kinds: Record<string, any> = { string: String, number: Number, boolean: Boolean, object: Object, array: Array };
function like(name: string, args: any[]): any {
  if (name !== 'any') return (expect as any)[name](...args);
  if (!Object.hasOwn(kinds, args[0])) throw new Error(`blinkrun::any("${args[0]}"): there are ${Object.keys(kinds).map(kind => `"${kind}"`).join(', ')}`);
  return expect.any(kinds[args[0]]);
}
/** Something that stays here; the program knows it by its number. */
class Kept { told: any; constructor(told: any) { this.told = told; } }

/** What a page or a context has, and no call leads to. */
const parts = ['$keyboard', '$mouse', '$touchscreen', '$request', '$clock'];
const toldOf = (request: any, headers: any) => ({ url: request.url(), method: request.method(), body: request.postData() ?? '', headers });

const hasMethod = (request: any, method: string | RegExp) => (method instanceof RegExp ? method.test(request.method()) : request.method() === method);

/** Calls whose shape in Kova is another one. */
const special = {
  $nextResponse(page: any, [method, url]: any[], program: Program) {
    const base = page.context()._options.baseURL;
    return coming(program, page.waitForResponse(method ? (response: any) => hasMethod(response.request(), method) && urlMatches(base, response.url(), url) : url));
  },
  async $holdRequests(page: any, [method, url]: any[], program: Program) {
    const over = deferred();
    let isOver = false;
    const release = () => { isOver = true; over.resolve(); };
    program.hold(release);
    await page.route(url, async (route: any) => {
      if (!isOver && hasMethod(route.request(), method)) await over.promise;
      return route.fallback();
    });
    return program.keep({ release });
  },
  $requests(page: any, [url]: any[], program: Program) {
    const base = page.context()._options.baseURL, seen: any[] = [];
    page.on('request', (request: any) => { if (urlMatches(base, request.url(), url)) seen.push(toldOf(request, request.headers())); });
    return program.keep({ seen: () => seen });
  },
  $events(session: any, [event]: any[], program: Program) {
    const seen: any[] = [];
    let given = 0, tell = deferred();
    session.on(event, (params: any) => { seen.push(params ?? null); tell.resolve(); tell = deferred(); });
    /** The first that wasn't given yet: it may have come already. */
    const next = async (ms: number) => {
      const until = Date.now() + ms;
      while (seen.length <= given) {
        let timer: any;
        const late = new Promise<boolean>(resolve => { timer = setTimeout(() => resolve(true), Math.max(0, until - Date.now())); });
        if (await Promise.race([tell.promise, late]).finally(() => clearTimeout(timer))) throw new Error(`Timeout ${ms}ms exceeded while waiting for event "${event}"`);
      }
      return seen[given++];
    };
    return program.keep({ seen: () => seen, next });
  },
  $next: (page: any, [event]: any[], program: Program) => coming(program, page.waitForEvent(event)),
  /** The next one is this one's, whatever `$dialogs` says of all. */
  $answerDialog: (page: any, [accept]: any[], program: Program) => coming(program, new Promise(resolve => {
    const once = (dialog: any) => { page.off('dialog', once); resolve(askedBy(dialog)); return answer(dialog, accept); };
    page.prependListener('dialog', once);
  })),
  $dialogs(page: any, [accept]: any[], program: Program) {
    const seen: any[] = [];
    page.on('dialog', (dialog: any) => { seen.push(askedBy(dialog)); return answer(dialog, accept); });
    return program.keep({ seen: () => seen });
  },
  $pages: (context: any, _: any[], program: Program) => context.pages().map((page: any) => program.keep(page).told),
  $wait: (coming: { promise: Promise<any> }) => coming.promise,
  $route: (on: any, [url, answer]: any[]) => on.route(url, (route: any) => (answer ? route.fulfill(answer) : route.abort())),
};
const askedBy = (dialog: any) => ({ kind: dialog.type(), message: dialog.message() });
/** A dialog is answered once, by the first who hears of it. */
const answered = new WeakSet<any>();
async function answer(dialog: any, accept: boolean) { if (answered.has(dialog)) return; answered.add(dialog); await (accept ? dialog.accept() : dialog.dismiss()); }
/** The test acts first, and waits then. */
function coming(program: Program, promise: Promise<any>) { promise.catch(() => {}); return program.keep({ promise }); }

/** `expect.poll`, whose values the program brings: it loops, and this says whether once more. */
class Polled {
  _ended = false;
  _give?: (value: any) => void;
  _asked = deferred();
  _run?: Promise<any>;
  /** Its time may be over between two rounds: then this fails, or the loop would end as if all were well. */
  async again() { if (this._ended) await this._run; return !this._ended; }
  async check(value: any, start: (value: () => any) => Promise<any>) {
    this._asked = deferred();
    if (this._give) { this._give(value); this._give = undefined; } else {
      let first = true;
      this._run = start(() => { if (first) { first = false; return value; } const next = new Promise(resolve => { this._give = resolve; }); this._asked.resolve(); return next; });
      this._run.then(() => { this._ended = true; }, () => { this._ended = true; });
    }
    // Until it wants another value, or is over.
    await Promise.race([this._asked.promise, this._run]);
  }
}

/** `expect(…).toPass()`, whose function is a round of the program's loop. */
class Tries {
  /** Rejects when `toPass` has given up. */
  over: Promise<any>;
  run?: (what: () => any) => any;
  _turn: Turn;
  _done: Promise<any>;
  _asked = deferred();
  _round?: ReturnType<typeof deferred<void>>;
  constructor(turn: Turn, start: (body: () => Promise<void>) => Promise<any>) {
    this._turn = turn;
    this._done = start(() => {
      this.run = AsyncResource.bind((what: () => any) => what());
      this._round = deferred();
      this._asked.resolve();
      return this._round.promise;
    });
    this.over = this._done.then(() => new Promise(() => {}));
    this.over.catch(() => {});
  }
  /** Whether there is another round to play. */
  async again() {
    if (this._turn.round === this) throw new Error('The last round has not said how it ended: `try tries.ended(…)` belongs at its end');
    const goesOn = await Promise.race([this._done.then(() => false), this._asked.promise.then(() => true)]);
    if (goesOn) this._turn.round = this;
    return goesOn;
  }
  ended(error?: any) {
    this._turn.round = undefined;
    this._asked = deferred();
    if (error) this._round!.reject(error); else this._round!.resolve();
  }
}

interface SocketState { url: string; isOpen: boolean; sent: number; received: number }
type Gate = ReturnType<typeof deferred<void>>;
/** `lost` is the `hold` that was on when the page went away: what it held is for nobody. */
interface SocketPair { socket: any; server?: any; state: SocketState; left: Gate; lost?: Gate; isCut?: boolean; sorted?: Promise<void> }
/** The WebSockets that a route of the program's has caught. */
class Sockets {
  _ask: (url: string, text: string) => Promise<any>;
  _hasServer: boolean;
  _open = new Set<SocketPair>();
  _all: SocketState[] = [];
  _messages: string[] = [];
  _heard: string[] = [];
  _refused?: number;
  /** What waits for `release`, or for that of its group; undefined once it has come. */
  _held?: { group?: string; pass: () => void }[] = [];
  /** From `hold` to `release`: what a page sends waits for it, and nobody is asked about it before. */
  _line?: Gate;
  constructor(hasServer: boolean, ask: (url: string, text: string) => Promise<any>) { this._hasServer = hasServer; this._ask = ask; }
  take(socket: any) {
    const state: SocketState = { url: socket.url(), isOpen: this._refused === undefined, sent: 0, received: 0 };
    this._all.push(state);
    if (this._refused !== undefined) return void socket.close({ code: this._refused });
    const pair: SocketPair = { socket, server: this._hasServer ? socket.connectToServer() : undefined, state, left: deferred() };
    socket._watch = (type: string, message: any) => { if (type === 'messageFromPage') state.sent++; else if (type === 'messageFromServer') { state.received++; this._heard.push(String(message)); } else this._leave(pair); };
    this._open.add(pair);
    let last = Promise.resolve(), asked = 0, end: (() => void) | undefined;
    // One after another: the program answers each on its own.
    socket.onMessage((message: any) => {
      const line = this._line;
      this._messages.push(String(message));
      asked++;
      last = last.then(async () => {
        if (line) await Promise.race([line.promise, pair.left.promise]);
        if (!pair.isCut && !(line && pair.lost === line)) await this._answer(pair, message);
        if (!--asked) end?.();
      });
      // Those that wait for `release` are asked about after it.
      if (!line) pair.sorted = last;
    });
    // What the page said before it went still goes to the server, though the program is asked about it only now.
    if (pair.server) socket.onClose((code: any, reason: any) => { end = () => void pair.server.close({ code, reason }); if (!asked) end(); });
  }
  async _answer(pair: SocketPair, message: any) {
    const url = pair.socket.url(), said = await this._ask(url, String(message)), answer = said?.answer;
    if (said?.failure !== undefined) throw new Error(`The handler of a WebSocket failed for a message to ${url}: ${said.failure}`);
    if (!answer || pair.isCut) return;
    if (answer.text !== undefined) return void (this._open.has(pair) && pair.socket.send(answer.text));
    if (answer.close !== undefined) return this._cut(pair, answer.close);
    if (answer.drop) return;
    if (!pair.server) throw new Error(`The handler of a WebSocket let a message to ${url} pass, and there is no server behind \`answer_web_socket\``);
    if (answer.hold && this._held) this._held.push({ group: answer.group, pass: () => { if (this._open.has(pair)) pair.server.send(message); } });
    else pair.server.send(message);
  }
  _leave(pair: SocketPair) { this._open.delete(pair); pair.state.isOpen = false; pair.lost ??= this._line; pair.left.resolve(); }
  _cut(pair: SocketPair, code: number) { pair.isCut = true; this._leave(pair); void pair.server?.close(); void pair.socket.close({ code }); }
  send(text: string) { for (const { socket } of this._open) socket.send(text); }
  end() { for (const pair of [...this._open]) this._leave(pair); }
  close(code: number) { if (this._held) this._held = []; for (const pair of [...this._open]) this._cut(pair, code); }
  refuse(code: number) { this._refused = code; this.close(code); }
  accept() { this._refused = undefined; }
  hold() { this._line ??= deferred(); }
  release() {
    const held = this._held, line = this._line;
    this._held = this._line = undefined;
    for (const { pass } of held ?? []) pass();
    line?.resolve();
  }
  /** What came before this call belongs to it, though the program may not have said yet in which group that is. */
  async releaseOnly(group: string) {
    await Promise.all([...this._open].map(pair => pair.sorted));
    const held = this._held;
    this._held = held?.filter(each => each.group !== group);
    for (const each of held ?? []) if (each.group === group) each.pass();
  }
  messages() { return this._messages; }
  heard() { return this._heard; }
  sockets() { return this._all; }
}
