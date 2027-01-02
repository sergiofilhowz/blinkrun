/** The library that specs in Kova import, packages/blinkrun. It is in the program, and `blinkrun kova-library` writes it where a package can depend on
 *  it: Kova takes dependencies from folders only. A package that has another one than this program is told so. */
import * as path from '../node/path.ts';
import { kovaFiles } from './kova_files.ts';
import { exists, relativeFile, writeFile } from './util.ts';

const N = globalThis.__blinkrun;
const mark = '# Written by `blinkrun kova-library`';
const read = (file: string): string => N.text.decode(N.fs.readFile(file), 'utf8');
const ours = (name: string): string => N.libraryFile(`../../blinkrun/src/${name}`)!;

/** The nearest folder with a `kova.toml`, from here up; `/` when there is none. */
export function packageOf(folder: string): string {
  while (folder !== '/' && !exists(path.join(folder, 'kova.toml'))) folder = path.dirname(folder);
  return folder;
}
/** The folder that a package's `kova.toml` names for `blinkrun`. */
export function libraryOf(root: string): string | undefined {
  const named = /^\s*blinkrun\s*=\s*\{[^}]*\bpath\s*=\s*"([^"]*)"/m.exec(read(path.join(root, 'kova.toml')))?.[1];
  return named === undefined ? undefined : path.resolve(root, named);
}
const versionIn = (folder: string): string => /^version\s*=\s*"([^"]*)"/m.exec(read(path.join(folder, 'kova.toml')))?.[1] ?? '?';
const isSame = (folder: string): boolean => kovaFiles.every(name => { const file = path.join(folder, 'src', name); return exists(file) && read(file) === ours(name); });

/** Why the specs of a package can't be built with this program, if that is because of the library. */
export function libraryProblem(root: string): string | undefined {
  const folder = libraryOf(root), at = relativeFile(root) || '.';
  if (!folder) return `kova.toml of this package doesn't name the library for specs. \`blinkrun kova-library\`, run in ${at}, writes it and says what to add.`;
  if (!exists(path.join(folder, 'kova.toml'))) return `There is no library for specs in ${relativeFile(folder)}, which kova.toml names. \`blinkrun kova-library\`, run in ${at}, writes it.`;
  if (isSame(folder)) return undefined;
  const version = versionIn(folder);
  return `The library for specs in ${relativeFile(folder)} is ${version === N.version ? `not the one of this Blinkrun: it says ${version} too, and its text is another` : `of Blinkrun ${version}, and this is Blinkrun ${N.version}`}. \`blinkrun kova-library\`, run in ${at}, writes the one that belongs to it.`;
}

/** `blinkrun kova-library [folder]`: what it did, in a sentence or two. */
export function writeLibrary(given?: string): string {
  const root = packageOf(path.resolve('.')), named = root === '/' ? undefined : libraryOf(root);
  if (!given && root === '/') throw new Error('There is no kova.toml here or in a folder above. Name the folder that the library goes to: blinkrun kova-library <folder>');
  const folder = given ? path.resolve(given) : named ?? path.join(root, 'blinkrun'), at = relativeFile(folder), manifest = path.join(folder, 'kova.toml');
  const isThere = exists(folder) && N.fs.readdir(folder).length > 0, before = isThere && exists(manifest) ? versionIn(folder) : undefined;
  if (isThere && !(before && read(manifest).startsWith(mark))) throw new Error(`${at} has something else in it than a library that Blinkrun wrote. It stays as it is.`);
  const same = isThere && before === N.version && isSame(folder);
  if (!same) {
    writeFile(manifest, `${mark}, from Blinkrun ${N.version}. It writes this folder anew: change nothing here.\nname    = "blinkrun"\nversion = "${N.version}"\n`);
    for (const name of kovaFiles) writeFile(path.join(folder, 'src', name), ours(name));
    for (const [name] of N.fs.readdir(path.join(folder, 'src'))) if (!kovaFiles.includes(name)) N.fs.remove(path.join(folder, 'src', name));
  }
  const done = same ? `The library for specs in Kova in ${at} is of Blinkrun ${N.version} already.` : before && before !== N.version ? `The library for specs in Kova in ${at} was of Blinkrun ${before}. Now it is of ${N.version}.` : `Wrote the library for specs in Kova of Blinkrun ${N.version} to ${at}.`;
  return root === '/' || named ? done : `${done}\nAdd it to ${relativeFile(path.join(root, 'kova.toml'))}:\n\n[deps]\nblinkrun = { path = "${path.relative(root, folder)}" }`;
}
