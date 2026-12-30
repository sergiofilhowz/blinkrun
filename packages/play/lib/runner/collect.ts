/** From projects to the tests that run: files, suites, filters, repetitions, shards. Main loads every spec itself. (See NOTICE.) */
import * as path from '../node/path.ts';
import type { Config, Project } from '../test/config.ts';
import { PoolBuilder } from '../test/fixtures.ts';
import { bindToProject, loadSpec, repeat } from '../test/load.ts';
import { Suite, TestCase } from '../test/suite.ts';
import { fileMatcher, forceRegExp, globToRegExp, titleMatcher } from './glob.ts';

const N = globalThis.__blinkrun;

export interface Selection {
  /** Files, `file:line`, `file:line:column`. */
  args: string[]; grep?: string; grepInvert?: string; projects?: string[];
  /** Tests by id. */
  only?: Set<string>;
  passWithNoTests?: boolean;
}

export function selectProjects(projects: Project[], names: string[] | undefined): Project[] {
  if (!names) return [...projects];
  const known = projects.map(p => `"${p.project.name}"`).join(', '), missing = new Map<string, string>(), patterns: ((name: string) => boolean)[] = [];
  for (const name of names) {
    const lower = name.toLocaleLowerCase();
    if (lower.includes('*')) { const re = new RegExp('^' + lower.split('*').map(part => part.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('.*') + '$'); patterns.push(each => re.test(each)); continue; }
    missing.set(lower, name);
    patterns.push(each => each === lower);
  }
  const chosen = projects.filter(p => { const name = p.project.name.toLocaleLowerCase(); missing.delete(name); return patterns.some(matches => matches(name)); });
  if (missing.size) throw new Error(`Project(s) ${[...missing.values()].map(name => `"${name}"`).join(', ')} not found. Available projects: ${known}`);
  if (!chosen.length) throw new Error(`No projects matched. Available projects: ${known}`);
  return chosen;
}
/** With all they depend on, and their teardowns. */
export function closure(projects: Project[], hasTests?: (project: Project) => boolean): Map<Project, 'top-level' | 'dependency'> {
  const all = new Map<Project, 'top-level' | 'dependency'>();
  const visit = (depth: number, p: Project) => {
    if (depth > 100) throw Object.assign(new Error('Circular dependency detected between projects.'), { stack: '' });
    if (!depth && hasTests && !hasTests(p)) return;
    if (all.get(p) !== 'dependency') all.set(p, depth ? 'dependency' : 'top-level');
    for (const dep of p.deps) visit(depth + 1, dep);
    if (p.teardown) visit(depth + 1, p.teardown);
  };
  for (const p of projects) visit(0, p);
  return all;
}

// ---- files
const directory = 16384, link = 40960, plain = 32768;
interface Rule { folder: string; negate: boolean; matches: (file: string) => boolean; leadsTo: (file: string) => boolean }
function ignoreRules(folder: string): Rule[] {
  const text = N.text.decode(N.fs.readFile(path.join(folder, '.gitignore')), 'utf8');
  return text.split(/\r?\n/).map(line => line.trim()).filter(line => line && line[0] !== '#').map(line => {
    const negate = line[0] === '!';
    if (negate) line = line.slice(1);
    // Without a slash in it, a rule is for a name at any depth.
    const re = globToRegExp(line), base = !line.includes('/'), partial = globToRegExp(line, true);
    return { folder, negate, matches: file => re.test(file) || (base && re.test(file.slice(file.lastIndexOf('/', file.length - 2) + 1))), leadsTo: file => partial.test(file) };
  });
}
function filesIn(top: string, respectGitIgnore: boolean): string[] {
  const files: string[] = [], stat = N.fs.stat(top, true);
  if (!stat || (stat.mode & 61440) !== directory) return files;
  const compare = new Intl.Collator().compare;
  const visit = (folder: string, rules: Rule[], status: string) => {
    const entries = N.fs.readdir(folder).sort((a, b) => compare(a[0], b[0]));
    if (respectGitIgnore && entries.some(([name, type]) => name === '.gitignore' && type === plain)) rules = [...rules, ...ignoreRules(folder)];
    for (const [name, type] of entries) {
      if (type === link || name === '.gitignore' || (type === directory && (name === 'node_modules' || name === 'kova-out'))) continue;
      const file = path.join(folder, name), isFolder = type === directory;
      let mine = status;
      for (const rule of rules) {
        if ((mine === 'included') === rule.negate) continue;
        const relative = path.relative(rule.folder, file);
        if (rule.matches('/' + relative) || rule.matches(relative) || (isFolder && (rule.matches(`/${relative}/`) || rule.matches(relative + '/')))) mine = rule.negate ? 'included' : 'ignored';
        else if (isFolder && rule.negate && (rule.leadsTo('/' + relative) || rule.leadsTo(relative))) mine = 'ignored-but-recurse';
      }
      if (isFolder) { if (mine !== 'ignored') visit(file, rules, mine); } else if (type === plain && mine === 'included') files.push(file);
    }
  };
  visit(top, [], 'included');
  return files;
}
const testFile = /(?:\.(?:[cm]?[jt]sx?|md)|_spec\.kova)$/;

interface Filter { file: (file: string) => boolean; line: number | null; column: number | null }
function readArguments(args: string[]): Filter[] {
  return args.map(arg => {
    const at = /^(.*?):(\d+):?(\d+)?$/.exec(arg);
    return { file: fileMatcher(forceRegExp(at ? at[1] : arg)), line: at ? +at[2] : null, column: at?.[3] ? +at[3] : null };
  });
}

/** Takes away what `keep` doesn't want, and suites that are empty then. */
export function prune(suite: Suite, keep: (test: TestCase) => boolean): boolean {
  suite._entries = suite._entries.filter(entry => (entry instanceof Suite ? prune(entry, keep) : keep(entry)));
  return !!suite._entries.length;
}
/** `file:line` of a describe takes all of it. */
function pruneByLine(suite: Suite, filters: Filter[]) {
  const wanted = (at: any) => !!at && filters.some(f => f.file(at.file) && (f.line === null || f.line === at.line) && (f.column === null || f.column === at.column));
  suite._entries = suite._entries.filter(entry => { if (!(entry instanceof Suite)) return entry._always || wanted(entry.location); if (!wanted(entry.location)) pruneByLine(entry, filters); return true; });
}
/** `only` in a suite: without it, all stays. */
function pruneToOnly(suite: Suite): boolean {
  const only = suite._entries.filter(entry => (entry instanceof Suite ? pruneToOnly(entry) || entry._only : entry._only));
  if (only.length) suite._entries = only;
  return !!only.length;
}

export async function collect(config: Config, selection: Selection, listOnly: boolean, errors: any[]): Promise<Suite> {
  const chosen = selectProjects(config.projects, selection.projects), filters = readArguments(selection.args), cache = new Map<string, string[]>();
  const filesOf = (p: Project): string[] => {
    const key = `${p.project.testDir}:${p.respectGitIgnore}`;
    let all = cache.get(key);
    if (!all) cache.set(key, (all = filesIn(p.project.testDir, p.respectGitIgnore)));
    const match = fileMatcher(p.project.testMatch), ignore = fileMatcher(p.project.testIgnore);
    return all.filter(file => {
      if (!testFile.test(file)) return false;
      const names = file.endsWith('.kova') ? [file, file.replace(/_spec\.kova$/, '.spec.ts')] : [file];
      return !names.some(ignore) && names.some(match);
    });
  };
  const files = new Map<Project, string[]>();
  for (const p of chosen) files.set(p, filesOf(p).filter(file => !filters.length || filters.some(f => f.file(file))));
  for (const [p, level] of closure(chosen)) if (level === 'dependency') files.set(p, filesOf(p));

  // ---- load
  const loaded = new Map<string, Suite>(), pools = new PoolBuilder(undefined, errors), inKova = [...new Set([...files.values()].flat())].filter(file => file.endsWith('.kova'));
  if (inKova.length) config.kova = await N.requireModule('blinkrun:test/kova_build.ts').buildKova(inKova);
  for (const file of new Set([...files.values()].flat())) {
    const suite = await loadSpec(file, config, errors), titles = new Map<string, TestCase>();
    loaded.set(file, suite);
    suite.forEachTest(test => {
      test._poolDigest = pools.build(test).digest;
      const title = test.titlePath().slice(1).join(' \u203A '), before = titles.get(title);
      if (before) errors.push({ message: `Error: duplicate test title "${title}", first declared in ${path.relative(config.config.rootDir, before.location.file)}:${before.location.line}`, location: test.location });
      titles.set(title, test);
    });
  }

  // ---- projects with their tests: all of them, and those asked for
  const whole = new Map<Project, Suite>(), asked = new Map<Project, Suite>();
  const grep = selection.grep ? titleMatcher(forceRegExp(selection.grep)) : null, grepInvert = selection.grepInvert ? titleMatcher(forceRegExp(selection.grepInvert)) : null;
  for (const [p, list] of files) {
    const suite = new Suite(p.project.name, 'project');
    for (const file of list) suite._add(bindToProject(p, loaded.get(file)!));
    const own = titleMatcher(p.project.grep), not = p.project.grepInvert ? titleMatcher(p.project.grepInvert) : null;
    prune(suite, test => { const title = test._grepTitle(); return test._always || (own(title) && !not?.(title)); });
    whole.set(p, suite);
    const mine = suite._clone();
    if (filters.length) pruneByLine(mine, filters);
    prune(mine, test => { if ((!grep && !grepInvert) || test._always) return true; const title = test._grepTitle(); return !grepInvert?.(title) && (!grep || grep(title)); });
    asked.set(p, mine);
  }
  if (!listOnly) {
    const root = new Suite('', 'root');
    for (const suite of asked.values()) root._add(suite);
    pruneToOnly(root);
    for (const [p, suite] of asked) if (!root._entries.includes(suite)) asked.delete(p);
  }
  const root = new Suite('', 'root');
  for (const [p, level] of closure([...asked.keys()], p => asked.get(p)!._hasTests())) {
    if (level !== 'top-level') continue;
    p.project.repeatEach = config.overrides.repeatEach ?? p.project.repeatEach;
    root._add(repeated(p, asked.get(p)!));
  }
  if (config.config.forbidOnly) {
    const { configFile, rootDir } = config.config, source = config.overrides.forbidOnly ? "'--forbid-only' CLI flag" : `'forbidOnly' option in ${configFile ? `'${path.relative(rootDir, configFile)}'` : 'the Playwright configuration file'}`;
    for (const item of root._onlyItems()) errors.push({ message: `Error: item focused with '.only' is not allowed due to the ${source}: "${item.titlePath().slice(2).join(' ')}"`, location: item.location });
  }
  const { shard } = config.config;
  if (shard) { const mine = ofShard(shard, root.suites.flatMap(suite => createGroups(suite, shard.total))); prune(root, test => mine.has(test)); }
  if (selection.only) prune(root, test => selection.only!.has(test.id));
  for (const [p, level] of closure(root.suites.map(suite => suite._fullProject))) if (level === 'dependency') root._add(repeated(p, whole.get(p)!), true);
  if (!root._hasTests() && !selection.passWithNoTests && !shard) {
    throw new Error(selection.args.length ? 'No tests found.\nMake sure that arguments are regular expressions matching test files.\nYou may need to escape symbols like "$" or "*" and quote the arguments.' : 'No tests found');
  }
  return root;
}
function repeated(p: Project, from: Suite): Suite {
  const suite = new Suite(p.project.name, 'project');
  suite._fullProject = p;
  if (p.fullyParallel) suite._parallelMode = 'parallel';
  for (const file of from.suites) {
    suite._add(file);
    for (let i = 1; i < p.project.repeatEach; i++) { const copy = file._clone(); repeat(p, copy, i); suite._add(copy); }
  }
  return suite;
}

// ------------------------------------------------------------------------------------------------------------- groups

/** Tests that one worker runs in a row. */
export interface Group { workerHash: string; file: string; repeatEachIndex: number; projectId: string; tests: TestCase[] }

/** As Playwright's runner/testGroups.js: what isn't parallel stays together by file; parallel tests go alone, or in equal parts when there are beforeAll hooks. */
export function createGroups(project: Suite, parallelism: number): Group[] {
  const groups = new Map<string, Map<string, { general: Group; parallel: Map<any, Group>; hooked: Group }>>();
  const groupFor = (test: TestCase): Group => ({ workerHash: test._workerHash, file: test._requireFile, repeatEachIndex: test.repeatEachIndex, projectId: test._projectId, tests: [] });
  project.forEachTest(test => {
    let files = groups.get(test._workerHash);
    if (!files) groups.set(test._workerHash, (files = new Map()));
    let of = files.get(test._requireFile);
    if (!of) files.set(test._requireFile, (of = { general: groupFor(test), parallel: new Map(), hooked: groupFor(test) }));
    let parallel = false, hooks = false, sequential: Suite | undefined;
    for (let suite: Suite | undefined = test.parent; suite; suite = suite.parent) {
      if (suite._parallelMode === 'serial' || suite._parallelMode === 'default') sequential = suite;
      parallel ||= suite._parallelMode === 'parallel';
      hooks ||= suite._hooks.some(hook => hook.type === 'beforeAll' || hook.type === 'afterAll');
    }
    if (!parallel) of.general.tests.push(test);
    else if (hooks && !sequential) of.hooked.tests.push(test);
    else {
      const key = sequential ?? test;
      let group = of.parallel.get(key);
      if (!group) of.parallel.set(key, (group = groupFor(test)));
      group.tests.push(test);
    }
  });
  const result: Group[] = [];
  for (const files of groups.values()) for (const { general, parallel, hooked } of files.values()) {
    if (general.tests.length) result.push(general);
    result.push(...parallel.values());
    const size = Math.ceil(hooked.tests.length / parallelism);
    for (let i = 0; i < hooked.tests.length; i += size) result.push({ ...hooked, tests: hooked.tests.slice(i, i + size) });
  }
  return result;
}
function ofShard(shard: { current: number; total: number }, groups: Group[]): Set<TestCase> {
  const count = groups.reduce((sum, group) => sum + group.tests.length, 0), size = Math.floor(count / shard.total), more = count - size * shard.total;
  const from = size * (shard.current - 1) + Math.min(shard.current - 1, more), to = from + size + (shard.current <= more ? 1 : 0), mine = new Set<TestCase>();
  let at = 0;
  for (const group of groups) { if (at >= from && at < to) for (const test of group.tests) mine.add(test); at += group.tests.length; }
  return mine;
}
