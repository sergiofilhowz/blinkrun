/** A spec file as a suite, and that suite within a project. */
import * as path from '../node/path.ts';
import { pathToFileURL } from '../node/url.ts';
import type { Config, Project } from './config.ts';
import { Suite } from './suite.ts';
import { setLoadingSuite } from './type.ts';
import { serializeError, sha1 } from './util.ts';

const N = globalThis.__blinkrun;

const files = new Map<string, Suite>();
export async function loadSpec(file: string, config: Config, errors?: any[]): Promise<Suite> {
  const known = files.get(file);
  if (known) return known;
  const suite = new Suite(path.relative(config.config.rootDir, file) || path.basename(file), 'file');
  suite._requireFile = file;
  suite.location = { file, line: 0, column: 0 };
  suite._tags = [...config.config.tags];
  if (file.endsWith('.kova')) {
    N.requireModule('blinkrun:test/kova.ts').kovaSuite(suite, N.requireModule('blinkrun:test/kova_build.ts').kovaSpec(file));
    files.set(file, suite);
    return suite;
  }
  setLoadingSuite(suite);
  try {
    await N.importModule(pathToFileURL(file).href);
    files.set(file, suite);
  } catch (error) {
    if (!errors) throw error;
    errors.push(loadError(error));
  } finally { setLoadingSuite(undefined); }
  return suite;
}

/** The engine puts line and column of a syntax error on it, and the file in front of its stack. */
function loadError(error: any) {
  const { line, column, message, stack } = error ?? {}, given = serializeError(error);
  if (!(error instanceof SyntaxError) || typeof line !== 'number') return given;
  const file = String(stack).split('\n', 1)[0].replace(/^file:\/\/|:\d+$/g, '');
  given.message = given.stack = `SyntaxError: ${file}: ${message} (${line}:${column})`;
  given.location = { file, line, column };
  return given;
}

/** The project's own copy: ids, retries and times come from it. */
export function bindToProject(project: Project, suite: Suite): Suite {
  const copy = suite._clone(), fileId = sha1(path.relative(project.project.testDir, suite.location!.file)).slice(0, 20);
  copy._fileId = fileId;
  copy.forEachTest((test, parent) => {
    test.id = `${fileId}-${sha1(`[project=${project.id}]${test.titlePath().join('\x1e')}`).slice(0, 20)}`;
    test._projectId = project.id;
    let retries: number | undefined, timeout: number | undefined;
    for (let each: Suite | undefined = parent; each; each = each.parent) {
      each._fileId = fileId;
      if (each._staticAnnotations.length) test.annotations.unshift(...each._staticAnnotations);
      retries ??= each._retries;
      timeout ??= each._timeout;
    }
    test.retries = retries ?? project.project.retries;
    test.timeout = timeout ?? project.project.timeout;
    if (test.annotations.some(a => a.type === 'skip' || a.type === 'fixme')) test.expectedStatus = 'skipped';
    test._workerHash = `${project.id}-${test._poolDigest}-0`;
  });
  return copy;
}
export function repeat(project: Project, suite: Suite, index: number) {
  if (!index) return;
  suite.forEachTest(test => {
    test.id = `${suite._fileId}-${sha1(`[project=${project.id}]${test.titlePath().join('\x1e')} (repeat:${index})`).slice(0, 20)}`;
    test.repeatEachIndex = index;
    test._workerHash = `${project.id}-${test._poolDigest}-${index}`;
  });
}
