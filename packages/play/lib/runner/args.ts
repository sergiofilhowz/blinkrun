/** The command line, with Playwright's flags and texts. (See NOTICE.) */
import { builtInReporters } from '../test/config.ts';
import type { Overrides } from '../test/config.ts';
import * as path from '../node/path.ts';
import { exists } from '../test/util.ts';

type Kind = 'flag' | 'value' | 'optional' | 'list' | 'refused';
/** Name with its short form and value, help or why it isn't there, what may be given. */
const options: [string, Kind, string, string[]?][] = [
  ['--browser <browser>', 'value', 'Only "chromium"', ['chromium']],
  ['-c, --config <file>', 'value', 'Configuration file, or a test directory with optional "playwright.config.{m,c}?{js,ts}"'],
  ['--debug', 'refused', 'there is no window to debug in'],
  ['--fail-on-flaky-tests', 'flag', 'Fail if any test is flagged as flaky (default: false)'],
  ['--file-order <order>', 'value', 'With several workers: the files that took longest in earlier runs first, or as Playwright (default: "longest")', ['longest', 'playwright']],
  ['--forbid-only', 'flag', 'Fail if test.only is called (default: false)'],
  ['--fully-parallel', 'flag', 'Run all tests in parallel (default: false)'],
  ['--global-timeout <timeout>', 'value', 'Maximum time this test suite can run in milliseconds (default: unlimited)'],
  ['-g, --grep <grep>', 'value', 'Only run tests matching this regular expression (default: ".*")'],
  ['--grep-invert <grep>', 'value', 'Only run tests that do not match this regular expression'],
  ['--headed', 'refused', 'pages are drawn, but never on a screen'],
  ['--ignore-snapshots', 'flag', 'Ignore screenshot and snapshot expectations'],
  ['--last-failed', 'flag', 'Only re-run the failures'],
  ['--list', 'flag', 'Collect all the tests and report them, but do not run'],
  ['--max-failures <N>', 'value', 'Stop after the first N failures'],
  ['--no-deps', 'flag', 'Do not run project dependencies'],
  ['--output <dir>', 'value', 'Folder for output artifacts (default: "test-results")'],
  ['--only-changed [ref]', 'refused', 'name the files instead'],
  ['--pass-with-no-tests', 'flag', 'Makes test run succeed even if no tests were found'],
  ['--project <project-name...>', 'list', "Only run tests from the specified list of projects, supports '*' wildcard (default: run all projects)"],
  ['--proxy <prefix=target>', 'list', 'With --serve: requests below the prefix go to the target, without the prefix. For example /api=http://localhost:3000'],
  ['--quiet', 'flag', 'Suppress stdio'],
  ['--repeat-each <N>', 'value', 'Run each test N times (default: 1)'],
  ['--reporter <reporter>', 'value', 'Reporter to use, comma-separated, can be "list", "line", "dot", "json", "junit", "null", "github", "html" or a file (default: "list")'],
  ['--retries <retries>', 'value', 'Maximum retry count for flaky tests, zero for no retries (default: no retries)'],
  ['--serve <dir>', 'value', 'Serve this built app at the url of config.webServer, instead of running its command'],
  ['--shard <shard>', 'value', 'Shard tests and execute only the selected shard, specify in the form "current/all", 1-based, for example "3/5"'],
  ['--test-list <file>', 'refused', 'use --grep'],
  ['--test-list-invert <file>', 'refused', 'use --grep-invert'],
  ['--timeout <timeout>', 'value', 'Specify test timeout threshold in milliseconds, zero for unlimited (default: 30000)'],
  ['--trace <mode>', 'value', "Record a trace.zip of tests, for Playwright's viewer", ['on', 'off', 'on-first-retry', 'on-all-retries', 'retain-on-failure', 'retain-on-first-failure']],
  ['--tsconfig <path>', 'value', 'Path to a single tsconfig applicable to all imported files (default: look up tsconfig for each imported file separately)'],
  ['--ui', 'refused', 'there is no interactive mode'],
  ['--ui-host <host>', 'refused', 'there is no interactive mode'],
  ['--ui-port <port>', 'refused', 'there is no interactive mode'],
  ['-u, --update-snapshots [mode]', 'optional', 'Update snapshots with actual results. Running tests without the flag defaults to "missing"', ['all', 'changed', 'missing', 'none']],
  ['--update-source-method <method>', 'value', 'Chooses the way source is updated (default: "patch")', ['overwrite', '3way', 'patch']],
  ['--worker-memory <MB>', 'value', 'Memory that one worker may use, in megabytes, 0 for no limit (default: 2048)'],
  ['-j, --workers <workers>', 'value', 'Number of concurrent workers or percentage of logical CPU cores, use 1 to run in a single worker (default: three per CPU, at most 16)'],
  ['-x', 'flag', 'Stop after the first failure'],
];
export class UsageError extends Error {}

export interface Arguments { files: string[]; options: Record<string, any>; overrides: Overrides }

export const help = () => `Usage: blinkrun test [options] [test-filter...]

Runs a Playwright project: its configuration, its specs, its npm dependencies.
For an Android app's tests: blinkrun android --help
The library for specs in Kova: blinkrun kova-library [folder] writes it for the package here, or brings it to this version

Options:
${options.filter(([, kind]) => kind !== 'refused').map(([name, , text]) => `  ${name.padEnd(32)}${text}`).join('\n')}
  -h, --help                      display help for command

Arguments [test-filter...]:
  Pass arguments to filter test files. Each argument is treated as a regular expression. Matching is performed against the absolute file paths.`;

export function parseArguments(argv: string[]): Arguments {
  const files: string[] = [], given: Record<string, any> = {};
  const fail = (text: string): never => { throw new UsageError(`error: ${text}`); };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--') { files.push(...argv.slice(i + 1)); break; }
    if (arg[0] !== '-' || arg === '-') { files.push(arg); continue; }
    const equals = arg.startsWith('--') ? arg.indexOf('=') : -1, name = equals > 0 ? arg.slice(0, equals) : arg.startsWith('--') ? arg : arg.slice(0, 2);
    const option = options.find(([names]) => names.split(/[ ,]+/).includes(name));
    if (!option) fail(`unknown option '${name}'`);
    const [title, kind, text, choices] = option!, long = /--(\S+)/.exec(title)?.[1] ?? 'x', key = long.replace(/-(\w)/g, (_, c) => c.toUpperCase());
    if (kind === 'refused') fail(`option '${title}' is not there in Blinkrun: ${text}`);
    let value: any = equals > 0 ? arg.slice(equals + 1) : !arg.startsWith('--') && arg.length > 2 ? arg.slice(2) : undefined;
    if (kind === 'flag') { if (value !== undefined) fail(`unknown option '${arg}'`); given[key] = true; continue; }
    const next = () => i + 1 < argv.length && (argv[i + 1][0] !== '-' || argv[i + 1] === '-');
    if (kind === 'list') {
      const list: string[] = (given[key] ??= []);
      if (value !== undefined) list.push(value); else { if (!next()) fail(`option '${title}' argument missing`); while (next()) list.push(argv[++i]); }
      continue;
    }
    if (value === undefined && (kind === 'value' ? i + 1 < argv.length : next())) value = argv[++i];
    if (value === undefined) { if (kind === 'value') fail(`option '${title}' argument missing`); value = 'changed'; }
    if (choices && !choices.includes(value)) fail(`option '${title}' argument '${value}' is invalid. Allowed choices are ${choices.join(', ')}.`);
    given[key] = value;
  }
  const number = (name: string) => (given[name] ? parseInt(given[name], 10) : undefined), flag = (name: string) => (given[name] ? true : undefined), file = (name: string) => (given[name] ? path.resolve(given[name]) : undefined);
  const overrides: Overrides = {
    failOnFlakyTests: flag('failOnFlakyTests'), forbidOnly: flag('forbidOnly'), fullyParallel: flag('fullyParallel'), globalTimeout: number('globalTimeout'), maxFailures: given.x ? 1 : number('maxFailures'),
    outputDir: file('output'), quiet: flag('quiet'), repeatEach: number('repeatEach'), retries: number('retries'), reporter: given.reporter?.split(',').map((id: string) => [reporter(id)]), shard: shard(given.shard),
    timeout: number('timeout'), tsconfig: file('tsconfig'), ignoreSnapshots: flag('ignoreSnapshots'), updateSnapshots: given.updateSnapshots, updateSourceMethod: given.updateSourceMethod, workers: given.workers,
    fileOrder: given.fileOrder, workerMemory: number('workerMemory'), use: given.trace ? { trace: given.trace } : undefined,
  };
  if (given.workerMemory !== undefined && !/^\d+$/.test(given.workerMemory)) throw new Error('--worker-memory must be a number of megabytes, 0 for no limit');
  if (overrides.tsconfig && !exists(overrides.tsconfig)) throw new Error(`--tsconfig "${given.tsconfig}" does not exist`);
  return { files, options: given, overrides };
}
function reporter(id: string): string {
  if (builtInReporters.includes(id)) return id;
  const file = path.resolve(id);
  return exists(file) ? file : globalThis.__blinkrun.requireModule('blinkrun:node/loader.ts').createRequire(path.resolve('x')).resolve(id);
}
function shard(given?: string): { current: number; total: number } | undefined {
  if (!given) return undefined;
  const parts = given.split('/'), wrong = (what: string): never => { throw new Error(`--shard "${given}"${what}`); };
  if (parts.length !== 2) wrong(', expected format is "current/all", 1-based, for example "3/5".');
  const current = parseInt(parts[0], 10), total = parseInt(parts[1], 10);
  if (isNaN(total) || total < 1) wrong(' total must be a positive number');
  if (isNaN(current) || current < 1 || current > total) wrong(' current must be a positive number, not greater than shard total');
  return { current, total };
}
