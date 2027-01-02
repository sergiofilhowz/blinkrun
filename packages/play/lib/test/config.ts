/** The configuration file with its defaults, as Playwright's common/config.js and configLoader.js make it. Main and workers load it alike. (See NOTICE.) */
import { isRegExp } from '../client/api.ts';
import * as path from '../node/path.ts';
import { pathToFileURL } from '../node/url.ts';
import { errorWithFile, exists } from './util.ts';

const N = globalThis.__blinkrun;

export interface Overrides {
  forbidOnly?: boolean; fullyParallel?: boolean; globalTimeout?: number; maxFailures?: number; outputDir?: string; quiet?: boolean; repeatEach?: number; retries?: number; reporter?: [string, any?][]; shard?: { current: number; total: number };
  timeout?: number; tsconfig?: string; ignoreSnapshots?: boolean; updateSnapshots?: string; updateSourceMethod?: string; workers?: number | string; failOnFlakyTests?: boolean; use?: any; debug?: boolean; fileOrder?: 'longest' | 'playwright'; workerMemory?: number;
}
export interface ConfigLocation { file?: string; dir: string }
export interface Project { id: string; project: any; deps: Project[]; teardown?: Project; fullyParallel?: boolean; expect: any; snapshotPathTemplate?: string; respectGitIgnore: boolean; ignoreSnapshots: boolean; workers?: number }
export interface Config { config: any; configDir: string; overrides: Overrides; projects: Project[]; webServers: any[]; globalSetups: string[]; globalTeardowns: string[]; failOnFlakyTests: boolean;
  /** Ours: which groups start first when there are several workers. */
  fileOrder: 'longest' | 'playwright';
  /** Ours, in MB: what one worker may own; 0: no limit. */
  workerMemory: number;
  /** Ours: the number of workers comes from the configuration, not from the command line or from us. */
  ownWorkers: boolean;
  /** Ours: specs in Kova, once they are built. */
  kova?: import('./kova_build.ts').KovaSpec[] }

export const builtInReporters = ['list', 'line', 'dot', 'json', 'junit', 'null', 'github', 'html', 'blob'];
const first = (...values: any[]) => values.find(value => value !== undefined);
const resolve = (base: string, file: string | undefined) => (file ? path.resolve(base, file) : undefined);

export async function loadConfig(location: ConfigLocation, overrides: Overrides, metadata?: any): Promise<Config> {
  const { useTsconfig } = N.requireModule('blinkrun:node/loader.ts');
  if (overrides.tsconfig) useTsconfig(overrides.tsconfig);
  let user: any = {};
  if (location.file) { user = await N.importModule(pathToFileURL(location.file).href); for (let i = 0; i < 2; i++) if (user && typeof user === 'object' && 'default' in user) user = user.default; }
  validate(location.file || '<default config>', user);
  if (!overrides.tsconfig && user.tsconfig) useTsconfig(path.resolve(location.dir, user.tsconfig));
  return complete(location, user, overrides, metadata);
}

function complete({ file, dir }: ConfigLocation, user: any, over: Overrides, given: any): Config {
  // Projects without metadata of their own have the run's: the same object.
  const metadata = given ?? user.metadata ?? {};
  let packageDir = dir;
  while (!exists(path.join(packageDir, 'package.json'))) { const up = path.dirname(packageDir); if (up === packageDir) { packageDir = N.process.cwd(); break; } packageDir = up; }
  const list = (value: any) => (Array.isArray(value) ? value : value ? [value] : []), tags = list(user.tag);
  const globalSetups = list(user.globalSetup).map(id => script(id, dir)), globalTeardowns = list(user.globalTeardown).map(id => script(id, dir));
  for (const tag of tags) if (tag[0] !== '@') throw new Error(`Tag must start with "@" symbol, got "${tag}" instead.`);
  const config: any = {
    configFile: file,
    rootDir: resolve(dir, user.testDir) || dir,
    forbidOnly: first(over.forbidOnly, user.forbidOnly, false),
    fullyParallel: first(over.fullyParallel, user.fullyParallel, false),
    globalSetup: globalSetups[0] ?? null,
    globalTeardown: globalTeardowns[0] ?? null,
    globalTimeout: first(over.debug ? 0 : undefined, over.globalTimeout, user.globalTimeout, 0),
    grep: first(user.grep, /.*/),
    grepInvert: first(user.grepInvert, null),
    maxFailures: first(over.debug ? 1 : undefined, over.maxFailures, user.maxFailures, 0),
    metadata,
    preserveOutput: first(user.preserveOutput, 'always'),
    projects: [],
    quiet: first(over.quiet, user.quiet, false),
    reporter: first(over.reporter, reporters(user.reporter, dir), [[N.process.env.CI ? 'dot' : 'list']]),
    reportSlowTests: first(user.reportSlowTests, { max: 5, threshold: 300000 }),
    runAgents: 'none',
    shard: first(over.shard, user.shard, null),
    tags,
    updateSnapshots: first(over.updateSnapshots, user.updateSnapshots, 'missing'),
    updateSourceMethod: first(over.updateSourceMethod, user.updateSourceMethod, 'patch'),
    version: '1.58.2',
    workers: workerCount(first(over.debug ? 1 : undefined, over.workers, user.workers, defaultWorkers())),
    webServer: null,
  };
  for (const key in user) if (key.startsWith('@')) config[key] = user[key];
  const webServers = list(user.webServer ?? null);
  if (!Array.isArray(user.webServer)) config.webServer = webServers[0] ?? null;
  const result: Config = { config, configDir: dir, overrides: over, projects: [], webServers, globalSetups, globalTeardowns, failOnFlakyTests: first(over.failOnFlakyTests, user.failOnFlakyTests, false), fileOrder: first(over.fileOrder, user.fileOrder, 'longest'), workerMemory: first(over.workerMemory, user.workerMemory, 2048), ownWorkers: !over.debug && over.workers === undefined && user.workers !== undefined };
  result.projects = (user.projects || [{ ...user, workers: undefined }]).map((given: any): Project => {
    const testDir = resolve(dir, given.testDir) ?? resolve(dir, user.testDir) ?? dir, use: any = { ...user.use };
    for (const layer of [given.use, over.use]) for (const key of Object.keys(layer ?? {})) if (layer[key] !== undefined) use[key] = layer[key];
    let expect = first(given.expect, user.expect, {});
    if (expect.toHaveScreenshot?.stylePath) expect = { ...expect, toHaveScreenshot: { ...expect.toHaveScreenshot, stylePath: list(expect.toHaveScreenshot.stylePath).map(style => path.resolve(dir, style)) } };
    return {
      id: '', deps: [], expect,
      project: {
        grep: first(given.grep, user.grep, /.*/),
        grepInvert: first(given.grepInvert, user.grepInvert, null),
        outputDir: over.outputDir ?? resolve(dir, given.outputDir) ?? resolve(dir, user.outputDir) ?? path.join(packageDir, 'test-results'),
        repeatEach: first(given.repeatEach, user.repeatEach, 1),
        retries: first(over.retries, given.retries, user.retries, 0),
        metadata: first(given.metadata, metadata),
        name: first(given.name, user.name, ''),
        testDir,
        snapshotDir: resolve(dir, given.snapshotDir) ?? resolve(dir, user.snapshotDir) ?? testDir,
        testIgnore: first(given.testIgnore, user.testIgnore, []),
        testMatch: first(given.testMatch, user.testMatch, '**/*.@(spec|test).?(c|m)[jt]s?(x)'),
        timeout: first(over.debug ? 0 : undefined, over.timeout, given.timeout, user.timeout, 30000),
        use,
        dependencies: given.dependencies || [],
        teardown: given.teardown,
      },
      fullyParallel: first(over.fullyParallel, given.fullyParallel, user.fullyParallel),
      snapshotPathTemplate: first(given.snapshotPathTemplate, user.snapshotPathTemplate),
      respectGitIgnore: first(given.respectGitIgnore, user.respectGitIgnore, !given.testDir && !user.testDir),
      ignoreSnapshots: first(over.ignoreSnapshots, given.ignoreSnapshots, user.ignoreSnapshots, false),
      workers: given.workers ? (over.debug ? 1 : workerCount(given.workers)) : undefined,
    };
  });
  connect(result.projects);
  const taken = new Set<string>();
  for (const project of result.projects) {
    const name = project.project.name || '';
    let id = name;
    for (let i = 1; taken.has(id); i++) id = name + i;
    taken.add((project.id = project.project.__projectId = id));
  }
  config.projects = result.projects.map(p => p.project);
  return result;
}
function connect(projects: Project[]) {
  const teardowns = new Set<Project>(), named = (name: string, none: string, many: string): Project => {
    const found = projects.filter(p => p.project.name === name);
    if (found.length !== 1) throw new Error(found.length ? many : none);
    return found[0];
  };
  for (const p of projects) {
    const { name, dependencies, teardown } = p.project;
    for (const dependency of dependencies) p.deps.push(named(dependency, `Project '${name}' depends on unknown project '${dependency}'`, `Project dependencies should have unique names, reading ${dependency}`));
    if (teardown) teardowns.add((p.teardown = named(teardown, `Project '${name}' has unknown teardown project '${teardown}'`, `Project teardowns should have unique names, reading ${teardown}`)));
  }
  for (const teardown of teardowns) if (teardown.deps.length) throw new Error(`Teardown project ${teardown.project.name} must not have dependencies`);
  for (const p of projects) for (const dep of p.deps) if (teardowns.has(dep)) throw new Error(`Project ${p.project.name} must not depend on a teardown project ${dep.project.name}`);
}
function script(id: string, dir: string): string {
  const file = path.resolve(dir, id);
  return exists(file) ? file : N.requireModule('blinkrun:node/loader.ts').createRequire(dir + '/x').resolve(id);
}
function reporters(given: any, dir: string): [string, any?][] | undefined {
  return (typeof given === 'string' ? [[given]] : given)?.map(([id, options]: any) => [builtInReporters.includes(id) ? id : script(id, dir), options]);
}
/** When nobody gives a number. Playwright takes half the CPUs, for each worker has a browser to feed. Ours mostly wait for the tested app's server, so
 *  three share a CPU. More than 16 were slower on 4 CPUs; a worker has 150 to 200 MB with a large app, and room to grow. */
const PER_CPU = 3, MOST_WORKERS = 16, WORKER_BYTES = 400 * 2 ** 20;
export function defaultWorkers({ cpus, memory } = N.process): number {
  return Math.max(1, Math.floor(cpus.available / 2), Math.min(PER_CPU * cpus.available, MOST_WORKERS, Math.floor(memory.available / WORKER_BYTES)));
}
export function workerCount(workers: number | string): number {
  if (typeof workers !== 'string') return workers;
  const count = parseInt(workers, 10);
  if (workers.endsWith('%')) return Math.max(1, Math.floor(N.process.cpus.available * (count / 100)));
  if (isNaN(count)) throw new Error(`Workers ${workers} must be a number or percentage.`);
  return count;
}

// ---- what is wrong in it
const isNumber = (least: number) => (value: any) => typeof value === 'number' && value >= least, isBoolean = (value: any) => typeof value === 'boolean', isText = (value: any) => typeof value === 'string', isObject = (value: any) => !!value && typeof value === 'object';
type Check = [name: string, ok: (value: any) => boolean, message: string];
const projectChecks: Check[] = [
  ['name', isText, 'a string'], ['outputDir', isText, 'a string'], ['repeatEach', isNumber(0), 'a non-negative number'], ['retries', isNumber(0), 'a non-negative number'], ['testDir', isText, 'a string'],
  ['timeout', isNumber(0), 'a non-negative number'], ['use', isObject, 'an object'], ['ignoreSnapshots', isBoolean, 'a boolean'],
];
const configChecks: Check[] = [
  ['forbidOnly', isBoolean, 'a boolean'], ['globalTimeout', isNumber(0), 'a non-negative number'], ['maxFailures', isNumber(0), 'a non-negative number'],
  ['preserveOutput', value => ['always', 'never', 'failures-only'].includes(value), 'one of "always", "never" or "failures-only"'], ['projects', Array.isArray, 'an array'], ['quiet', isBoolean, 'a boolean'],
  ['updateSnapshots', value => ['all', 'changed', 'missing', 'none'].includes(value), 'one of "all", "changed", "missing" or "none"'], ['tsconfig', isText, 'a string'],
  ['fileOrder', value => ['longest', 'playwright'].includes(value), 'one of "longest" or "playwright"'], ['workerMemory', isNumber(0), 'a non-negative number'],
];
function validate(file: string, config: any) {
  const wrong = (text: string): never => { throw errorWithFile(file, text); };
  if (typeof config !== 'object' || !config) wrong('Configuration file must export a single object');
  const run = (checks: Check[], on: any, title: string) => { for (const [name, ok, what] of checks) if (on[name] !== undefined && !ok(on[name])) wrong(`${title}.${name} must be ${what}`); };
  const each = (on: any, title: string, name: string, ok: (value: any) => boolean, what: string) => {
    const value = on[name];
    if (value === undefined || value === null) return;
    if (Array.isArray(value)) value.forEach((item, i) => { if (!ok(item)) wrong(`${title}.${name}[${i}] must be ${what}`); }); else if (!ok(value)) wrong(`${title}.${name} must be ${what}`);
  };
  const project = (on: any, title: string) => {
    if (typeof on !== 'object' || !on) wrong(`${title} must be an object`);
    run(projectChecks, on, title);
    for (const name of ['testIgnore', 'testMatch']) each(on, title, name, value => isText(value) || isRegExp(value), 'a string or a RegExp');
    if (typeof on.workers === 'number' && on.workers <= 0) wrong(`${title}.workers must be a positive number`);
    if (typeof on.workers === 'string' && !on.workers.endsWith('%')) wrong(`${title}.workers must be a number or percentage`);
  };
  project(config, 'config');
  run(configChecks, config, 'config');
  for (const name of ['globalSetup', 'globalTeardown']) each(config, 'config', name, isText, 'a string');
  for (const name of ['grep', 'grepInvert']) each(config, 'config', name, isRegExp, 'a RegExp');
  config.projects?.forEach((on: any, i: number) => project(on, `config.projects[${i}]`));
  const { reporter, reportSlowTests: slow, shard } = config;
  if (Array.isArray(reporter)) reporter.forEach((item, i) => { if (!Array.isArray(item) || !item.length || item.length > 2 || !isText(item[0])) wrong(`config.reporter[${i}] must be a tuple [name, optionalArgument]`); });
  else if (reporter !== undefined && !isText(reporter)) wrong('config.reporter must be a string');
  if (slow !== undefined && slow !== null) {
    if (!isObject(slow)) wrong('config.reportSlowTests must be an object');
    run([['max', isNumber(0), 'a non-negative number'], ['threshold', isNumber(0), 'a non-negative number']], { max: slow.max ?? null, threshold: slow.threshold ?? null }, 'config.reportSlowTests');
  }
  if (shard !== undefined && shard !== null) {
    if (!isObject(shard)) wrong('config.shard must be an object');
    if (!isNumber(1)(shard.total)) wrong('config.shard.total must be a positive number');
    if (!isNumber(1)(shard.current) || shard.current > shard.total) wrong('config.shard.current must be a positive number, not greater than config.shard.total');
  }
  if (config.tsconfig !== undefined && !exists(path.resolve(file, '..', config.tsconfig))) wrong('config.tsconfig does not exist');
}

export function defineConfig(...configs: any[]): any {
  const list = (value: any) => (Array.isArray(value) ? value : value ? [value] : []);
  return configs.slice(1).reduce((before, next) => {
    const merged: any = { ...before, ...next, expect: { ...before.expect, ...next.expect }, use: { ...before.use, ...next.use }, build: { ...before.build, ...next.build }, webServer: [...list(before.webServer), ...list(next.webServer)] };
    if (!before.projects && !next.projects) return merged;
    const theirs = new Map<string, any>((next.projects || []).map((project: any) => [project.name, project]));
    merged.projects = (before.projects || []).map((project: any) => {
      const change = theirs.get(project.name);
      theirs.delete(project.name);
      return change ? { ...project, ...change, use: { ...project.use, ...change.use } } : project;
    });
    merged.projects.push(...theirs.values());
    return merged;
  }, configs[0]);
}
