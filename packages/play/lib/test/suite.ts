/** Suites and tests, as specs declare them and reporters see them. (See NOTICE.) */
import type { Location } from '../client/stack.ts';

export interface Annotation { type: string; description?: string; location?: Location }
export interface Hook { type: 'beforeAll' | 'afterAll' | 'beforeEach' | 'afterEach'; fn: any; title: string; location?: Location }
export interface Modifier { type: 'skip' | 'fixme' | 'fail' | 'slow'; fn: any; location?: Location; description?: string }

export class Suite {
  title: string;
  _type: 'root' | 'project' | 'file' | 'describe';
  location?: Location;
  parent?: Suite;
  _entries: (Suite | TestCase)[] = [];
  _only = false;
  _requireFile = '';
  _fileId = '';
  _use: { fixtures: any; location?: Location }[] = [];
  _hooks: Hook[] = [];
  _modifiers: Modifier[] = [];
  /** `test.describe.skip()`, `test.describe(title, { annotation })`, `test.skip()` in a describe. */
  _staticAnnotations: Annotation[] = [];
  _tags: string[] = [];
  _parallelMode: 'none' | 'default' | 'serial' | 'parallel' = 'none';
  _timeout?: number;
  _retries?: number;
  _fullProject?: any;
  constructor(title: string, type: Suite['_type']) { this.title = title; this._type = type; }
  get type() { return this._type; }
  entries() { return this._entries; }
  get suites(): Suite[] { return this._entries.filter(entry => entry instanceof Suite); }
  get tests(): TestCase[] { return this._entries.filter(entry => entry instanceof TestCase); }
  _add(entry: Suite | TestCase, first = false) { entry.parent = this; if (first) this._entries.unshift(entry); else this._entries.push(entry); }
  forEachTest(visit: (test: TestCase, suite: Suite) => void) { for (const entry of this._entries) if (entry instanceof Suite) entry.forEachTest(visit); else visit(entry, this); }
  allTests(): TestCase[] { const all: TestCase[] = []; this.forEachTest(test => { all.push(test); }); return all; }
  _hasTests(): boolean { return this._entries.some(entry => !(entry instanceof Suite) || entry._hasTests()); }
  titlePath(): string[] {
    const titles = this.parent?.titlePath() ?? [];
    if (this.title || this._type !== 'describe') titles.push(this.title);
    return titles;
  }
  _grepPath(titles: string[]) {
    this.parent?._grepPath(titles);
    if (this.title || this._type !== 'describe') titles.push(this.title);
    titles.push(...this._tags);
  }
  _onlyItems(): (Suite | TestCase)[] {
    const items: (Suite | TestCase)[] = this._only ? [this] : [];
    for (const suite of this.suites) items.push(...suite._onlyItems());
    return [...items, ...this.tests.filter(test => test._only)];
  }
  /** A copy with the tests that `keep` wants; without them there is no suite either. */
  _clone(keep?: (test: TestCase) => boolean): Suite {
    const copy = new Suite(this.title, this._type);
    copy.location = this.location;
    copy._only = this._only;
    copy._requireFile = this._requireFile;
    copy._fileId = this._fileId;
    copy._use = this._use;
    copy._hooks = this._hooks;
    copy._modifiers = this._modifiers;
    copy._staticAnnotations = this._staticAnnotations;
    copy._tags = this._tags;
    copy._parallelMode = this._parallelMode;
    copy._timeout = this._timeout;
    copy._retries = this._retries;
    copy._fullProject = this._fullProject;
    for (const entry of this._entries) {
      if (!(entry instanceof Suite)) { if (!keep || keep(entry)) copy._add(entry._clone()); continue; }
      const child = entry._clone(keep);
      if (!keep || child._entries.length) copy._add(child);
    }
    return copy;
  }
  project(): any { return this._fullProject?.project || this.parent?.project(); }
}

export class TestCase {
  title: string;
  fn: any;
  _testType: any;
  location: Location;
  parent!: Suite;
  type = 'test';
  results: any[] = [];
  expectedStatus = 'passed';
  timeout = 0;
  annotations: Annotation[] = [];
  retries = 0;
  repeatEachIndex = 0;
  id = '';
  _only = false;
  _requireFile = '';
  /** What must be the same for two tests to share a worker. */
  _poolDigest = '';
  _workerHash = '';
  _projectId = '';
  _tags: string[] = [];
  _pool?: any;
  /** It says why its file has no tests: no filter takes it away. */
  _always = false;
  /** Once the test and its hooks are over, before it is reported. */
  _after?: (info: any) => Promise<void>;
  constructor(title: string, fn: any, testType: any, location: Location) { this.title = title; this.fn = fn; this._testType = testType; this.location = location; }
  titlePath(): string[] { return [...this.parent?.titlePath() ?? [], this.title]; }
  outcome(): 'skipped' | 'expected' | 'unexpected' | 'flaky' {
    let skipped = 0, expected = 0, unexpected = 0;
    for (const { status } of this.results) {
      if (status === 'interrupted') continue;
      if (status === 'skipped') { if (this.expectedStatus === 'skipped') skipped++; } else if (status === this.expectedStatus) expected++; else unexpected++;
    }
    if (!expected && !unexpected) return 'skipped';
    if (!unexpected) return 'expected';
    return !expected && !skipped ? 'unexpected' : 'flaky';
  }
  ok() { return this.outcome() !== 'unexpected'; }
  get tags(): string[] { return [...this._grepPath().join(' ').match(/@\S+/g) ?? [], ...this._tags]; }
  _grepPath(): string[] { const titles: string[] = []; this.parent._grepPath(titles); titles.push(this.title); return titles; }
  _grepTitle(): string { return [...this._grepPath(), ...this._tags].join(' '); }
  _clone(): TestCase {
    const copy = new TestCase(this.title, this.fn, this._testType, this.location);
    copy.id = this.id;
    copy.retries = this.retries;
    copy.timeout = this.timeout;
    copy.expectedStatus = this.expectedStatus;
    copy.repeatEachIndex = this.repeatEachIndex;
    copy.annotations = [...this.annotations];
    copy._only = this._only;
    copy._requireFile = this._requireFile;
    copy._poolDigest = this._poolDigest;
    copy._workerHash = this._workerHash;
    copy._projectId = this._projectId;
    copy._tags = this._tags;
    copy._pool = this._pool;
    copy._always = this._always;
    copy._after = this._after;
    return copy;
  }
  _appendResult(): any {
    const result = { retry: this.results.length, parallelIndex: -1, workerIndex: -1, duration: 0, startTime: new Date(), stdout: [], stderr: [], attachments: [], status: 'skipped', steps: [], errors: [], annotations: [], get error() { return (this.errors as any[])[0]; } };
    this.results.push(result);
    return result;
  }
}
