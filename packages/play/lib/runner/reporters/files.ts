/** `json` and `junit`, as Playwright writes them. (See NOTICE.) */
import { stripAnsi } from '../../client/colors.ts';
import * as path from '../../node/path.ts';
import type { Suite, TestCase } from '../../test/suite.ts';
import { exists, writeFile } from '../../test/util.ts';
import { envFlag, formatError, formatFailure, line, outputFile, splitStack } from './base.ts';

function write(file: string | undefined, text: string) { if (file) writeFile(file, text); else line(text); }

export class Json {
  _file?: string;
  _config: any;
  _suite!: Suite;
  _errors: any[] = [];
  constructor(options: any) { this._file = outputFile('json', options); }
  version() { return 'v2'; }
  printsToStdio() { return !this._file; }
  onConfigure(config: any) { this._config = config; }
  onBegin(suite: Suite) { this._suite = suite; }
  onError(error: any) { this._errors.push(error); }
  async onEnd(result: any) {
    const texts = (patterns: any) => (Array.isArray(patterns) ? patterns : [patterns]).map(String);
    const report: any = {
      config: {
        ...Object.fromEntries(Object.entries(this._config).filter(([name]) => name[0] !== '_')),
        projects: this._config.projects.map((p: any) => ({ outputDir: p.outputDir, repeatEach: p.repeatEach, retries: p.retries, metadata: p.metadata, id: p.__projectId, name: p.name, testDir: p.testDir, testIgnore: texts(p.testIgnore), testMatch: texts(p.testMatch), timeout: p.timeout })),
      },
      suites: this._merged(),
      errors: this._errors,
      stats: { startTime: result.startTime.toISOString(), duration: result.duration, expected: 0, skipped: 0, unexpected: 0, flaky: 0 },
    };
    this._suite.forEachTest(test => { report.stats[test.outcome()]++; });
    write(this._file, JSON.stringify(report, undefined, 2));
  }
  /** One suite for each file, whatever its projects. */
  _merged(): any[] {
    const files = new Map<string, any[]>();
    for (const project of this._suite.suites) for (const file of project.suites) {
      const suite = this._ofSuite(project.project(), file);
      if (!suite) continue;
      const of = files.get(file.location!.file);
      if (of) of.push(suite); else files.set(file.location!.file, [suite]);
    }
    return [...files.values()].map(suites => {
      const merged = { title: suites[0].title, file: suites[0].file, column: 0, line: 0, specs: [] };
      for (const suite of suites) this._merge(merged, suite);
      return merged;
    });
  }
  _merge(to: any, from: any) {
    const same = (a: any, b: any) => a.title === b.title && a.file === b.file && a.line === b.line && a.column === b.column;
    for (const suite of from.suites ?? []) { const known = to.suites?.find((each: any) => same(each, suite)); if (known) this._merge(known, suite); else (to.suites ??= []).push(suite); }
    for (const spec of from.specs ?? []) { const known = to.specs.find((each: any) => same(each, spec)); if (known) known.tests.push(...spec.tests); else to.specs.push(spec); }
  }
  _place(location: any) { return location ? { file: path.relative(this._config.rootDir, location.file), line: location.line, column: location.column } : { file: '', line: 0, column: 0 }; }
  _ofSuite(project: any, suite: Suite): any {
    if (!suite._hasTests()) return null;
    const suites = suite.suites.map(each => this._ofSuite(project, each)).filter(Boolean);
    return {
      title: suite.title, ...this._place(suite.location),
      specs: suite.tests.map(test => ({
        title: test.title, ok: test.ok(), tags: test.tags.map(tag => tag.slice(1)),
        tests: [{ timeout: test.timeout, annotations: test.annotations, expectedStatus: test.expectedStatus, projectId: project.__projectId, projectName: project.name, results: test.results.map(result => this._ofResult(result)), status: test.outcome() }],
        id: test.id, ...this._place(test.location),
      })),
      suites: suites.length ? suites : undefined,
    };
  }
  _ofResult(result: any) {
    const output = (chunk: any) => (typeof chunk === 'string' ? { text: chunk } : { buffer: chunk.toString('base64') });
    const stepsOf = (steps: any[]): any => { const own = steps.filter(step => step.category === 'test.step'); return own.length ? own.map(step => ({ title: step.title, duration: step.duration, error: step.error, steps: stepsOf(step.steps) })) : undefined; };
    return {
      workerIndex: result.workerIndex, parallelIndex: result.parallelIndex, status: result.status, duration: result.duration, error: result.error,
      errors: result.errors.map((error: any) => { const { location, message } = formatError(error); return { location, message }; }),
      stdout: result.stdout.map(output), stderr: result.stderr.map(output), retry: result.retry, steps: stepsOf(result.steps), startTime: result.startTime.toISOString(), annotations: result.annotations,
      attachments: result.attachments.map((a: any) => ({ name: a.name, contentType: a.contentType, path: a.path, body: a.body?.toString('base64') })),
      errorLocation: result.error?.stack ? splitStack(result.error.stack).location : undefined,
    };
  }
}

interface Element { name: string; attributes?: Record<string, any>; children?: Element[]; text?: string }
const entities: Record<string, string> = { '&': '&amp;', '"': '&quot;', "'": '&apos;', '<': '&lt;', '>': '&gt;' };
export class JUnit {
  _file?: string;
  _config: any;
  _suite!: Suite;
  _options: any;
  _begin = '';
  _strip: boolean;
  _withProject: boolean;
  _total = { tests: 0, failures: 0, skipped: 0 };
  constructor(options: any) {
    this._options = options;
    this._file = outputFile('junit', options);
    this._strip = envFlag('PLAYWRIGHT_JUNIT_STRIP_ANSI', options.stripANSIControlSequences);
    this._withProject = envFlag('PLAYWRIGHT_JUNIT_INCLUDE_PROJECT_IN_TEST_NAME', options.includeProjectInTestName);
  }
  version() { return 'v2'; }
  printsToStdio() { return !this._file; }
  onConfigure(config: any) { this._config = config; }
  onBegin(suite: Suite) { this._suite = suite; this._begin = new Date().toISOString(); }
  async onEnd(result: any) {
    const children = this._suite.suites.flatMap(project => project.suites.map(file => this._ofFile(project.title, file))), { env } = globalThis.process, lines: string[] = [];
    this._print({ name: 'testsuites', attributes: { id: env.PLAYWRIGHT_JUNIT_SUITE_ID || '', name: env.PLAYWRIGHT_JUNIT_SUITE_NAME || '', tests: this._total.tests, failures: this._total.failures, skipped: this._total.skipped, errors: 0, time: result.duration / 1000 }, children }, lines);
    write(this._file, lines.join('\n'));
  }
  _ofFile(project: string, suite: Suite): Element {
    const tests = suite.allTests(), children = tests.map(test => this._ofTest(suite.title, project && this._withProject ? `[${project}] ` : '', test));
    const skipped = tests.filter(test => test.outcome() === 'skipped').length, failures = tests.filter(test => !test.ok()).length;
    this._total.tests += tests.length;
    this._total.skipped += skipped;
    this._total.failures += failures;
    return { name: 'testsuite', attributes: { name: suite.title, timestamp: this._begin, hostname: project, tests: tests.length, failures, skipped, time: tests.reduce((sum, test) => sum + test.results.reduce((all, result) => all + result.duration, 0), 0) / 1000, errors: 0 }, children };
  }
  _ofTest(classname: string, prefix: string, test: TestCase): Element {
    const children: Element[] = [], { file, line: row, column } = test.location, out: string[] = [], err: string[] = [];
    const entry = { name: 'testcase', attributes: { name: prefix + test.titlePath().slice(3).join(' \u203A '), classname, time: test.results.reduce((sum, result) => sum + result.duration, 0) / 1000 }, children };
    if (test.annotations.length) children.push({ name: 'properties', children: test.annotations.map(({ type, description }) => ({ name: 'property', attributes: { name: type, value: description || '' } })) });
    if (test.outcome() === 'skipped') { children.push({ name: 'skipped' }); return entry; }
    if (!test.ok()) children.push({ name: 'failure', attributes: { message: `${path.basename(file)}:${row}:${column} ${test.title}`, type: 'FAILURE' }, text: stripAnsi(formatFailure(this._config, test, 0, {}, true)) });
    for (const result of test.results) {
      out.push(...result.stdout.map(String));
      err.push(...result.stderr.map(String));
      for (const attachment of result.attachments) {
        if (!attachment.path) continue;
        const shown = path.relative(this._file ? path.dirname(this._file) : this._options.configDir, attachment.path);
        if (exists(attachment.path)) out.push(`\n[[ATTACHMENT|${shown}]]\n`); else err.push(`\nWarning: attachment ${shown} is missing`);
      }
    }
    if (out.length) children.push({ name: 'system-out', text: out.join('') });
    if (err.length) children.push({ name: 'system-err', text: err.join('') });
    return entry;
  }
  _print({ name, attributes = {}, children = [], text }: Element, lines: string[]) {
    const clean = (value: string) => (this._strip ? stripAnsi(value) : value).replace(/[\u0000-\u0008\u000b-\u000c\u000e-\u001f\u007f-\u0084\u0086-\u009f]/g, '');
    lines.push(`<${name}${Object.entries(attributes).map(([key, value]) => ` ${key}="${clean(String(value).replace(/[&"'<>]/g, c => entities[c]))}"`).join('')}>`);
    for (const child of children) this._print(child, lines);
    if (text) lines.push(clean(`<![CDATA[${text.replace(/]]>/g, ']]&gt;')}]]>`));
    lines.push(`</${name}>`);
  }
}
