/** `list`, `line`, `dot`, `github` and what `--list` prints. (See NOTICE.) */
import { cyan, dim, gray, green, red, stripAnsi, yellow } from '../../client/colors.ts';
import * as path from '../../node/path.ts';
import type { Suite, TestCase } from '../../test/suite.ts';
import { duration, envFlag, err, fit, formatError, formatFailure, line, out, resultErrors, retryLines, screen, stepSuffix, Terminal, testHeader } from './base.ts';

const N = globalThis.__blinkrun;

/** A line for each test; on a terminal it changes while the test runs. */
export class List extends Terminal {
  _row = 0;
  _column = 0;
  _tests = new Map<any, number>();
  _steps = new Map<any, number>();
  _numbers = new Map<any, string>();
  _stepNumbers = new Map<any, string>();
  _stepCounts = new Map<any, number>();
  /** The output of a test may have ended within a line. */
  _open = false;
  _printSteps: boolean;
  constructor(options: any) { super(options); this._printSteps = envFlag('PLAYWRIGHT_LIST_PRINT_STEPS', options?.printSteps); }
  onBegin(suite: Suite) {
    super.onBegin(suite);
    const text = this.startingMessage();
    if (text) { line(text); line(); }
  }
  onTestBegin(test: TestCase, result: any) {
    const number = this._number(result);
    if (!screen.tty) return;
    this._newLine();
    this._tests.set(test, this._row);
    this._append(dim(this.title(test)) + this._retry(result), this._prefix(number));
  }
  onStdOut(chunk: any) { this._pass(chunk, out); }
  onStdErr(chunk: any) { this._pass(chunk, err); }
  onStepBegin(test: TestCase, result: any, step: any) {
    if (step.category !== 'test.step' || !screen.tty) return;
    if (this._printSteps) {
      this._newLine();
      this._steps.set(step, this._row);
      this._append(test.title + dim(stepSuffix(step)), this._prefix(this._stepNumber(result, step)));
    } else this._change(this._tests, test, dim(this.title(test, step)) + this._retry(result), this._prefix(this._number(result)));
  }
  onStepEnd(test: TestCase, result: any, step: any) {
    if (step.category !== 'test.step') return;
    if (!this._printSteps) { if (screen.tty) this._change(this._tests, test, dim(this.title(test, step.parent)) + this._retry(result), this._prefix(this._number(result))); return; }
    const title = screen.tty ? test.title + dim(stepSuffix(step)) : this.title(test, step);
    this._change(this._steps, step, (step.error ? red(title) : title) + dim(` (${duration(step.duration)})`), this._prefix(this._stepNumber(result, step)));
  }
  onTestEnd(test: TestCase, result: any) {
    super.onTestEnd(test, result);
    const title = this.title(test), number = this._number(result), { status } = result;
    if (status === 'skipped') { this._change(this._tests, test, cyan(title) + this._retry(result), this._prefix(number, green('-'))); return; }
    const good = status === test.expectedStatus, mark = status === 'passed' ? '\u2713' : '\u2718';
    this._change(this._tests, test, (good ? title : red(title)) + this._retry(result) + dim(` (${duration(result.duration)})`), this._prefix(number, good ? green(mark) : red(mark)));
  }
  onError(error: any) {
    super.onError(error);
    this._newLine();
    const text = formatError(error).message + '\n';
    this._count(text);
    out(text);
  }
  async onEnd(result: any) { await super.onEnd(result); out('\n'); this.epilogue(true); }
  _number(result: any): string {
    let number = this._numbers.get(result);
    if (!number) this._numbers.set(result, (number = String(this._numbers.size + 1)));
    return number;
  }
  _stepNumber(result: any, step: any): string {
    let number = this._stepNumbers.get(step);
    if (!number) {
      const count = (this._stepCounts.get(result) ?? 0) + 1;
      this._stepCounts.set(result, count);
      this._stepNumbers.set(step, (number = `${this._number(result)}.${count}`));
    }
    return number;
  }
  _prefix(number: string, mark = '') { return `  ${mark}${' '.repeat(3 - stripAnsi(mark).length)}${dim(number.padStart(Math.ceil(Math.log10(this.total + 1))) + ' ')}`; }
  _retry(result: any) { return result.retry ? yellow(` (retry #${result.retry})`) : ''; }
  _newLine() { if (this._open) { this._open = false; out('\n'); this._row++; this._column = 0; } }
  _count(text: string) {
    this._open = !text.endsWith('\n');
    if (!screen.width) return;
    for (const c of text) if (c === '\n') { this._column = 0; this._row++; } else if (++this._column > screen.width) { this._column = 0; this._row++; }
  }
  _pass(chunk: any, write: (text: any) => void) { if (this.config.quiet) return; this._count(chunk.toString('utf-8')); write(chunk); }
  _append(text: string, prefix: string) { out(prefix + fit(text, prefix) + '\n'); this._row++; this._column = 0; }
  _change(rows: Map<any, number>, key: any, text: string, prefix: string) {
    const row = rows.get(key);
    if (row === undefined || !screen.tty || this._row - row >= screen.height) { this._newLine(); rows.set(key, this._row); this._append(text, prefix); return; }
    const up = this._row - row;
    out(`${up ? `\x1b[${up}A` : ''}\x1b[2K\x1b[0G${prefix + fit(text, prefix)}${up ? `\x1b[${up}E` : ''}`);
  }
}

const eraseLine = '\x1b[1A\x1b[2K';
/** One line that changes, and failures above it. */
export class Line extends Terminal {
  _current = 0;
  _failed = 0;
  _begun = false;
  _last?: TestCase;
  onBegin(suite: Suite) {
    super.onBegin(suite);
    const text = this.startingMessage();
    if (text) { line(text); line(); }
    this._begun = true;
  }
  onStdOut(chunk: any, test?: TestCase) { this._pass(chunk, out, test); }
  onStdErr(chunk: any, test?: TestCase) { this._pass(chunk, err, test); }
  _pass(chunk: any, write: (text: any) => void, test?: TestCase) {
    if (this.config.quiet) return;
    write(eraseLine);
    if (test && this._last !== test) { write(fit(dim(this.title(test))) + '\n'); this._last = test; }
    write(chunk);
    if (chunk[chunk.length - 1] !== '\n') line();
    line();
  }
  onTestBegin(test: TestCase, result: any) { this._current++; this._show(test, result); }
  onStepBegin(test: TestCase, result: any, step: any) { if (screen.tty && step.category === 'test.step') this._show(test, result, step); }
  onStepEnd(test: TestCase, result: any, step: any) { if (screen.tty && step.category === 'test.step') this._show(test, result, step.parent); }
  onTestEnd(test: TestCase, result: any) {
    super.onTestEnd(test, result);
    if (this.willRetry(test) || !(['flaky', 'unexpected'].includes(test.outcome()) || result.status === 'interrupted')) return;
    out(eraseLine);
    line(formatFailure(this.config, test, ++this._failed, this.options));
    line();
  }
  _show(test: TestCase, result: any, step?: any) {
    const prefix = `[${this._current}/${this.total}]${this.total < this._current ? ' (retries)' : ''} `;
    out(`${eraseLine}${prefix}${fit(this.title(test, step) + (result.retry ? yellow(` (retry #${result.retry})`) : ''), prefix)}\n`);
  }
  onError(error: any) {
    super.onError(error);
    if (this._begun) out(eraseLine);
    out(formatError(error).message + '\n');
    line();
  }
  async onEnd(result: any) { if (this._begun) out(eraseLine); await super.onEnd(result); this.epilogue(false); }
}

export class Dot extends Terminal {
  _count = 0;
  onBegin(suite: Suite) { super.onBegin(suite); line(this.startingMessage()); }
  onStdOut(chunk: any) { if (!this.config.quiet) out(chunk); }
  onStdErr(chunk: any) { if (!this.config.quiet) err(chunk); }
  onTestEnd(test: TestCase, result: any) {
    super.onTestEnd(test, result);
    if (this._count === 80) { out('\n'); this._count = 0; }
    this._count++;
    if (result.status === 'skipped') { out(yellow('\xb0')); return; }
    if (this.willRetry(test)) { out(gray('\xd7')); return; }
    const outcome = test.outcome();
    if (outcome === 'expected') out(green('\xb7'));
    else if (outcome === 'unexpected') out(red(result.status === 'timedOut' ? 'T' : 'F'));
    else if (outcome === 'flaky') out(yellow('\xb1'));
  }
  onError(error: any) { super.onError(error); line('\n' + formatError(error).message); this._count = 0; }
  async onEnd(result: any) { await super.onEnd(result); out('\n'); this.epilogue(true); }
}

/** Failures as annotations of a GitHub workflow. */
export class GitHub extends Terminal {
  printsToStdio() { return false; }
  _log(type: string, text: string, options: Record<string, any> = {}) { out(stripAnsi(`::${type} ${Object.entries(options).map(([key, value]) => `${key}=${value}`).join(',')}::${text.replace(/\n/g, '%0A')}\n`)); }
  onError(error: any) { this._log('error', formatError(error).message); }
  async onEnd(result: any) {
    await super.onEnd(result);
    const { failures, text } = this.summary(), relative = (file: string) => path.relative(globalThis.process.env.GITHUB_WORKSPACE ?? '', file);
    failures.forEach((test, i) => {
      const title = this.title(test), header = testHeader(this.config, test, '  ', i + 1, true);
      for (const each of test.results) for (const error of resultErrors(test, each, '    ')) {
        const options: any = { file: relative(error.location?.file || test.location.file), title };
        if (error.location) { options.line = error.location.line; options.col = error.location.column; }
        this._log('error', [header, ...retryLines(each), error.message].join('\n'), options);
      }
    });
    for (const [name, ms] of this.slowFiles()) { const file = relative(path.join(N.process.cwd(), name)); this._log('warning', `${file} took ${duration(ms)}`, { title: 'Slow Test', file }); }
    this._log('notice', text, { title: '\u{1f3ad} Playwright Run Summary' });
  }
}

/** `--list` */
export class Listing extends Terminal {
  onBegin(suite: Suite) {
    line('Listing tests:');
    const tests = suite.allTests(), files = new Set<string>(), id = this.options.includeTestId;
    for (const test of tests) {
      const [, project, , ...titles] = test.titlePath(), { file, line: row, column } = test.location;
      line(`  ${id ? `[id=${test.id}] ` : ''}${project ? `[${id ? 'project=' : ''}${project}] \u203A ` : ''}${path.relative(this.config.rootDir, file)}:${row}:${column} \u203A ${titles.join(' \u203A ')}`);
      files.add(file);
    }
    line(`Total: ${tests.length} ${tests.length === 1 ? 'test' : 'tests'} in ${files.size} ${files.size === 1 ? 'file' : 'files'}`);
  }
  onTestEnd() {}
  onError(error: any) { err('\n' + formatError(error).message + '\n'); }
  async onEnd() {}
}
