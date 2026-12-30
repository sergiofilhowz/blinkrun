/** What is compared with files: pictures, texts and accessibility trees. (Messages and file names as Playwright's: Apache-2.0,
 *  © Microsoft Corporation; see NOTICE.) */
import { Buffer } from '../node/buffer.ts';
import * as fs from '../node/fs.ts';
import path from '../node/path.ts';
import process from '../node/process.ts';
import { api, isString } from '../client/api.ts';
import { dim, green, red } from '../client/colors.ts';
import { callLogLines } from '../client/errors.ts';
import { mimeOf } from '../client/strings.ts';
import { currentTestInfo } from '../test/globals.ts';
import { DELETE, EQUAL, INSERT, linesRaw } from './diff.ts';
import { receivedWithMark } from './jest.ts';
import type { MatcherResult, State } from './jest.ts';
import { printDiffOrStringify, printExpected } from './utils.ts';
import { ask, expectTypes, matcherMessage } from './web.ts';

const N = globalThis.__blinkrun;

interface Comparison { errorMessage: string; diff?: any }
const indent = (text: string, by: string): string => text.replace(/^(?=.+$)/gm, by);
export function withSuffix(file: string, suffix: string): string { const extension = path.extname(file); return file.slice(0, file.length - extension.length) + suffix + extension; }
function write(file: string, content: any) { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, content); }

function compareTexts(actual: any, stored: any): Comparison | null {
  if (typeof actual !== 'string') return { errorMessage: 'Actual result should be a string' };
  const expected = stored.toString('utf8');
  if (expected === actual) return null;
  const lines = (text: string) => (text.endsWith('\n') ? text : text + '\n').split('\n').slice(0, -1);
  return { errorMessage: patch(lines(expected), lines(actual)) };
}
/** As a patch with five lines around each change. */
function patch(a: string[], b: string[]): string {
  const around = 5, diffs = linesRaw(a, b), result: string[] = [];
  let hunk: string[] = [], from: [number, number] | null = null, counts = [0, 0], line = [1, 1];
  const close = () => {
    if (from) result.push(dim(`@@ -${from[0] - (counts[0] ? 0 : 1)},${counts[0]} +${from[1] - (counts[1] ? 0 : 1)},${counts[1]} @@`), ...hunk);
    hunk = []; from = null; counts = [0, 0];
  };
  const add = (kind: number, text: string) => { hunk.push(kind === DELETE ? green('-' + text) : kind === INSERT ? red('+' + text) : ' ' + text); if (kind !== INSERT) counts[0]++; if (kind !== DELETE) counts[1]++; };
  for (let i = 0; i < diffs.length;) {
    let end = i;
    while (end < diffs.length && diffs[end][0] === EQUAL) end++;
    const equal = diffs.slice(i, end).map(diff => diff[1]);
    const last = end === diffs.length;
    if (from && (equal.length > around * 2 || last)) { for (const text of equal.slice(0, around)) add(EQUAL, text); close(); } else if (from) for (const text of equal) add(EQUAL, text);
    line = [line[0] + equal.length, line[1] + equal.length];
    if (last) break;
    if (!from) { const before = equal.slice(-around); from = [line[0] - before.length, line[1] - before.length]; for (const text of before) add(EQUAL, text); }
    for (i = end; i < diffs.length && diffs[i][0] !== EQUAL; i++) { add(diffs[i][0], diffs[i][1]); line[diffs[i][0] === DELETE ? 0 : 1]++; }
  }
  close();
  return [...result, ''].join('\n');
}
function compareBytes(actual: any, stored: any): Comparison | null {
  if (typeof actual === 'string') return compareTexts(actual, stored);
  if (!Buffer.isBuffer(actual)) return { errorMessage: 'Actual result should be a Buffer or a string.' };
  return Buffer.compare(actual, stored) ? { errorMessage: 'Buffers differ' } : null;
}
function comparePictures(type: string, actual: any, stored: any, options: any): Comparison | null {
  if (!Buffer.isBuffer(actual)) return { errorMessage: 'Actual result should be a Buffer.' };
  const magic = type === 'image/png' ? [137, 80, 78, 71, 13, 10, 26, 10] : [255, 216];
  if (magic.some((byte, i) => stored[i] !== byte)) throw new Error(`Could not decode expected image as ${type === 'image/png' ? 'PNG' : 'JPEG'}.`);
  return N.compareImages(actual, stored, { threshold: options.threshold, maxDiffPixels: options.maxDiffPixels, maxDiffPixelRatio: options.maxDiffPixelRatio, comparator: options.comparator });
}
const compare = (type: string, actual: any, stored: any, options: any): Comparison | null => (type === 'image/png' || type === 'image/jpeg' ? comparePictures(type, actual, stored, options) : type === 'text/plain' ? compareTexts(actual, stored) : compareBytes(actual, stored));

/** The files of one snapshot, and what to say and write in each case. */
class Snapshot {
  name: string;
  matcher: string;
  options: any;
  expectedPath: string;
  attachmentName: string;
  outputPath: string;
  type: string;
  update: string;
  testInfo: any;
  step: any;
  constructor(state: State, testInfo: any, matcher: string, extension: string | undefined, settings: any, nameOrOptions: any, options: any) {
    let name = nameOrOptions;
    if (Array.isArray(nameOrOptions) || typeof nameOrOptions === 'string') options = { ...options }; else ({ name, ...options } = nameOrOptions);
    this.name = Array.isArray(name) ? name.join(path.sep) : name || '';
    const paths = testInfo._resolveSnapshotPaths(matcher === 'toHaveScreenshot' ? 'screenshot' : 'snapshot', name, 'updateSnapshotIndex', extension);
    this.expectedPath = paths.absoluteSnapshotPath;
    this.attachmentName = paths.relativeOutputPath;
    this.outputPath = testInfo._getOutputPath(paths.relativeOutputPath);
    // These belong to one call: a configuration can't give them.
    const { clip, fullPage, mask, maskColor, omitBackground, timeout, ...shared } = settings;
    this.options = { ...shared, ...options };
    if (this.options._comparator) { this.options.comparator = this.options._comparator; delete this.options._comparator; }
    const { maxDiffPixels, maxDiffPixelRatio } = this.options;
    if (maxDiffPixels !== undefined && maxDiffPixels < 0) throw new Error('`maxDiffPixels` option value must be non-negative integer');
    if (maxDiffPixelRatio !== undefined && (maxDiffPixelRatio < 0 || maxDiffPixelRatio > 1)) throw new Error('`maxDiffPixelRatio` option value must be between 0 and 1');
    this.matcher = matcher;
    this.testInfo = testInfo;
    this.update = testInfo.config.updateSnapshots;
    this.type = mimeOf(path.basename(this.expectedPath)) ?? 'application/octet-stream';
    this.step = state._stepInfo;
  }
  file(suffix: string) { return withSuffix(this.outputPath, suffix); }
  attach(suffix: string, file: string) { this.step?._attachToStep({ name: withSuffix(this.attachmentName, suffix), contentType: this.type, path: file }); }
  result(message: string, pass: boolean, log?: string[]): MatcherResult {
    const result: any = { name: this.matcher, expected: this.expectedPath, actual: this.file('-actual'), diff: this.file('-diff'), pass, message: () => message };
    if (log) result.log = log;
    return result;
  }
  missingNegated() { return this.result(`A snapshot doesn't exist at ${this.expectedPath}${this.update === 'none' ? '.' : ', matchers using ".not" won\'t write them automatically.'}`, true); }
  negated(same: boolean) { return same ? this.result([red(`${this.type.startsWith('image/') ? 'Screenshot' : 'Snapshot'} comparison failed:`), '', indent('Expected result should be different from the actual one.', '  ')].join('\n'), true) : this.result('', false); }
  missing(actual: any) {
    const writes = this.update !== 'none';
    if (writes) write(this.expectedPath, actual);
    this.attach('-expected', this.expectedPath);
    write(this.file('-actual'), actual);
    this.attach('-actual', this.file('-actual'));
    const message = `A snapshot doesn't exist at ${this.expectedPath}${writes ? ', writing actual.' : '.'}`;
    if (this.update === 'all' || this.update === 'changed') { console.log(message); return this.result(message, true); }
    if (this.update !== 'missing') return this.result(message, false);
    this.testInfo._hasNonRetriableError = true;
    this.testInfo._failWithError(new Error(message));
    return this.result('', true);
  }
  updated(actual: any, said: string, alsoActual = false) {
    write(this.expectedPath, actual);
    if (alsoActual) write(this.file('-actual'), actual);
    console.log(this.expectedPath + said);
    return this.result(`${this.expectedPath} running with --update-snapshots, writing actual.`, true);
  }
  different(header: string, errorMessage: string, files: { expected?: any; previous?: any; actual?: any; diff?: any }, log?: string[]) {
    const lines = [header + indent(errorMessage, '  ')];
    if (this.name) lines.push('', `  Snapshot: ${this.name}`);
    for (const kind of ['expected', 'previous', 'actual', 'diff'] as const) {
      if (files[kind] === undefined) continue;
      write(this.file('-' + kind), files[kind]);
      this.attach('-' + kind, kind === 'expected' ? this.expectedPath : this.file('-' + kind));
    }
    lines.push(log?.length ? (log.some(line => line) ? `\nCall log:\n${dim(log.join('\n'))}\n` : '') : '');
    return this.result(lines.join('\n'), false, log);
  }
}
function during(name: string): any {
  const testInfo = currentTestInfo();
  if (!testInfo) throw new Error(`${name}() must be called during the test`);
  return testInfo;
}
const startsWith = (file: any, magic: number[]) => magic.every((byte, i) => file[i] === byte);
const extensionOf = (value: any): string => (typeof value === 'string' ? '.txt' : startsWith(value, [137, 80, 78, 71, 13, 10, 26, 10]) ? '.png' : startsWith(value, [255, 216, 255]) ? '.jpg' : '.dat');

export function toMatchSnapshot(this: State, received: any, nameOrOptions: any = {}, options: any = {}): MatcherResult {
  const testInfo = during('toMatchSnapshot');
  if (received instanceof Promise) throw new Error('An unresolved Promise was passed to toMatchSnapshot(), make sure to resolve it by adding await to it.');
  if (testInfo._projectInternal.ignoreSnapshots) return { pass: !this.isNot, message: () => '', name: 'toMatchSnapshot', expected: nameOrOptions };
  const snapshot = new Snapshot(this, testInfo, 'toMatchSnapshot', extensionOf(received), testInfo._projectInternal.expect?.toMatchSnapshot || {}, nameOrOptions, options);
  const stored = fs.existsSync(snapshot.expectedPath) ? fs.readFileSync(snapshot.expectedPath) : null;
  if (stored === null) return this.isNot ? snapshot.missingNegated() : snapshot.missing(received);
  if (!this.isNot && snapshot.update === 'all') return compareBytes(received, stored) ? snapshot.updated(received, ' is not the same, writing actual.') : snapshot.result('', true);
  const difference = compare(snapshot.type, received, stored, snapshot.options);
  if (this.isNot) return snapshot.negated(!difference);
  if (!difference) return snapshot.result('', true);
  if (snapshot.update === 'changed') return snapshot.updated(received, ' does not match, writing actual.');
  const header = matcherMessage({ promise: this.promise, isNot: this.isNot, name: 'toMatchSnapshot', receiver: isString(received) ? 'string' : 'Buffer', expectation: 'expected' });
  return snapshot.different(header, difference.errorMessage, { expected: stored, actual: received, diff: difference.diff });
}

export async function toHaveScreenshot(this: State, target: any, nameOrOptions: any = {}, options: any = {}): Promise<MatcherResult> {
  const name = 'toHaveScreenshot', testInfo = during(name);
  if (testInfo._projectInternal.ignoreSnapshots) return { pass: !this.isNot, message: () => '', name, expected: nameOrOptions };
  expectTypes(target, ['Page', 'Locator'], name);
  const locator = target._selector === undefined ? undefined : target, page = locator ? locator.page() : target;
  const snapshot = new Snapshot(this, testInfo, name, undefined, testInfo._projectInternal.expect?.toHaveScreenshot || {}, nameOrOptions, options), o = snapshot.options;
  if (!snapshot.expectedPath.toLowerCase().endsWith('.png')) throw new Error(`Screenshot name "${path.basename(snapshot.expectedPath)}" must have '.png' extension`);
  const timeout = o.timeout ?? this.timeout, step = this._step, title = step?.shortTitle ?? 'Expect "toHaveScreenshot"';
  const styles = o.stylePath ? (Array.isArray(o.stylePath) ? o.stylePath : [o.stylePath]) : [];
  const shoot = async (expected?: any) => {
    const result = await api(step?.apiName ?? 'page._expectScreenshot', title, () => N.expectScreenshot(page._id, {
      locator: locator && { frame: locator._frame._id, selector: locator._selector }, animations: o.animations ?? 'disabled', caret: o.caret ?? 'hide', clip: o.clip, fullPage: o.fullPage,
      mask: o.mask?.map((each: any) => ({ frame: each._frame._id, selector: each._selector })), maskColor: o.maskColor, omitBackground: o.omitBackground, scale: o.scale ?? 'css',
      style: styles.map((file: string) => fs.readFileSync(file, 'utf8').trim()).join('\n').trim() || undefined,
      isNot: !!this.isNot, timeout, comparator: o.comparator, maxDiffPixels: o.maxDiffPixels, maxDiffPixelRatio: o.maxDiffPixelRatio, threshold: o.threshold, expected,
    }), undefined, 'internal');
    return result.errorMessage ? { ...result, log: callLogLines([title + (timeout ? ` with timeout ${timeout}ms` : ''), ...result.log ?? []]) } : result;
  };
  const header = (timedOut?: boolean) => matcherMessage({ promise: this.promise, isNot: this.isNot, name, locator: locator?.toString(), expectation: 'expected', timeout, timedOut });
  const stored = fs.existsSync(snapshot.expectedPath) ? fs.readFileSync(snapshot.expectedPath) : null;
  if (this.isNot) return stored === null ? snapshot.missingNegated() : snapshot.negated(!!(await shoot(stored)).errorMessage);
  if (stored === null) {
    if (snapshot.update === 'none') return snapshot.result(`A snapshot doesn't exist at ${snapshot.expectedPath}.`, false);
    const { actual, previous, diff, errorMessage, log, timedOut } = await shoot();
    return errorMessage ? snapshot.different(header(timedOut), errorMessage, { previous, actual, diff }, log) : snapshot.missing(actual);
  }
  const expected = snapshot.update === 'all' ? undefined : stored, { actual, previous, diff, errorMessage, log, timedOut } = await shoot(expected);
  const regenerated = ' is re-generated, writing actual.';
  if (!errorMessage) return snapshot.update === 'all' && actual && compareBytes(Buffer.from(actual), stored) ? snapshot.updated(actual, regenerated, true) : snapshot.result('', true);
  const updates = snapshot.update === 'changed' || snapshot.update === 'all';
  if (updates && actual) return snapshot.updated(actual, regenerated, true);
  return snapshot.different(header(timedOut) + (updates ? '  Failed to re-generate expected.\n' : ''), errorMessage, { expected, previous, actual, diff }, log);
}

/** Without its indentation and empty lines, so that it can stand in a template string. */
function unshift(text: string): string {
  const lines = text.split('\n').filter(line => line.trim()), depth = Math.min(100, ...lines.map(line => /^\s*/.exec(line)![0].length));
  return lines.map(line => line.slice(depth)).join('\n');
}
/** What an empty snapshot is looked for as: no element has this role. */
const NOTHING = '- none "Generating new baseline"';
export async function toMatchAriaSnapshot(this: State, locator: any, given: any, options: any = {}): Promise<MatcherResult> {
  const name = 'toMatchAriaSnapshot', testInfo = during(name), isNot = this.isNot;
  if (testInfo._projectInternal.ignoreSnapshots) return { pass: !isNot, message: () => '', name, expected: '' };
  const update = testInfo.config.updateSnapshots;
  let expected: string, timeout = this.timeout, file: string | undefined;
  if (isString(given)) { expected = String(given); timeout = options.timeout ?? timeout; }
  else {
    const old = testInfo._resolveSnapshotPaths('aria', given?.name, 'dontUpdateSnapshotIndex', '.yml').absoluteSnapshotPath;
    file = testInfo._resolveSnapshotPaths('aria', given?.name, 'updateSnapshotIndex').absoluteSnapshotPath as string;
    if (!fs.existsSync(file) && fs.existsSync(old)) file = old as string;
    expected = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : '';
    timeout = given?.timeout ?? timeout;
  }
  const generate = update === 'missing' && !expected;
  if (generate) {
    if (isNot) return { pass: isNot, message: () => 'Matchers using ".not" can\'t generate new baselines', name };
    expected = NOTHING;
  }
  expected = unshift(expected);
  const { matches: pass, received, log, timedOut, errorMessage } = await ask(this, locator, 'to.match.aria', { expectedValue: expected || NOTHING, isNot: !!isNot, timeout });
  const message = () => matcherMessage({
    isNot, promise: this.promise, name, expectation: 'expected', locator: locator.toString(), timeout, timedOut, errorMessage, log,
    ...(errorMessage ? { expected: `Expected: ${isNot ? 'not ' : ''}${printExpected(expected)}` }
      : pass ? { expected: `Expected: not ${printExpected(expected)}`, received: `Received: ${receivedWithMark(received.raw, received.raw.indexOf(expected), expected.length)}` }
        : { diff: printDiffOrStringify(expected, received.raw, 'Expected', 'Received', false) }),
  });
  if (errorMessage) return { pass: isNot, message, name, expected };
  if (!isNot && (update === 'all' || (update === 'changed' && pass === isNot) || generate)) {
    const isMissing = update === 'missing', fail = (text: string) => { testInfo._hasNonRetriableError = true; testInfo._failWithError(new Error(text)); };
    if (file) {
      write(file, received.regex);
      const shown = path.relative(process.cwd(), file);
      if (isMissing) fail(`A snapshot doesn't exist at ${shown}, writing actual.`); else console.log(`A snapshot is generated at ${shown}.`);
      return { pass: true, message: () => '', name };
    }
    if (isMissing) fail('A snapshot is not provided, generating new baseline.');
    const text = received.regex.split('\n').map((line: string) => '{indent}  ' + line).join('\n').replace(/\\/g, '\\\\').replace(/`/g, '\\`').replace(/\$\{/g, '\\${');
    return { pass: false, message: () => '', name, suggestedRebaseline: `\`\n${text}\n{indent}\`` };
  }
  return { name, expected, message, pass, actual: received, log, timeout: timedOut ? timeout : undefined };
}
