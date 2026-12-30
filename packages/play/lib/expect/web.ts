/** Matchers that ask the page until it agrees or their time is over. (Messages as Playwright's: Apache-2.0, © Microsoft Corporation; see NOTICE.) */
import { api, isRegExp, isString } from '../client/api.ts';
import { dim, green, red } from '../client/colors.ts';
import { callLogLines } from '../client/errors.ts';
import { absoluteURL, urlMatches } from '../client/strings.ts';
import { currentTestInfo } from '../test/globals.ts';
import { receivedWithMark, receivedWithMatch } from './jest.ts';
import type { MatcherResult, State } from './jest.ts';
import { printDiffOrStringify, printExpected, printReceived, printWithType } from './utils.ts';

const N = globalThis.__blinkrun;

export function expectTypes(receiver: any, types: string[], name: string) {
  if (typeof receiver === 'object' && types.includes(receiver?.constructor?.name)) return;
  throw new Error(`${name} can be only used with ${types.join(' or ')} object${types.length > 1 ? 's' : ''}`);
}

export interface MessageDetails {
  isNot: boolean; promise?: string; name: string; receiver?: string; locator?: string; expectation: string; timeout?: number; timedOut?: boolean;
  expected?: string; received?: string; diff?: string; errorMessage?: string; log?: string[];
}
export function matcherMessage(d: MessageDetails): string {
  let { expected, received, diff } = d;
  const lines = diff?.split('\n');
  if (lines?.length === 2) { [expected, received] = lines; diff = undefined; }
  const align = !d.errorMessage && expected?.startsWith('Expected:') && (!received || received.startsWith('Received:')) ? ' ' : '';
  let text = `${dim('expect(')}${red(d.receiver ?? (d.locator ? 'locator' : 'page'))}${dim(`)${d.promise ? '.' + d.promise : ''}${d.isNot ? '.not' : ''}.`)}${d.name}${dim('(')}${green(d.expectation)}${dim(')')} failed\n\n`;
  if (d.locator) text += `Locator: ${align}${d.locator}\n`;
  if (expected) text += expected + '\n';
  if (received) text += received + '\n';
  if (d.timedOut && d.timeout) text += `Timeout: ${align}${d.timeout}ms\n`;
  if (diff) text += diff + '\n';
  if (d.errorMessage) text += d.errorMessage + (d.errorMessage.endsWith('\n') ? '' : '\n');
  return text + (d.log?.some(line => line) ? `\nCall log:\n${dim(d.log.join('\n'))}\n` : '');
}

const expectedText = (items: any[], options: { matchSubstring?: boolean; ignoreCase?: boolean; normalizeWhiteSpace?: boolean } = {}) =>
  items.map(item => ({ string: isString(item) ? item : undefined, regexSource: isRegExp(item) ? item.source : undefined, regexFlags: isRegExp(item) ? item.flags : undefined, ...options }));

export async function ask(state: State, receiver: any, expression: string, options: any): Promise<any> {
  const step = state._step, frame = receiver._frame ?? receiver.mainFrame(), title = step?.shortTitle ?? `Expect "${expression}"`;
  const result = await api(step?.apiName ?? 'locator._expect', title, () => N.expect(frame._id, receiver._selector ?? '', expression, options), undefined, 'internal');
  // Nobody reads the log of what went well.
  if (result.matches === options.isNot) result.log = callLogLines([title + (options.timeout ? ` with timeout ${options.timeout}ms` : ''), ...result.log ?? []]);
  return result;
}
type Query = [expression: string, options?: any];
interface Outcome { pass: boolean; received: any; log?: string[]; timedOut?: boolean; errorMessage?: string; timeout: number }

async function query(state: State, receiver: any, [expression, options]: Query, given: any): Promise<Outcome> {
  const timeout = given?.timeout ?? state.timeout;
  const { matches, received, log, timedOut, errorMessage } = await ask(state, receiver, expression, { ...options, isNot: !!state.isNot, timeout });
  return { pass: matches, received, log, timedOut, errorMessage, timeout };
}
function result(state: State, name: string, receiver: any, outcome: Outcome, expected: any, expectation: string, print: () => Partial<MessageDetails>): MatcherResult {
  const { pass, received, log, timedOut, errorMessage, timeout } = outcome;
  if (pass === !state.isNot) return { name, message: () => '', pass, expected };
  return {
    name, expected, pass, actual: received, log, timeout: timedOut ? timeout : undefined,
    message: () => matcherMessage({ isNot: state.isNot, promise: state.promise, name, expectation, locator: receiver._selector === undefined ? undefined : receiver.toString(), timeout, timedOut, errorMessage, log, ...print() }),
  };
}

/** A state of the element: visible, checked, … */
async function truthy(state: State, name: string, locator: any, expected: string, argument: string, asked: Query, options: any): Promise<MatcherResult> {
  expectTypes(locator, ['Locator'], name);
  const outcome = await query(state, locator, asked, options);
  return result(state, name, locator, outcome, expected, argument, () => ({
    expected: `Expected: ${outcome.pass ? 'not ' : ''}${expected}`, received: outcome.errorMessage ? '' : `Received: ${outcome.pass ? expected : outcome.received}`,
  }));
}
/** A list or a value. */
async function equal(state: State, name: string, locator: any, expected: any, asked: () => Query, options: any): Promise<MatcherResult> {
  expectTypes(locator, ['Locator'], name);
  const outcome = await query(state, locator, asked(), options);
  return result(state, name, locator, outcome, expected, 'expected', () => {
    const { pass, received, errorMessage } = outcome;
    if (pass) return { expected: `Expected: not ${printExpected(expected)}`, received: errorMessage ? '' : `Received: ${printReceived(received)}` };
    if (errorMessage) return { expected: `Expected: ${printExpected(expected)}` };
    // An expression that matches is no difference.
    const shown = Array.isArray(expected) && Array.isArray(received) ? expected.map((item, i) => (isRegExp(item) && item.test(received[i]) ? received[i] : item)) : expected;
    return { diff: printDiffOrStringify(shown, received, 'Expected', 'Received', false) };
  });
}
/** One text. */
async function text(state: State, name: string, receiver: any, type: string, expected: any, asked: () => Query, options: any, substring = false): Promise<MatcherResult> {
  expectTypes(receiver, [type], name);
  if (typeof expected !== 'string' && !(expected && typeof expected.test === 'function')) {
    throw new Error(matcherMessage({ promise: state.promise, isNot: state.isNot, locator: type === 'Locator' ? receiver.toString() : undefined, name, expectation: 'expected', errorMessage: `Error: ${green('expected')} value must be a string or regular expression\n${printWithType('Expected', expected, printExpected)}` }));
  }
  const outcome = await query(state, receiver, asked(), options);
  return result(state, name, receiver, outcome, expected, 'expected', () => {
    const { pass, errorMessage } = outcome, received = outcome.received || '', isText = typeof expected === 'string';
    const expectedLabel = `Expected${isText ? (substring ? ' substring' : '') : ' pattern'}`, receivedLabel = `Received${isText && !substring ? '' : ' string'}`;
    if (pass) {
      return {
        expected: `${expectedLabel}: not ${printExpected(expected)}`,
        received: errorMessage ? undefined : `${receivedLabel}: ${isText ? receivedWithMark(received, received.indexOf(expected), expected.length) : receivedWithMatch(received, typeof expected.exec === 'function' ? expected.exec(received) : null)}`,
      };
    }
    return errorMessage ? { expected: `${expectedLabel}: ${printExpected(expected)}` } : { diff: printDiffOrStringify(expected, received, expectedLabel, receivedLabel, false) };
  });
}
/** Matchers of one text that take only the expression, the way of comparing and its options. */
const oneText = (name: string, expression: string, how?: (options: any) => any) => function (this: State, locator: any, expected: any, options?: any) {
  return text(this, name, locator, 'Locator', expected, () => [expression, { expectedText: expectedText([expected], how?.(options)) }], options);
};
const accessible = (options: any) => ({ ignoreCase: options?.ignoreCase, normalizeWhiteSpace: true });
const plainState = (name: string, expression: string, expected: string) => function (this: State, locator: any, options?: any) { return truthy(this, name, locator, expected, '', [expression], options); };
/** `toBeVisible({ visible: false })` and the like. */
const flagged = (name: string, flag: string, yes: string, no: string, expressions: [string, string]) => function (this: State, locator: any, options?: any) {
  const on = !options || options[flag] === undefined || options[flag];
  return truthy(this, name, locator, on ? yes : no, on ? '' : `{ ${flag}: false }`, [expressions[on ? 0 : 1]], options);
};

/** These wait: `expect.poll` doesn't take them. */
export const webMatchers: Record<string, (this: State, received: any, ...args: any[]) => Promise<MatcherResult>> = {
  toBeAttached: flagged('toBeAttached', 'attached', 'attached', 'detached', ['to.be.attached', 'to.be.detached']),
  toBeChecked(locator, options) {
    const { checked, indeterminate } = options ?? {};
    const [expected, argument] = indeterminate ? ['indeterminate', '{ indeterminate: true }'] : checked === false ? ['unchecked', '{ checked: false }'] : ['checked', ''];
    return truthy(this, 'toBeChecked', locator, expected, argument, ['to.be.checked', { expectedValue: { checked, indeterminate } }], options);
  },
  toBeDisabled: plainState('toBeDisabled', 'to.be.disabled', 'disabled'),
  toBeEditable: flagged('toBeEditable', 'editable', 'editable', 'readOnly', ['to.be.editable', 'to.be.readonly']),
  toBeEmpty: plainState('toBeEmpty', 'to.be.empty', 'empty'),
  toBeEnabled: flagged('toBeEnabled', 'enabled', 'enabled', 'disabled', ['to.be.enabled', 'to.be.disabled']),
  toBeFocused: plainState('toBeFocused', 'to.be.focused', 'focused'),
  toBeHidden: plainState('toBeHidden', 'to.be.hidden', 'hidden'),
  toBeInViewport(locator, options) { return truthy(this, 'toBeInViewport', locator, 'in viewport', '', ['to.be.in.viewport', { expectedNumber: options?.ratio }], options); },
  toBeVisible: flagged('toBeVisible', 'visible', 'visible', 'hidden', ['to.be.visible', 'to.be.hidden']),
  toContainText(locator, expected, options = {}) {
    const { ignoreCase, useInnerText } = options, how = { matchSubstring: true, normalizeWhiteSpace: true, ignoreCase };
    if (Array.isArray(expected)) return equal(this, 'toContainText', locator, expected, () => ['to.contain.text.array', { expectedText: expectedText(expected, how), useInnerText }], options);
    return text(this, 'toContainText', locator, 'Locator', expected, () => ['to.have.text', { expectedText: expectedText([expected], how), useInnerText }], options, true);
  },
  toHaveText(locator, expected, options = {}) {
    const { ignoreCase, useInnerText } = options, how = { normalizeWhiteSpace: true, ignoreCase };
    if (Array.isArray(expected)) return equal(this, 'toHaveText', locator, expected, () => ['to.have.text.array', { expectedText: expectedText(expected, how), useInnerText }], options);
    return text(this, 'toHaveText', locator, 'Locator', expected, () => ['to.have.text', { expectedText: expectedText([expected], how), useInnerText }], options);
  },
  async toContainClass(locator, expected, options) {
    if (Array.isArray(expected)) {
      if (expected.some(isRegExp)) throw new Error('"expected" argument in toContainClass cannot contain RegExp values');
      return equal(this, 'toContainClass', locator, expected, () => ['to.contain.class.array', { expectedText: expectedText(expected) }], options);
    }
    if (isRegExp(expected)) throw new Error('"expected" argument in toContainClass cannot be a RegExp value');
    return text(this, 'toContainClass', locator, 'Locator', expected, () => ['to.contain.class', { expectedText: expectedText([expected]) }], options);
  },
  toHaveClass(locator, expected, options) {
    if (Array.isArray(expected)) return equal(this, 'toHaveClass', locator, expected, () => ['to.have.class.array', { expectedText: expectedText(expected) }], options);
    return text(this, 'toHaveClass', locator, 'Locator', expected, () => ['to.have.class', { expectedText: expectedText([expected]) }], options);
  },
  toHaveAccessibleDescription: oneText('toHaveAccessibleDescription', 'to.have.accessible.description', accessible),
  toHaveAccessibleErrorMessage: oneText('toHaveAccessibleErrorMessage', 'to.have.accessible.error.message', accessible),
  toHaveAccessibleName: oneText('toHaveAccessibleName', 'to.have.accessible.name', accessible),
  toHaveAttribute(locator, name, expected, options) {
    if (!options && typeof expected === 'object' && !isRegExp(expected)) { options = expected; expected = undefined; }
    if (expected === undefined) return truthy(this, 'toHaveAttribute', locator, 'have attribute', '', ['to.have.attribute', { expressionArg: name }], options);
    return text(this, 'toHaveAttribute', locator, 'Locator', expected, () => ['to.have.attribute.value', { expressionArg: name, expectedText: expectedText([expected], { ignoreCase: options?.ignoreCase }) }], options);
  },
  toHaveCount(locator, expected, options) { return equal(this, 'toHaveCount', locator, expected, () => ['to.have.count', { expectedNumber: expected }], options); },
  toHaveCSS(locator, name, expected, options) { return text(this, 'toHaveCSS', locator, 'Locator', expected, () => ['to.have.css', { expressionArg: name, expectedText: expectedText([expected]) }], options); },
  toHaveId: oneText('toHaveId', 'to.have.id'),
  toHaveJSProperty(locator, name, expected, options) { return equal(this, 'toHaveJSProperty', locator, expected, () => ['to.have.property', { expressionArg: name, expectedValue: expected }], options); },
  async toHaveRole(locator, expected, options) {
    if (!isString(expected)) throw new Error('"role" argument in toHaveRole must be a string');
    return text(this, 'toHaveRole', locator, 'Locator', expected, () => ['to.have.role', { expectedText: expectedText([expected]) }], options);
  },
  toHaveValue: oneText('toHaveValue', 'to.have.value'),
  toHaveValues(locator, expected, options) { return equal(this, 'toHaveValues', locator, expected, () => ['to.have.values', { expectedText: expectedText(expected) }], options); },
  toHaveTitle(page, expected, options = {}) { return text(this, 'toHaveTitle', page, 'Page', expected, () => ['to.have.title', { expectedText: expectedText([expected], { normalizeWhiteSpace: true }) }], options); },
  async toHaveURL(page, expected, options) {
    if (typeof expected === 'function') return urlPredicate(this, page, expected, options);
    if (typeof expected === 'string') expected = absoluteURL(page.context()._options.baseURL, expected);
    return text(this, 'toHaveURL', page, 'Page', expected, () => ['to.have.url', { expectedText: expectedText([expected], { ignoreCase: options?.ignoreCase }) }], options);
  },
  async toBeOK(response) {
    expectTypes(response, ['APIResponse'], 'toBeOK');
    const pass = response.ok(), failed = pass === this.isNot, type = response.headers()['content-type'];
    const body = failed && type && textual.test(type) ? await response.text() : failed ? null : undefined;
    return {
      pass,
      message: () => matcherMessage({ isNot: this.isNot, promise: this.promise, name: 'toBeOK', receiver: 'response', expectation: '', log: response._data.log })
        + (body === null ? '' : `\nResponse text:\n${dim(body?.slice(0, 1000) || '')}`),
    };
  },
  async toPass(callback, options = {}) {
    const testInfo = currentTestInfo(), settings = testInfo?._projectInternal.expect?.toPass;
    const { deadline, timeoutMessage } = matcherDeadline(testInfo, options.timeout ?? settings?.timeout ?? 0);
    const outcome = await poll(testInfo, async () => {
      try { await callback(); return { again: !!this.isNot }; } catch (error) { return { again: !this.isNot, result: error }; }
    }, deadline, options.intervals ?? settings?.intervals);
    if (!outcome.timedOut) return { pass: !this.isNot, message: () => '' };
    return { pass: !!this.isNot, message: () => timedOutMessage(outcome.result, timeoutMessage) };
  },
  toHaveScreenshot(...args) { return N.requireModule('blinkrun:expect/snapshot.ts').toHaveScreenshot.apply(this, args); },
  toMatchAriaSnapshot(...args) { return N.requireModule('blinkrun:expect/snapshot.ts').toMatchAriaSnapshot.apply(this, args); },
};
const textual = /^(text\/.*?|application\/(json|(x-)?javascript|xml.*?|ecmascript|graphql|x-www-form-urlencoded)|image\/svg(\+xml)?|application\/.*?(\+json|\+xml))(;\s*charset=.*)?$/;

async function urlPredicate(state: State, page: any, expected: any, options: any): Promise<MatcherResult> {
  const name = 'toHaveURL', timeout = options?.timeout ?? state.timeout, base = page.context()._options.baseURL;
  let last: string | undefined;
  try {
    await page.mainFrame().waitForURL((url: any) => {
      last = url.toString();
      return !state.isNot === (options?.ignoreCase ? urlMatches(base?.toLocaleLowerCase(), last!.toLocaleLowerCase(), expected) : urlMatches(base, last!, expected));
    }, { timeout });
    return { name, pass: !state.isNot, message: () => '' };
  } catch { /* its time is over, or the page is gone: both are "not reached" */ }
  return {
    name, pass: state.isNot, actual: last, timeout,
    message: () => matcherMessage({ isNot: state.isNot, promise: state.promise, name, expectation: 'expected', timeout, timedOut: true, expected: `Expected: predicate to ${state.isNot ? 'fail' : 'succeed'}`, received: `Received: ${printReceived(last || '')}` }),
  };
}

// ---------------------------------------------------------------------------------------------------------- polling

export function matcherDeadline(testInfo: any, timeout: number): { deadline: number; timeoutMessage: string } {
  return testInfo ? testInfo._deadlineForMatcher(timeout) : { deadline: timeout ? performance.now() + timeout : 0, timeoutMessage: `Timeout ${timeout}ms exceeded while waiting on the predicate` };
}
export const timedOutMessage = (error: any, timeoutMessage: string): string => (error ? `${error.message}\n\nCall Log:\n- ${timeoutMessage}` : timeoutMessage);
/** Tries until it needn't go on, the time is over, or another test runs. */
export async function poll(testInfo: any, attempt: () => Promise<{ again: boolean; result?: any }>, deadline: number, intervals: number[] = [100, 250, 500, 1000]): Promise<{ timedOut: boolean; result?: any }> {
  let last: any;
  for (let i = 0; !deadline || performance.now() < deadline; i++) {
    if (testInfo && currentTestInfo() !== testInfo) return { timedOut: false };
    let timer: any;
    const over = new Promise<undefined>(resolve => { if (deadline) timer = setTimeout(resolve, Math.min(deadline - performance.now(), 2147483647)); });
    const answer = await Promise.race([Promise.resolve().then(attempt), over]).finally(() => clearTimeout(timer));
    if (!answer) break;
    last = answer.result;
    if (!answer.again) return { timedOut: false, result: last };
    const interval = intervals[Math.min(i, intervals.length - 1)] ?? 1000;
    if (deadline && deadline <= performance.now() + interval) break;
    await new Promise(resolve => setTimeout(resolve, interval));
  }
  return { timedOut: true, result: last };
}
