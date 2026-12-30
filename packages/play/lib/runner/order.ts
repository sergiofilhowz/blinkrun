/** The longest groups first, by the times of earlier runs, so that a run doesn't end on one long file alone. Ours: Playwright keeps the order of the files. */
import * as path from '../node/path.ts';
import type { Config } from '../test/config.ts';
import type { TestCase } from '../test/suite.ts';
import { exists, sha1, writeFile } from '../test/util.ts';
import type { Group } from './collect.ts';

const N = globalThis.__blinkrun;

/** Milliseconds by test id, not by file: a run of some tests of a file, or one that divides it otherwise, leaves the other times good. */
type Times = Map<string, number>;

/** Beside the compiled code: in the project's node_modules, or where BLINKRUN_CACHE says, which projects may share. */
function placeOf({ configDir }: Config): string | undefined {
  const { BLINKRUN_CACHE: shared } = N.process.env;
  if (shared) return path.resolve(shared, `times-${sha1(configDir)}.json`);
  for (let folder = configDir; ; folder = path.dirname(folder)) {
    if (exists(path.join(folder, 'node_modules'))) return path.join(folder, 'node_modules/.cache/blinkrun/times.json');
    if (folder === path.dirname(folder)) return undefined;
  }
}
/** A file that is missing or broken is as good as none. */
export function readTimes(config: Config): Times {
  try { return new Map(Object.entries(JSON.parse(N.text.decode(N.fs.readFile(placeOf(config)!), 'utf8'))).filter((each): each is [string, number] => typeof each[1] === 'number')); } catch { return new Map(); }
}
export function keepTimes(config: Config, tests: TestCase[]) {
  // Of a test that others kept from running the earlier time stays.
  const file = placeOf(config), ran = tests.filter(({ results, expectedStatus }) => { const status = results.at(-1)?.status; return status && status !== 'interrupted' && (status !== 'skipped' || expectedStatus === 'skipped'); });
  if (!file || !ran.length) return;
  // Read again: another run may have ended meanwhile.
  const times = readTimes(config);
  for (const { id, results } of ran) { times.delete(id); times.set(id, Math.max(0, Math.round(results.at(-1).duration))); }
  // The latest are at the end: tests that are no more leave at the front.
  const kept = [...times].slice(-Math.max(10000, 2 * ran.length)), own = `${file}.${N.process.pid}`;
  try { writeFile(own, JSON.stringify(Object.fromEntries(kept))); N.fs.rename(own, file); } catch {}
}

/** A group's tests that are new count as its others do; a group without a time may be long. */
export function timeOf({ tests }: Group, times: Times): number {
  const known = tests.map(test => times.get(test.id)).filter(ms => ms !== undefined);
  return known.length ? (known.reduce((sum, ms) => sum + ms, 0) * tests.length) / known.length : Infinity;
}
/** Sorts the groups of a phase; what each takes is the answer. */
export function longestFirst(groups: Group[], config: Config, times: Times): Map<Group, number> {
  const taken = new Map(groups.map(group => [group, timeOf(group, times)])), weight = new Map(taken), after = new Map<string, number>();
  // Of a project with one worker a spec can see the order: with what follows it, each weighs more than the next.
  const single = new Set(config.projects.filter(project => project.workers === 1).map(project => project.id));
  for (const group of [...groups].reverse()) {
    if (!single.has(group.projectId)) continue;
    const sum = taken.get(group)! + (after.get(group.projectId) ?? 0);
    after.set(group.projectId, sum);
    weight.set(group, sum);
  }
  groups.sort((a, b) => { const one = weight.get(a)!, other = weight.get(b)!; return one === other ? 0 : other > one ? 1 : -1; });
  return taken;
}
