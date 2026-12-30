/** `expect`: one object for each call, with its matchers on a prototype shared by all; every matcher is a step of the test. */
import { isString } from '../client/api.ts';
import { callSite, framesOf, stackLines } from '../client/stack.ts';
import { red } from '../client/colors.ts';
import { currentTestInfo, stepZone } from '../test/globals.ts';
import { CustomAsymmetric, asymmetric, customTesters, notAsymmetric } from './asymmetric.ts';
import { getType } from './format.ts';
import { jestMatchers } from './jest.ts';
import type { MatcherResult, State } from './jest.ts';
import { matcherErrorMessage, matcherHint, printReceived, printWithType, stringify, utils } from './utils.ts';
import { matcherDeadline, poll, timedOutMessage, webMatchers } from './web.ts';

const N = globalThis.__blinkrun;

interface Info { message?: string; timeout?: number; soft?: boolean; poll?: { timeout?: number; intervals?: number[] }; isNot: boolean; promise: '' | 'resolves' | 'rejects' }
type Matcher = (this: any, received: any, ...args: any[]) => any;
/** A failed matcher, as Jest throws it. */
class MatcherError extends Error { matcherResult?: any; }

/** Whatever isn't on the prototypes above it. */
const unknown = new Proxy({}, { get(_target, name) { if (typeof name === 'string') throw new Error(`expect: Property '${name}' not found.`); return undefined; } });

class Matchers {
  _actual: any;
  _info: Info;
  constructor(actual: any, info: Info) { this._actual = actual; this._info = info; }
}
Object.setPrototypeOf(Matchers.prototype, unknown);
const derived = (from: Matchers, change: Partial<Info>): any => new (from.constructor as any)(from._actual, { ...from._info, ...change });
const missing = (name: string) => new Error(`expect: Property '${name}' not found.`);
Object.defineProperties(Matchers.prototype, {
  not: { get(this: Matchers) { if (this._info.isNot) throw missing('not'); return derived(this, { isNot: true }); } },
  resolves: { get(this: Matchers) { return settled(this, 'resolves'); } },
  rejects: { get(this: Matchers) { return settled(this, 'rejects'); } },
});
function settled(from: Matchers, promise: 'resolves' | 'rejects') {
  if (from._info.isNot || from._info.promise) throw missing(promise);
  if (from._info.poll) return from;
  return derived(from, { promise });
}

function define(type: any, name: string, matcher: Matcher) {
  Object.defineProperty(type.prototype, name, {
    configurable: true, enumerable: true, writable: true,
    value: function called(this: Matchers, ...args: any[]) { return callMatcher(called, name, matcher, this, args); },
  });
}
function callMatcher(called: any, name: string, matcher: Matcher, on: Matchers, args: any[]): any {
  const info = on._info, testInfo = currentTestInfo();
  if (info.poll && name in webMatchers) throw new Error(`\`expect.poll()\` does not support "${name}" matcher.`);
  if (!testInfo) return info.poll ? pollMatcher(name, on, args) : settle(name, matcher, on, args, undefined);

  const suffix = name === 'toHaveScreenshot' ? screenshotName(args[0]) : '';
  const words = `${info.poll ? 'poll ' : ''}${info.soft ? 'soft ' : ''}${info.isNot ? 'not ' : ''}${name}${suffix}`;
  const shortTitle = info.message || `Expect "${words}"`, site = callSite(called);
  const step = testInfo._addStep({
    category: 'expect', apiName: `expect${info.poll ? '.poll ' : ''}${info.soft ? '.soft ' : ''}${info.isNot ? '.not' : ''}.${name}${suffix}`,
    title: name !== 'toHaveScreenshot' && on._actual?._selector !== undefined && on._actual.constructor?.name === 'Locator' ? `${shortTitle} ${on._actual.toString()}` : shortTitle,
    shortTitle, params: args[0] ? { expected: args[0] } : undefined, infectParentStepsWithError: info.soft, site,
  });
  const failed = (thrown: any) => {
    let error = thrown;
    if (thrown instanceof Error && (thrown as any).matcherResult) {
      const { suggestedRebaseline } = (thrown as any).matcherResult;
      if (suggestedRebaseline) { step.complete({ suggestedRebaseline }); return; }
      if (info.message) thrown.message = `${info.message}\n\n${thrown.message}`;
      error = thrown;
      error.stack = [`${thrown.name}: ${thrown.message}`, ...stackLines(framesOf(site))].join('\n');
    }
    step.complete({ error });
    if (!info.soft) throw error;
    testInfo._failWithError(error);
  };
  try {
    const result = stepZone.run(step, () => (info.poll ? pollMatcher(name, on, args) : settle(name, matcher, on, args, step)));
    if (result instanceof Promise) return result.then(() => { step.complete({}); }).catch(failed);
    step.complete({});
    return result;
  } catch (error) { failed(error); }
}
function screenshotName(given: any): string {
  const name = given && typeof given === 'object' && !Array.isArray(given) ? given.name : given, text = Array.isArray(name) ? name.join('/') : name || '';
  return text && `(${text})`;
}

/** With `resolves` and `rejects`, the promise first. */
function settle(name: string, matcher: Matcher, on: Matchers, args: any[], step: any): any {
  const { promise, isNot } = on._info;
  if (!promise) return judge(matcher, on._actual, on._info, args, step);
  const o = { isNot, promise }, received = typeof on._actual === 'function' ? on._actual() : on._actual;
  if (typeof received?.then !== 'function') throw new MatcherError(matcherErrorMessage(matcherHint(name, undefined, '', o), `${red('received')} value must be a promise or a function returning a promise`, printWithType('Received', on._actual, printReceived)));
  const wrong = (text: string, value: any): never => { throw new MatcherError(`${matcherHint(name, undefined, '', o)}\n\nReceived promise ${text} to value: ${printReceived(value)}`); };
  return received.then(
    (value: any) => (promise === 'rejects' ? wrong('resolved instead of rejected\nResolved', value) : judge(matcher, value, on._info, args, step)),
    (error: any) => (promise === 'resolves' ? wrong('rejected instead of resolved\nRejected', error) : judge(matcher, error, on._info, args, step)),
  );
}
const noEquals = () => { throw new Error('It looks like you are using custom expect matchers that are not compatible with Playwright. See https://aka.ms/playwright/expect-compatibility'); };
function judge(matcher: Matcher, received: any, info: Info, args: any[], step: any): any {
  const state: State = { isNot: info.isNot, promise: info.promise, utils, timeout: info.timeout ?? currentTestInfo()?._projectInternal?.expect?.timeout ?? 5000, equals: noEquals, _stepInfo: step?.info, _step: step };
  const result = matcher.call(state, received, ...args);
  return typeof result?.then === 'function' ? result.then((late: any) => verdict(late, info)) : verdict(result, info);
}
function verdict(result: MatcherResult, info: Info) {
  if (typeof result !== 'object' || result === null || typeof result.pass !== 'boolean' || (result.message && typeof result.message !== 'string' && typeof result.message !== 'function'))
    throw new Error(`Unexpected return from a matcher function.\nMatcher functions should return an object in the following format:\n  {message?: string | function, pass: boolean}\n'${stringify(result)}' was returned`);
  if (result.pass !== info.isNot) return;
  const error = new MatcherError((typeof result.message === 'function' ? result.message() : result.message) || red('No message was specified for this matcher.'));
  error.matcherResult = { ...result, message: error.message };
  throw error;
}
async function pollMatcher(name: string, on: Matchers, args: any[]) {
  const info = on._info, testInfo = currentTestInfo(), { intervals, timeout } = info.poll!;
  const { deadline, timeoutMessage } = matcherDeadline(testInfo, timeout ?? info.timeout ?? testInfo?._projectInternal?.expect?.timeout ?? 5000);
  const outcome = await poll(testInfo, async () => {
    const value = await on._actual();
    try { (new (on.constructor as any)(value, { ...info, soft: false, poll: undefined }) as any)[name](...args); return { again: false }; } catch (error) { return { again: true, result: error }; }
  }, deadline, intervals);
  if (outcome.timedOut) throw new Error(timedOutMessage(outcome.result, timeoutMessage));
}

// ------------------------------------------------------------------------------------------------- the function itself

const statics: any = Object.create(Function.prototype);
Object.assign(statics, asymmetric, { not: { ...notAsymmetric }, addEqualityTesters(testers: any[]) {
  if (!Array.isArray(testers)) throw new TypeError(`expect.customEqualityTesters: Must be set to an array of Testers. Was given "${getType(testers)}"`);
  customTesters.push(...testers);
} });

const ownMatchers = Symbol('matchers');
type Settings = Pick<Info, 'message' | 'timeout' | 'soft' | 'poll'>;
function create(settings: Settings, type: any, user: Record<string, Matcher>): any {
  const expect: any = (actual: any, messageOrOptions?: any) => {
    if (settings.poll && typeof actual !== 'function') throw new Error('`expect.poll()` accepts only function as a first argument');
    return new type(actual, { ...settings, message: (isString(messageOrOptions) ? messageOrOptions : messageOrOptions?.message) || settings.message, isNot: false, promise: '' });
  };
  Object.setPrototypeOf(expect, statics);
  expect[ownMatchers] = user;
  expect.configure = (o: any) => {
    const next = { ...settings };
    if ('message' in o) next.message = o.message;
    if ('timeout' in o) next.timeout = o.timeout;
    if ('soft' in o) next.soft = o.soft;
    if ('_poll' in o) next.poll = o._poll ? { timeout: o._poll.timeout ?? settings.poll?.timeout, intervals: o._poll.intervals ?? settings.poll?.intervals } : undefined;
    return create(next, type, user);
  };
  // Made once: `expect.soft(…)` and `expect.poll(…)` are called for every check.
  let soft: any;
  expect.soft = (actual: any, messageOrOptions?: any) => (soft ??= expect.configure({ soft: true }))(actual, messageOrOptions);
  expect.poll = (actual: any, messageOrOptions?: any) => expect.configure({ _poll: isString(messageOrOptions) ? {} : messageOrOptions || {} })(actual, messageOrOptions);
  expect.extend = (matchers: Record<string, Matcher>) => {
    class Extended extends type {}
    for (const name of Object.keys(matchers)) {
      const matcher = matchers[name];
      if (typeof matcher !== 'function') throw new TypeError(`expect.extend: \`${name}\` is not a valid matcher. Must be a function, is "${getType(matcher)}"`);
      define(Extended, name, matcher);
      // Known to every `expect`, as in Jest; the ones made before keep what they had by that name.
      if (!(name in webMatchers) && name !== 'toMatchSnapshot') define(Matchers, name, matcher);
      const context = (inverse: boolean) => (...sample: any[]) => new CustomAsymmetric(name, matcher, inverse, sample);
      statics[name] = context(false);
      statics.not[name] = context(true);
    }
    return create(settings, Extended, { ...user, ...matchers });
  };
  return expect;
}
for (const name of Object.keys(jestMatchers)) define(Matchers, name, jestMatchers[name]);
define(Matchers, 'toThrowError', jestMatchers.toThrow);
class WebMatchers extends Matchers {}
for (const name of Object.keys(webMatchers)) define(WebMatchers, name, webMatchers[name]);
define(WebMatchers, 'toMatchSnapshot', function (this: any, ...args: any[]) { return N.requireModule('blinkrun:expect/snapshot.ts').toMatchSnapshot.apply(this, args); });

export const expect: any = create({}, WebMatchers, {});
export function mergeExpects(...expects: any[]): any {
  let merged = expect;
  for (const each of expects) if (each[ownMatchers] && Object.keys(each[ownMatchers]).length) merged = merged.extend(each[ownMatchers]);
  return merged;
}
