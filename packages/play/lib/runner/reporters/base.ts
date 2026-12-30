/** What reporters for a terminal share: how a test, an error, a summary are written. The text is that of Playwright's reporters/base.js. (See NOTICE.) */
import { bold, dim, gray, green, red, stripAnsi, yellow, colors } from '../../client/colors.ts';
import { framesOf } from '../../client/stack.ts';
import type { Location } from '../../client/stack.ts';
import * as path from '../../node/path.ts';
import type { Suite, TestCase } from '../../test/suite.ts';
import type { TestError } from '../../test/util.ts';

const N = globalThis.__blinkrun;

export const out = (text: any) => N.process.write(1, text), err = (text: any) => N.process.write(2, text);
export const line = (text = '') => out(text + '\n');

/** The terminal as it is, or as PLAYWRIGHT_FORCE_TTY says. */
export const screen = { tty: false, width: 0, height: 0 };
export function readScreen() {
  const { env, stdout } = globalThis.process, force = env.PLAYWRIGHT_FORCE_TTY;
  screen.tty = stdout.isTTY;
  screen.width = stdout.columns ?? 0;
  screen.height = stdout.rows ?? 0;
  if (force === 'false' || force === '0') { screen.tty = false; screen.width = screen.height = 0; } else if (force) {
    const given = /^(\d+)(?:x(\d+))?$/.exec(force);
    screen.tty = true;
    screen.width = given && force !== '1' ? +given[1] : screen.width || 100;
    screen.height = given?.[2] ? +given[2] : screen.height || 40;
  }
  const off = (value: any) => value === '0' || value === 'false';
  colors.enabled = off(env.DEBUG_COLORS) || off(env.FORCE_COLOR) ? false : !!(env.DEBUG_COLORS || env.FORCE_COLOR) || screen.tty;
}

export function duration(ms: number): string {
  if (!isFinite(ms)) return '-';
  if (!ms) return '0ms';
  if (ms < 1000) return ms.toFixed(0) + 'ms';
  if (ms < 60e3) return (ms / 1e3).toFixed(1) + 's';
  if (ms < 3600e3) return (ms / 60e3).toFixed(1) + 'm';
  return ms < 86400e3 ? (ms / 3600e3).toFixed(1) + 'h' : (ms / 86400e3).toFixed(1) + 'd';
}
export const envFlag = (name: string, value: any): boolean => { const given = globalThis.process.env[name]; return given ? given !== 'false' && given !== '0' : !!value; };
export const indent = (text: string, by: string): string => text.replace(/^(?=.+$)/gm, by);
export const separator = (text = ''): string => { if (text) text += ' '; return text + dim('\u2500'.repeat(Math.max(0, Math.min(100, screen.width || 100) - stripAnsi(text).length))); };

const isWide = (c: number) => c >= 0x1100 && (c <= 0x115f || (c >= 0x2e80 && c <= 0x303e) || (c >= 0x3041 && c <= 0xa4cf) || (c >= 0xac00 && c <= 0xd7a3) || (c >= 0xf900 && c <= 0xfaff) || (c >= 0xfe30 && c <= 0xfe6f) || (c >= 0xff00 && c <= 0xff60) || (c >= 0xffe0 && c <= 0xffe6) || (c >= 0x1f300 && c <= 0x1f64f) || (c >= 0x1f900 && c <= 0x1f9ff) || (c >= 0x20000 && c <= 0x3fffd));
const simple = /^[\x20-\x7e]*$/;
const segments = (text: string): string[] => (simple.test(text) ? [...text] : [...new Intl.Segmenter(undefined, { granularity: 'grapheme' }).segment(text)].map(each => each.segment));
const widthOf = (text: string): number => (simple.test(text) ? text.length : segments(text).reduce((sum, each) => sum + (isWide(each.codePointAt(0)!) ? 2 : 1), 0));
function endOfWidth(text: string, width: number): string {
  const parts = segments(text);
  let i = parts.length;
  while (i && (width -= widthOf(parts[i - 1])) >= 0) i--;
  return parts.slice(i).join('');
}
/** The end of a line matters most: its beginning goes. */
export function fit(text: string, prefix = ''): string {
  if (!screen.width) return text;
  let width = screen.width - stripAnsi(prefix).length;
  if (widthOf(text) <= width) return text;
  const parts = text.split(/(\x1b\[[0-9;]*m)/), taken: string[] = [];
  for (let i = parts.length - 1; i >= 0; i--) {
    if (i % 2) { taken.push(parts[i]); continue; }
    let part = endOfWidth(parts[i], width);
    if (part.length < parts[i].length && parts[i]) part = '\u2026' + endOfWidth(parts[i], width - 1);
    taken.push(part);
    width -= widthOf(part);
  }
  return taken.reverse().join('');
}

// ---- errors
export function splitStack(stack: string): { message: string; lines: string[]; location?: Location } {
  const all = stack.split('\n');
  let first = all.findIndex(each => each.startsWith('    at '));
  if (first < 0) first = all.length;
  const lines = all.slice(first), frame = framesOf({ stack: lines.join('\n') }).find(each => !each.file.includes('/node_modules/'));
  return { message: all.slice(0, first).join('\n'), lines, location: frame && { file: frame.file, column: frame.column, line: frame.line } };
}
export function formatError(error: TestError): { message: string; location?: Location } {
  const message = error.message || error.value || '';
  if (!error.stack && !error.location) return { message };
  const parsed = error.stack ? splitStack(error.stack) : undefined, tokens = [parsed?.message || message];
  if (error.snippet) tokens.push('', colors.enabled ? error.snippet : stripAnsi(error.snippet));
  if (parsed?.lines.length) tokens.push(dim(parsed.lines.join('\n')));
  if (error.cause) tokens.push(dim('[cause]: ') + formatError(error.cause).message);
  return { location: error.location ?? parsed?.location, message: tokens.join('\n') };
}
export function resultErrors(test: TestCase, result: any, by: string): { message: string; location?: Location }[] {
  const errors: { message: string; location?: Location }[] = [];
  if (result.status === 'passed' && test.expectedStatus === 'failed') errors.push({ message: indent(red('Expected to fail, but passed.'), by) });
  if (result.status === 'interrupted') errors.push({ message: indent(red('Test was interrupted.'), by) });
  for (const error of result.errors) { const { message, location } = formatError(error); errors.push({ message: indent(message, by), location }); }
  return errors;
}

// ---- tests
export interface TitleOptions { includeTestId?: boolean }
export const stepSuffix = (step?: any): string => (step ? step.titlePath() : []).map((title: string) => ' \u203A ' + title.split('\n')[0]).join('');
/** Files are named from where we are, or for reports from the root of the tests. */
export function testTitle(config: any, test: TestCase, step?: any, options: TitleOptions = {}, fromRoot = false): string {
  const [, project, , ...titles] = test.titlePath(), { file, line, column } = test.location, id = options.includeTestId;
  const text = `${id ? `[id=${test.id}] ` : ''}${project ? `[${id ? 'project=' : ''}${project}] \u203A ` : ''}${path.relative(fromRoot ? config.rootDir : N.process.cwd(), file)}:${line}:${column} \u203A ${titles.join(' \u203A ')}`;
  const tags = test.tags.filter(tag => !text.includes(tag) && !config.tags.includes(tag));
  return `${text}${stepSuffix(step)}${tags.length ? ' ' + tags.join(' ') : ''}`;
}
export function testHeader(config: any, test: TestCase, by = '', index = 0, asError = false, options: TitleOptions = {}, fromRoot = false): string {
  let header = `${by}${index ? index + ') ' : ''}${testTitle(config, test, undefined, options, fromRoot)}`;
  if (asError) {
    // The steps that failed, when all tries failed in the same.
    const paths = new Set<string>();
    for (const result of test.results) {
      if (!result.errors.length) continue;
      let at = '', steps = result.steps;
      for (;;) {
        const failed: any[] = steps.filter((step: any) => step.error);
        if (failed.length !== 1 || failed[0].category !== 'test.step') break;
        at += ' \u203A ' + failed[0].title;
        steps = failed[0].steps;
      }
      paths.add(at);
    }
    if (paths.size === 1) header += [...paths][0];
  }
  return separator(header);
}
/** Pictures of one comparison belong together. */
const packageRunner = () => { const agent = globalThis.process.env.npm_config_user_agent ?? ''; return agent.includes('yarn') ? 'yarn' : agent.includes('pnpm') ? 'pnpm exec' : 'npx'; };
export function groupAttachments(attachments: any[]): any[] {
  const all: any[] = [], groups = new Map<string, any>();
  for (const attachment of attachments) {
    const given = attachment.path && /^(.*)-(expected|actual|diff|previous)(\.[^.]+)?$/.exec(attachment.name);
    if (!given) { all.push(attachment); continue; }
    let group = groups.get(given[1]);
    if (!group) { groups.set(given[1], (group = { ...attachment, name: given[1] })); all.push(group); }
    group[given[2]] = attachment;
  }
  return all;
}
export const retryLines = (result: any): string[] => (result.retry ? ['', gray(separator(`    Retry #${result.retry}`))] : []);
export function formatFailure(config: any, test: TestCase, index = 0, options: TitleOptions = {}, fromRoot = false): string {
  const lines: string[] = [], relative = (file: string) => path.relative(fromRoot ? config.rootDir : N.process.cwd(), file);
  for (const result of test.results) {
    const errors = resultErrors(test, result, '    ');
    if (!errors.length) continue;
    if (!lines.length) lines.push(red(testHeader(config, test, '  ', index, true, options, fromRoot)));
    lines.push(...retryLines(result), ...errors.map(error => '\n' + error.message));
    groupAttachments(result.attachments).forEach((attachment, i) => {
      const { name, contentType, path: file, body } = attachment;
      if (name === 'error-context' && file) { lines.push('', dim(`    Error Context: ${relative(file)}`)); return; }
      if (name.startsWith('_') || (!file && !contentType.startsWith('text/'))) return;
      lines.push('', dim(separator(`    attachment #${i + 1}: ${bold(name)} (${contentType})`)));
      if (attachment.actual?.path) {
        for (const [title, part] of [['Expected: ', 'expected'], ['Received: ', 'actual'], ['Previous: ', 'previous'], ['Diff:     ', 'diff']]) if (attachment[part]?.path) lines.push(dim(`    ${title}${relative(attachment[part].path)}`));
      } else if (file) {
        const to = relative(file);
        lines.push(dim(`    ${to}`));
        // The viewer is Playwright's.
        if (name === 'trace') lines.push(dim('    Usage:'), '', dim(`        ${packageRunner()} playwright show-trace ${/\s/.test(to) ? `"${to}"` : to}`), '');
      }
      else if (body) {
        const text = body.toString();
        for (const each of (text.length > 300 ? text.slice(0, 300) + '...' : text).split('\n')) lines.push(dim(`    ${each}`));
      }
      lines.push(dim(separator('   ')));
    });
  }
  lines.push('');
  return lines.join('\n');
}

/** Where a report goes: the environment first, then its options; undefined: to the terminal. */
export function outputFile(reporter: string, options: any): string | undefined {
  const { env } = globalThis.process, name = reporter.toUpperCase(), fromEnv = env[`PLAYWRIGHT_${name}_OUTPUT_FILE`];
  if (fromEnv) return path.resolve(fromEnv);
  if (options.outputFile) return path.resolve(options.configDir, options.outputFile);
  const folder = env[`PLAYWRIGHT_${name}_OUTPUT_DIR`], file = env[`PLAYWRIGHT_${name}_OUTPUT_NAME`] ?? options.fileName;
  return file ? path.resolve(folder ? path.resolve(folder) : options.outputDir ? path.resolve(options.configDir, options.outputDir) : options.configDir, file) : undefined;
}

export class Terminal {
  config: any;
  suite!: Suite;
  total = 0;
  result: any;
  options: any;
  _errors: TestError[] = [];
  _files = new Map<string, { duration: number; workers: Set<number> }>();
  constructor(options: any = {}) { this.options = options; }
  version() { return 'v2'; }
  onConfigure(config: any) { this.config = config; }
  onBegin(suite: Suite) { this.suite = suite; this.total = suite.allTests().length; }
  onTestEnd(test: TestCase, result: any) {
    const project = test.titlePath()[1], file = (project ? `[${project}] \u203A ` : '') + path.relative(N.process.cwd(), test.location.file);
    let entry = this._files.get(file);
    if (!entry) this._files.set(file, (entry = { duration: 0, workers: new Set() }));
    entry.duration += result.duration;
    entry.workers.add(result.workerIndex);
  }
  onError(error: TestError) { this._errors.push(error); }
  async onEnd(result: any) { this.result = result; }
  title(test: TestCase, step?: any) { return testTitle(this.config, test, step, this.options); }
  startingMessage(): string {
    if (!this.total) return '';
    const { metadata, workers, shard } = this.config, jobs = metadata.actualWorkers ?? workers;
    return '\n' + dim('Running ') + this.total + dim(` test${this.total !== 1 ? 's' : ''} using `) + jobs + dim(` worker${jobs !== 1 ? 's' : ''}${shard ? `, shard ${shard.current} of ${shard.total}` : ''}`);
  }
  slowFiles(): [string, number][] {
    const { reportSlowTests: slow } = this.config;
    if (!slow) return [];
    return [...this._files].filter(([, entry]) => entry.workers.size === 1).map(([file, entry]): [string, number] => [file, entry.duration]).sort((a, b) => b[1] - a[1]).slice(0, slow.max || undefined).filter(([, ms]) => ms > slow.threshold);
  }
  willRetry(test: TestCase) { return test.outcome() === 'unexpected' && test.results.length <= test.retries; }
  summary() {
    let didNotRun = 0, skipped = 0, expected = 0;
    const interrupted: TestCase[] = [], shown: TestCase[] = [], unexpected: TestCase[] = [], flaky: TestCase[] = [];
    this.suite.forEachTest(test => {
      const outcome = test.outcome();
      if (outcome === 'expected') expected++;
      else if (outcome === 'unexpected') unexpected.push(test);
      else if (outcome === 'flaky') flaky.push(test);
      else if (test.results.some(result => result.status === 'interrupted')) { if (test.results.some(result => result.error)) shown.push(test); interrupted.push(test); } else if (!test.results.length || test.expectedStatus !== 'skipped') didNotRun++;
      else skipped++;
    });
    const lines: string[] = [], errors = this._errors.length;
    for (const [tests, what, color] of [[unexpected, 'failed', red], [interrupted, 'interrupted', yellow], [flaky, 'flaky', yellow]] as const) {
      if (!tests.length) continue;
      lines.push(color(`  ${tests.length} ${what}`));
      for (const test of tests) lines.push(color(testHeader(this.config, test, '    ', 0, false, this.options)));
    }
    if (skipped) lines.push(yellow(`  ${skipped} skipped`));
    if (didNotRun) lines.push(yellow(`  ${didNotRun} did not run`));
    if (expected) lines.push(green(`  ${expected} passed`) + dim(` (${duration(this.result.duration)})`));
    if (errors && expected + unexpected.length + interrupted.length + flaky.length) lines.push(red(`  ${errors === 1 ? '1 error was not a part of any test' : `${errors} errors were not a part of any test`}, see above for details`));
    return { failures: [...unexpected, ...flaky, ...shown], text: lines.join('\n') };
  }
  epilogue(full: boolean) {
    const { failures, text } = this.summary(), slow = this.slowFiles();
    if (full && failures.length && !this.options.omitFailures) { line(); failures.forEach((test, i) => line(formatFailure(this.config, test, i + 1, this.options))); }
    for (const [file, ms] of slow) line(yellow('  Slow test file: ') + file + yellow(` (${duration(ms)})`));
    if (slow.length) line(yellow('  Consider running tests from slow files in parallel. See: https://playwright.dev/docs/test-parallel'));
    if (text.trim()) line(text);
  }
}
