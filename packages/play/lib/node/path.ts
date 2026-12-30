// POSIX paths only: the binary runs on Linux and macOS. `win32` is the same object, so that packages which only look at it load.
import { argumentError } from './errors.ts';

function text(value: any, name: string) {
  if (typeof value !== 'string') throw argumentError(name, 'of type string', value);
}

/** Resolves `.` and `..`; `absolute` paths have nothing above them. */
function normalizeSegments(path: string, absolute: boolean): string {
  if (!path.includes('.') && !path.includes('//')) return path.startsWith('/') ? path.slice(1) : path;
  const out: string[] = [];
  for (const part of path.split('/')) {
    if (part === '' || part === '.') continue;
    if (part !== '..') out.push(part);
    else if (out.length && out[out.length - 1] !== '..') out.pop();
    else if (!absolute) out.push('..');
  }
  return out.join('/');
}

export function normalize(path: string): string {
  text(path, 'path');
  if (path === '') return '.';
  const absolute = path[0] === '/', trailing = path[path.length - 1] === '/';
  let result = normalizeSegments(path, absolute);
  if (result === '' && !absolute) result = '.';
  if (trailing && result !== '' && result[result.length - 1] !== '/') result += '/';
  return absolute ? '/' + result : result;
}

export function resolve(...parts: string[]): string {
  let path = '';
  for (let i = parts.length - 1; i >= -1 && path[0] !== '/'; i--) {
    const part = i >= 0 ? parts[i] : (globalThis as any).process.cwd();
    text(part, `paths[${i}]`);
    if (part !== '') path = path === '' ? part : part + '/' + path;
  }
  const absolute = path[0] === '/';
  let result = normalizeSegments(path, absolute);
  if (result.endsWith('/')) result = result.slice(0, -1);
  return absolute ? '/' + result : result || '.';
}

export function join(...parts: string[]): string {
  let joined = '';
  for (const part of parts) {
    text(part, 'path');
    if (part !== '') joined += joined === '' ? part : '/' + part;
  }
  return joined === '' ? '.' : normalize(joined);
}

export function isAbsolute(path: string): boolean {
  text(path, 'path');
  return path[0] === '/';
}

export function relative(from: string, to: string): string {
  text(from, 'from');
  text(to, 'to');
  if (from === to) return '';
  from = resolve(from);
  to = resolve(to);
  if (from === to) return '';
  const a = from === '/' ? [] : from.slice(1).split('/'), b = to === '/' ? [] : to.slice(1).split('/');
  let same = 0;
  while (same < a.length && same < b.length && a[same] === b[same]) same++;
  return [...new Array(a.length - same).fill('..'), ...b.slice(same)].join('/');
}

export function dirname(path: string): string {
  text(path, 'path');
  let end = path.length;
  while (end > 1 && path[end - 1] === '/') end--;
  const slash = path.lastIndexOf('/', end - 1);
  if (slash === -1) return '.';
  return slash === 0 ? '/' : slash === 1 && path[0] === '/' ? '//' : path.slice(0, slash);
}

export function basename(path: string, suffix?: string): string {
  text(path, 'path');
  let end = path.length;
  while (end > 0 && path[end - 1] === '/') end--;
  const base = path.slice(path.lastIndexOf('/', end - 1) + 1, end);
  return suffix !== undefined && base !== suffix && base.endsWith(suffix) ? base.slice(0, -suffix.length) : base;
}

export function extname(path: string): string {
  const base = basename(path), dot = base.lastIndexOf('.');
  return dot <= 0 || base === '..' ? '' : base.slice(dot);
}

export function parse(path: string) {
  text(path, 'path');
  const root = path[0] === '/' ? '/' : '', base = basename(path), ext = extname(path);
  const directory = dirname(path);
  return { root, dir: directory === '.' && !path.startsWith('.') ? root : directory === '.' && !path.includes('/') ? '' : directory, base, ext, name: ext ? base.slice(0, -ext.length) : base };
}

export function format(parts: any): string {
  const directory = parts.dir || parts.root;
  const base = parts.base || (parts.name ?? '') + (parts.ext ? (parts.ext[0] === '.' ? '' : '.') + parts.ext : '');
  return !directory ? base : directory === parts.root ? directory + base : directory + '/' + base;
}

/** Playwright's own glob, which Node's `matchesGlob` agrees with for common patterns. */
export function matchesGlob(path: string, pattern: string): boolean {
  return new RegExp('^' + pattern.replace(/[.+^$()|[\]\\]/g, '\\$&').replace(/\*\*\/|\*\*|\*|\?/g, m => (m === '**/' ? '(?:.*/)?' : m === '**' ? '.*' : m === '*' ? '[^/]*' : '[^/]')) + '$').test(path);
}

export const sep = '/';
export const delimiter = ':';
export const toNamespacedPath = (path: string) => path;
const path: any = { sep, delimiter, normalize, resolve, join, isAbsolute, relative, dirname, basename, extname, parse, format, matchesGlob, toNamespacedPath, _makeLong: toNamespacedPath };
path.posix = path;
path.win32 = path;
export const posix = path;
export const win32 = path;
export default path;
