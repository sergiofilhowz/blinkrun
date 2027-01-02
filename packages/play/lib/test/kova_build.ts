/** Specs in Kova, in the main process: their package is built, and its program says which tests there are. What is wrong with a spec becomes a test
 *  of that file that fails: the others run. */
import { spawnSync } from '../node/child_process.ts';
import * as path from '../node/path.ts';
import { libraryProblem, packageOf } from './kova_library.ts';
import { marked, surroundings, writeMark } from './kova_mark.ts';
import { exists, makeFolder, relativeFile, writeFile } from './util.ts';

const N = globalThis.__blinkrun;

/** What the program told of a file, in its order: `test`, `describe` and what holds for the group. */
export type Told = { test?: string; describe?: string; use?: any; mode?: 'serial' | 'parallel'; retries?: number; timeout?: number; tag?: string };
export interface KovaSpec {
  file: string;
  /** The folder of its `kova.toml`, and the file as seen from there: the program knows it by that. */
  root: string; path: string;
  program: string;
  told: Told[];
  /** It has something to make before its tests and to clear away after them. */
  given: boolean;
  /** … and asks a server for it by `t.request`. */
  asks: boolean;
  /** Why it has no tests. */
  broken?: { title: string; message: string; line?: number; column?: number };
}

const known = new Map<string, KovaSpec>();
export const kovaSpec = (file: string): KovaSpec | undefined => known.get(file);
/** In a worker: those that the main process has built. */
export function setKovaSpecs(specs: KovaSpec[]) { for (const spec of specs) known.set(spec.file, spec); }

const read = (file: string): string => N.text.decode(N.fs.readFile(file), 'utf8');
const compiler = (): string => globalThis.process.env.KOVA || 'kova';

export async function buildKova(files: string[]): Promise<KovaSpec[]> {
  const packages = new Map<string, string[]>();
  for (const file of files) {
    const root = packageOf(path.dirname(file)), list = packages.get(root);
    if (list) list.push(file); else packages.set(root, [file]);
  }
  for (const [root, list] of packages) setKovaSpecs(await new Package(root).specs(list));
  return [...known.values()];
}

// Runs in one package build in the same folder, one after another. Each plays a copy of the program of its own: workers start it again and again, and
// by then another run may have built another one.
const programs: string[] = [];
globalThis.process.on('exit', () => { for (const file of programs) N.fs.remove(file); });
const isRunning = (pid: number): boolean => { try { return globalThis.process.kill(pid, 0); } catch (error: any) { return error.code === 'EPERM'; } };
/** Asks again and again, so that Ctrl+C is still heard. */
async function locked<T>(file: string, what: () => T): Promise<T> {
  let lock: number | null;
  while ((lock = N.fs.lock(file)) === null) await new Promise(resolve => setTimeout(resolve, 20));
  try { return what(); } finally { N.fs.close(lock); }
}

/** One spec's function, as the program's `main` calls it. */
interface Entry { spec: KovaSpec; module: string; name: string; given?: string; givenModule?: string; changes: boolean }
interface Problem { file: string; line: number; column: number; text: string }

/** A package with specs. It is built from a copy in its own `kova-out`, so that a `main` can stand beside the specs, and a spec that doesn't compile
 *  can be left out. */
class Package {
  root: string;
  copy: string;
  /** Of this run. */
  program: string;
  name = '';
  /** What the compiler was given, by path: it may have formatted it. */
  given = new Map<string, string>();
  /** The program that was built, or that is still the one of these sources. */
  built?: Uint8Array;
  constructor(root: string) { this.root = root; this.copy = path.join(root, 'kova-out', 'blinkrun'); this.program = path.join(this.copy, 'programs', String(globalThis.process.pid)); }

  async specs(files: string[]): Promise<KovaSpec[]> {
    const specs = files.map((file): KovaSpec => ({ file, root: this.root, path: path.relative(this.root, file), program: '', told: [], given: false, asks: false }));
    const all = (title: string, message: string, first = specs.find(spec => !spec.broken)) => {
      for (const spec of specs) spec.broken ??= { title, message: spec === first ? message : `${message.split('\n', 1)[0]}\n(all of it is with ${relativeFile(first!.file)})` };
      return specs;
    };
    if (this.root === '/') return all('has a package', 'There is no kova.toml in the folder of this spec or above it.');
    const wrong = libraryProblem(this.root);
    if (wrong) return all('has the library', wrong);
    makeFolder(this.copy);
    // As the compiler does with the folders it makes.
    const ignored = path.join(this.root, 'kova-out', '.gitignore');
    if (!exists(ignored)) writeFile(ignored, '*\n');
    return await locked(path.join(this.copy, 'lock'), () => this._specs(specs, all));
  }
  _specs(specs: KovaSpec[], all: (title: string, message: string) => KovaSpec[]): KovaSpec[] {
    const out = new Set<string>(), entries: Entry[] = [];
    for (const spec of specs) { const entry = this.entry(spec); if (entry) entries.push(entry); else out.add(spec.path); }
    let problems = this.build(entries, out);
    if (problems) {
      // Those of a spec are its own: the others are built without it.
      const mine = problems.filter(problem => specs.some(spec => spec.path === problem.file));
      for (const spec of specs) {
        const its = mine.filter(problem => problem.file === spec.path);
        if (!its.length) continue;
        spec.broken ??= { title: 'compiles', message: `This spec doesn't compile:\n\n${its.map(problem => problem.text).join('\n\n')}`, line: its[0].line, column: its[0].column };
        out.add(spec.path);
      }
      if (mine.length) problems = this.build(entries.filter(entry => !out.has(entry.spec.path)), out);
      if (problems) return all('compiles', `${problems[0].file ? `${relativeFile(path.join(this.root, problems[0].file))}:${problems[0].line}:${problems[0].column}: ` : ''}The package of this spec doesn't compile:\n\n${problems.map(problem => problem.text).join('\n\n')}`);
    }
    this.keep();
    this.list(entries.map(entry => entry.spec).filter(spec => !spec.broken));
    return specs;
  }
  /** What a run that was killed has left goes. */
  keep() {
    const folder = path.dirname(this.program);
    makeFolder(folder);
    for (const [name] of N.fs.readdir(folder)) if (!isRunning(+name)) N.fs.remove(path.join(folder, name));
    N.fs.writeFile(this.program, this.built!, 'w', 0o777);
    this.built = undefined;
    programs.push(this.program);
  }

  /** What `main` needs to know of a spec is in its text: the function named after the file, and what it takes. */
  entry(spec: KovaSpec): Entry | undefined {
    const name = path.basename(spec.path, '_spec.kova'), text = read(spec.file), inside = path.dirname(spec.path).split('/');
    const wrong = (message: string): undefined => { spec.broken = { title: 'has tests', message }; };
    if (inside[0] !== 'src' || inside.length < 2) return wrong(`A spec in Kova stands in a folder under src/ of its package, not in ${path.dirname(spec.path)}.`);
    const found = new RegExp(`^pub fn ${name}\\(([^)]*)\\)\\s*!blinkrun::Failure`, 'm').exec(text), parts = found?.[1].split(',').map(part => part.trim()).filter(Boolean) ?? [];
    if (parts.length < 2 || parts.length > 3 || !/: blinkrun::Test$/.test(parts[0])) return wrong(`${path.basename(spec.path)} needs its function, named like the file:\n\n    pub fn ${name}(t: blinkrun::Test, io: std::Io) !blinkrun::Failure`);
    const [, changes, type] = parts.length === 3 ? /:\s*(mut\s+)?(.+)$/.exec(parts[1])! : [], [last, from] = (type ?? '').split('::').reverse();
    spec.given = !!type;
    return { spec, name, module: inside.slice(1).join('::'), given: type && last, givenModule: from && new RegExp(`^import ([\\w:]*\\b${from})$`, 'm').exec(text)?.[1], changes: !!changes };
  }

  /** Undefined when all is well. */
  build(entries: Entry[], out: Set<string>): Problem[] | undefined {
    this.gather(entries, out);
    const manifest = read(path.join(this.root, 'kova.toml')), around = surroundings(this.root, manifest, compiler());
    const mark = path.join(this.copy, 'built'), program = path.join(this.copy, 'kova-out', 'dev', 'specs');
    this.built = around ? marked(mark, program, around, this.given) : undefined;
    if (this.built) return undefined;
    // From here on until all is done there is none: a run may be cut short anywhere.
    N.fs.remove(mark);
    this.write();
    const result = spawnSync(compiler(), ['build', this.copy], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
    if (result.error) return [{ file: '', line: 0, column: 0, text: result.error.code === 'ENOENT' ? `There is no compiler of Kova: \`${compiler()}\` isn't on the PATH. The variable KOVA can name it.` : String(result.error.message) }];
    this.takeFormatted();
    if (result.status === 0) {
      this.built = N.fs.readFile(program);
      // What was changed around it meanwhile may be in the program or not.
      const now = around && surroundings(this.root, manifest, compiler());
      if (now && now.name === around.name && now.times === around.times) writeMark(mark, this.built, around, this.given);
      return undefined;
    }
    const blocks = `${result.stdout}\n${result.stderr}`.split(/\n(?=\S)/).map(block => block.trimEnd()), found: Problem[] = [];
    for (const block of blocks) {
      const at = /^(\S+?):(\d+):(\d+): error\[/.exec(block);
      if (!at) continue;
      // What isn't of this package is seen from the copy.
      const file = at[1].startsWith('..') ? path.relative(this.root, path.resolve(this.copy, at[1])) : at[1];
      found.push({ file, line: +at[2], column: +at[3], text: file + block.slice(at[1].length) });
    }
    return found.length ? found : [{ file: '', line: 0, column: 0, text: blocks.join('\n').trim() }];
  }
  gather(entries: Entry[], out: Set<string>) {
    const wanted = new Map<string, string>(), folders = new Set<string>();
    const walk = (folder: string) => {
      for (const [name, type] of N.fs.readdir(path.join(this.root, folder))) {
        const at = `${folder}/${name}`;
        if (type === 0o040000) walk(at); else if (type === 0o100000 && name.endsWith('.kova') && !name.endsWith('.test.kova') && !out.has(at)) { wanted.set(at, read(path.join(this.root, at))); folders.add(folder); }
      }
    };
    walk('src');
    // Modules whose specs `main` calls have to be public.
    const modules = [...new Set(entries.flatMap(entry => [entry.module, ...(entry.givenModule ? [entry.givenModule] : [])]))];
    const manifest = read(path.join(this.root, 'kova.toml'));
    this.name = /^name\s*=\s*"([^"]*)"/m.exec(manifest)?.[1] ?? '';
    const inPackage = modules.map(module => (module.startsWith(this.name + '::') ? module.slice(this.name.length + 2) : module)).filter(module => module !== this.name && folders.has('src/' + module.replaceAll('::', '/')));
    const head = manifest.replace(/^public\s*=\s*\[[^\]]*\]\n?/m, '').replace(/(\bpath\s*=\s*")([^"]*)"/g, (_, before, to) => `${before}${path.relative(this.copy, path.resolve(this.root, to))}"`);
    wanted.set('kova.toml', head.replace(/^(version\s*=.*)$/m, `$1\npublic  = [${[...new Set(inPackage)].map(module => `"${module}"`).join(', ')}]`));
    wanted.set('cmd/specs/main.kova', this.main(entries));
    this.given = wanted;
    // `begin` and `end` stand somewhere in the module of their type.
    for (const { spec, given, givenModule, module } of entries) if (given) {
      const own = `src/${(givenModule ?? module).replace(`${this.name}::`, '').replaceAll('::', '/')}/`;
      spec.asks = [...wanted].some(([at, text]) => at.startsWith(own) && !at.slice(own.length).includes('/') && /\.request\b(?!\()/.test(text));
    }
  }
  write() {
    const wanted = this.given;
    const stale = (folder: string) => {
      if (!exists(path.join(this.copy, folder))) return;
      for (const [name, type] of N.fs.readdir(path.join(this.copy, folder))) { const at = `${folder}/${name}`; if (type === 0o040000) stale(at); else if (!wanted.has(at)) N.fs.remove(path.join(this.copy, at)); }
    };
    stale('src');
    for (const [at, text] of wanted) { const to = path.join(this.copy, at); if (!exists(to) || read(to) !== text) writeFile(to, text); }
  }
  /** The compiler formats what it reads, as `kova build` does in any package. The places in its messages are those of the formatted text. */
  takeFormatted() {
    for (const [at, text] of this.given) {
      if (!at.startsWith('src/')) continue;
      const now = read(path.join(this.copy, at)), own = path.join(this.root, at);
      if (now === text || read(own) !== text) continue;
      writeFile(own, now);
      this.given.set(at, now);
      globalThis.process.stdout.write(`formatted  ${relativeFile(own)}\n`);
    }
  }
  main(entries: Entry[]): string {
    const names = new Map<string, string>();
    // Two modules with the same last name can't both have it here.
    const module = (full: string): string => { let name = names.get(full); if (!name) { name = full.split('::').at(-1)!; while ([...names.values()].includes(name)) name += '_too'; names.set(full, name); } return name; };
    const full = (name: string) => (name.startsWith(this.name + '::') || name.startsWith('blinkrun') ? name : `${this.name}::${name}`);
    const rows = entries.map((entry, i) => ({ file: JSON.stringify(entry.spec.path), call: `${module(full(entry.module))}::${entry.name}`, type: entry.given && `${module(entry.givenModule ?? full(entry.module))}::${entry.given}`, field: `given_${i}`, changes: entry.changes }));
    const having = rows.filter(row => row.type);
    const fn = (head: string, all: typeof rows, body: (row: (typeof rows)[0]) => string, end = '') => `fn ${head} {\n${all.map(row => `    if file == ${row.file} {\n        ${body(row)}\n    }\n`).join('')}${end}}\n`;
    const none = (head: string) => fn(head.replace(/\bfile: String/, '_: String').replace(', t: blink', ', _: blink').replace(', io: std::Io', ', _: std::Io').replace(', saved: String', ', _: String'), [], () => '');
    const some = (head: string, body: (row: (typeof rows)[0]) => string) => (having.length ? fn(head, having, body) : none(head));
    const imports = [...names].map(([from, name]) => `import ${from}${from.split('::').at(-1) === name ? '' : ` as ${name}`}`);
    const fallible = '!blinkrun::Failure', takes = `file: String, t: blinkrun::Test, io: std::Io) ${fallible}`;
    return `// Written by \`blinkrun test\`.
${[...imports, 'import blinkrun', 'import std'].sort().join('\n')}

struct Specs implements blinkrun::Specs {
${having.map(row => `    ${row.field}: ${row.type},\n`).join('')}}

${[
    fn(`(s: mut Specs)->play(${takes}`, rows, row => `return try ${row.call}(t, ${row.type ? `${row.changes ? 'mut ' : ''}s.${row.field}, ` : ''}io)`),
    some(`(s: mut Specs)->begin(${takes}`, row => `return try s.${row.field}->begin(t, io)`),
    some(`(s: mut Specs)->end(${takes}`, row => `return try s.${row.field}->end(t, io)`),
    some(`(s: mut Specs)->load(file: String, saved: String) ${fallible}`, row => `s.${row.field} = try blinkrun::read_given<${row.type}>(saved)`),
    having.length ? fn('(s: Specs).saved(file: String) String', having, row => `return blinkrun::write_given(s.${row.field})`, '    return "null"\n') : 'fn (_: Specs).saved(_: String) String {\n    return "null"\n}\n',
  ].join('\n')}
fn main(io: std::Io) ${fallible} {
    var specs = Specs{${having.map(row => `\n        ${row.field}: try blinkrun::read_given<${row.type}>("{}"),`).join('')}${having.length ? '\n    ' : ''}}
    let files = List<String>.from([
${rows.map(row => `        ${row.file},\n`).join('')}    ])
    try blinkrun::run(mut specs, files, io)
}
`;
  }

  /** The program goes through each spec once. If it ends in one, that one is broken, and it goes on after it. */
  list(specs: KovaSpec[]) {
    const { program } = this, left = new Map(specs.map(spec => [spec.path, spec]));
    let after = '';
    while (left.size) {
      const result = spawnSync(program, [], { encoding: 'utf8', input: `${JSON.stringify({ do: 'list', file: after })}\n{"do":"quit"}\n`, timeout: 10000, killSignal: 'SIGKILL' });
      let at: KovaSpec | undefined, whole = false;
      for (const line of String(result.stdout).split('\n')) {
        if (line[0] !== '\x1e') continue;
        const said = JSON.parse(line.slice(1));
        if (said.listed) whole = true;
        else if (said.file !== undefined) { at = left.get(said.file); left.delete(said.file); after = said.file; if (at) at.program = program; }
        else if (said.broken !== undefined && at) at.broken = { title: 'tells its tests', message: `Outside of its tests this spec failed: ${said.broken}` };
        else at?.told.push(said);
      }
      if (whole) break;
      const why = String(result.stderr).trim() || (result.signal ? 'it took more than 10 seconds' : `exit ${result.status}`);
      // Of the places, those in the package.
      const [first, ...places] = why.split('\n'), here = places.filter(place => /^\s+in .*\ssrc\//.test(place)), where = /(src\/\S+):(\d+):(\d+)$/.exec(here.find(place => at && place.includes(at.path)) ?? '');
      const broken = { title: 'tells its tests', message: `The program ended while this spec told its tests:\n\n${[first, ...here].join('\n')}`, line: where ? +where[2] : undefined, column: where ? +where[3] : undefined };
      if (at) at.broken = broken; else { for (const spec of left.values()) spec.broken = broken; return; }
    }
    for (const spec of specs) if (!spec.broken) this.look(spec);
  }
  look(spec: KovaSpec) {
    const titles = new Set<string>();
    let group = '';
    for (const { describe, test } of spec.told) {
      if (describe !== undefined) group = describe;
      if (test === undefined) continue;
      const title = group ? `${group} › ${test}` : test;
      if (titles.has(title)) { spec.broken = { title: 'has a name for each test', message: `Two tests are called "${title}". A block is found by its name: each needs its own.` }; return; }
      titles.add(title);
    }
    if (!titles.size) spec.broken = { title: 'has tests', message: 'This spec has no `if t.it("…", io) { … }`.' };
  }
}
