/** When the compiler needn't be asked. It finds out by itself that nothing has changed, but it reads, checks and links everything for that, as often as
 *  specs are run. So a mark stands beside a program that was built: what it was made of, by content, and what it is itself. Whatever isn't known to be
 *  covered by that has no mark, and is built each time. */
import { spawnSync } from '../node/child_process.ts';
import * as path from '../node/path.ts';
import { exists, writeFile } from './util.ts';

const N = globalThis.__blinkrun;
const FOLDER = 0o040000, FILE = 0o100000;
const sha256 = (data: string | Uint8Array): string => N.text.decode(N.crypto.hash('sha256', typeof data === 'string' ? N.text.encode(data, 'utf8') : data), 'hex');

/** The folders of the packages that a manifest names. Undefined if there is anything else in it than Kova from folders: C is built with what the system
 *  has, and what comes from a repository may have C in it. */
function dependencies(manifest: string, folder: string): string[] | undefined {
  const found: string[] = [];
  let part = '';
  for (const line of manifest.split('\n').map(text => text.trim())) {
    if (!line || line[0] === '#') continue;
    if (line[0] === '[') {
      part = /^\[(deps|release)\]\s*(#.*)?$/.exec(line)?.[1] ?? '';
      if (!part) return undefined;
    } else if (part === 'deps') {
      const named = /^\w+\s*=\s*\{\s*path\s*=\s*"([^"\\]*)"\s*\}\s*(#.*)?$/.exec(line)?.[1];
      if (named === undefined) return undefined;
      found.push(path.resolve(folder, named));
    } else if (/^["']?(deps|c)["']?\s*[.=]/.test(line)) return undefined;
  }
  return found;
}

/** What the compiler reads of the packages in these folders and of those that they name: each file with its content, and when any of it was changed last. */
function sourcesOf(folders: string[]): { files: string[]; times: number[] } | undefined {
  const files: string[] = [], times: number[] = [], seen = new Set<string>(), left = [...folders];
  const add = (file: string, content: string) => { files.push(file, content); times.push(N.fs.stat(file, true)?.ctimeMs ?? 0); };
  const walk = (folder: string): boolean => {
    times.push(N.fs.stat(folder, true)?.ctimeMs ?? 0);
    return N.fs.readdir(folder).every(([name, type]) => {
      const at = path.join(folder, name);
      if (type === FOLDER) return walk(at);
      if (type !== FILE) return false;
      if (name.endsWith('.kova') && !name.endsWith('.test.kova')) add(at, sha256(N.fs.readFile(at)));
      return true;
    });
  };
  while (left.length) {
    const folder = left.pop()!, file = path.join(folder, 'kova.toml'), src = path.join(folder, 'src');
    if (seen.has(folder)) continue;
    seen.add(folder);
    if (!exists(file) || !exists(src) || ['c.h', 'js.js', 'js'].some(name => exists(path.join(folder, name)))) return undefined;
    const manifest = N.text.decode(N.fs.readFile(file), 'utf8'), named = dependencies(manifest, folder);
    if (!named || !walk(src)) return undefined;
    add(file, manifest);
    left.push(...named);
  }
  return { files, times };
}

const startsProgram = (file: string): boolean => { const stat = N.fs.stat(file, true); return !!stat && (stat.mode & 0o170000) === FILE && !!(stat.mode & 0o111); };
/** The compiler: what it says of itself, and its files as they lie there, for one that was built anew may say the same. Behind a script can be any. */
function compilerIs(command: string): string[] | undefined {
  const file = command.includes('/') ? path.resolve(command) : (globalThis.process.env.PATH ?? '').split(':').map((folder: string) => path.resolve(folder, command)).find(startsProgram);
  if (!file || !startsProgram(file)) return undefined;
  const opened = N.fs.open(file, 'r', 0), start = N.text.decode(N.fs.read(opened, 2, 0), 'latin1');
  N.fs.close(opened);
  if (start === '#!') return undefined;
  const said = spawnSync(command, ['version'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });
  if (said.status !== 0 || !said.stdout.trim()) return undefined;
  const lies = (at: string): string => { const { size, mtimeMs, ino } = N.fs.stat(at, true)!; return `${at} ${size} ${mtimeMs} ${ino}`; };
  const real = N.fs.realpath(file), runtime = path.join(path.dirname(real), 'kova-runtime');
  return [said.stdout, lies(real), ...(exists(runtime) ? N.fs.readdir(runtime).map(([name]) => lies(path.join(runtime, name))) : [])];
}

/** All that a program is made of beside the package of the specs, under one name. `times` says whether it was the same all along between two looks. */
export interface Surroundings { name: string; times: string }
export function surroundings(root: string, manifest: string, command: string): Surroundings | undefined {
  // A file that can't be read, or that goes away right now: the compiler says what is to be said of it.
  try { return look(root, manifest, command); } catch (error: any) { if (error.code) return undefined; throw error; }
}
function look(root: string, manifest: string, command: string): Surroundings | undefined {
  const { env, platform, arch } = globalThis.process, folders = dependencies(manifest, root);
  if (!folders || env.KOVA_CACHE === '0') return undefined;
  const sources = sourcesOf(folders), compiler = sources && compilerIs(command);
  if (!compiler) return undefined;
  const settings = Object.keys(env).filter(name => name.startsWith('KOVA')).sort().map(name => [name, env[name]]);
  return { name: sha256(JSON.stringify([N.version, platform, arch, root, command, compiler, settings, sources.files])), times: sources.times.join() };
}

/** What the package gives, by path, and what is around it. */
const nameOf = (around: Surroundings, given: Map<string, string>): string => sha256(JSON.stringify([around.name, ...given]));

/** The program, if it is the one that these make. */
export function marked(mark: string, program: string, around: Surroundings, given: Map<string, string>): Uint8Array | undefined {
  if (!exists(mark) || !exists(program)) return undefined;
  const [of, is] = N.text.decode(N.fs.readFile(mark), 'utf8').split('\n');
  if (of !== nameOf(around, given)) return undefined;
  const bytes = N.fs.readFile(program);
  return is === sha256(bytes) ? bytes : undefined;
}
/** There all at once or not at all. */
export function writeMark(mark: string, program: Uint8Array, around: Surroundings, given: Map<string, string>) {
  writeFile(`${mark}.part`, `${nameOf(around, given)}\n${sha256(program)}\n`);
  N.fs.rename(`${mark}.part`, mark);
}
