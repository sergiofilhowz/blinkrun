// Which file a specifier means, and what kind of module it is: Node's rules, with what Playwright's loader adds
// (TypeScript, extensions left out, `paths` of tsconfig). The native half only compiles and links.

import { fileURLToPath, fileUrl } from './url.ts';
import * as path from './path.ts';
import { codeError } from './errors.ts';

const N = globalThis.__blinkrun, fs = N.fs;
const directory = 16384, kind = 61440;

/** Node's modules, and the library's file for each. */
const builtins: Record<string, string> = {
  assert: 'assert', 'assert/strict': 'assert_strict', async_hooks: 'async_hooks', buffer: 'buffer', child_process: 'child_process', console: 'console', constants: 'constants', crypto: 'crypto',
  diagnostics_channel: 'diagnostics_channel', dns: 'dns', 'dns/promises': 'dns_promises', events: 'events', fs: 'fs', 'fs/promises': 'fs_promises', http: 'http', https: 'https', module: 'module',
  net: 'net', os: 'os', path: 'path', 'path/posix': 'path', 'path/win32': 'path', perf_hooks: 'perf_hooks', process: 'process', punycode: 'punycode', querystring: 'querystring', readline: 'readline',
  'readline/promises': 'readline', stream: 'stream', 'stream/promises': 'stream_promises', 'stream/web': 'stream_web', string_decoder: 'string_decoder', sys: 'util', timers: 'timers', 'timers/promises': 'timers_promises',
  tls: 'tls', tty: 'tty', url: 'url', util: 'util', 'util/types': 'util_types', v8: 'v8', vm: 'vm', worker_threads: 'worker_threads', zlib: 'zlib',
};
export const builtinModules = Object.keys(builtins);
const missing = ['cluster', 'dgram', 'domain', 'http2', 'inspector', 'inspector/promises', 'repl', 'trace_events', 'wasi', 'test', 'sqlite', 'sea'];
function builtinFile(specifier: string): string | null {
  const plain = specifier.startsWith('node:') ? specifier.slice(5) : specifier;
  if (Object.hasOwn(builtins, plain)) return `blinkrun:node/${builtins[plain]}.ts`;
  if (missing.includes(plain) && (specifier.startsWith('node:') || plain !== 'test')) return 'blinkrun:node/missing.ts?' + plain;
  if (specifier.startsWith('node:')) throw codeError(Error, 'ERR_UNKNOWN_BUILTIN_MODULE', `No such built-in module: ${specifier}`);
  return null;
}
export const isBuiltin = (name: string) => { try { return builtinFile(name) !== null; } catch { return false; } };
/** What `require('events')` gives: the default export when there is one. */
export function builtin(name: string): any {
  const file = builtinFile(name);
  if (!file) return undefined;
  const namespace = N.requireModule(file.split('?')[0]);
  return file.includes('?') ? namespace.missing(name) : namespace.default ?? namespace;
}

/** The library stands in for these packages, wherever they are asked for from. */
const own: Record<string, string> = {
  '@playwright/test': 'index.ts', 'playwright/test': 'index.ts', playwright: 'index.ts', 'playwright-core': 'index.ts', 'playwright-chromium': 'index.ts', '@playwright/test/reporter': 'empty.ts', 'playwright/types/test': 'empty.ts',
};

// ---- files, asked once
const statCache = new Map<string, 0 | 1 | 2>();
/** 0: nothing, 1: a file, 2: a directory */
function kindOf(file: string): 0 | 1 | 2 {
  let result = statCache.get(file);
  if (result === undefined) {
    let stat = null;
    try { stat = fs.stat(file, true); } catch {}
    result = !stat ? 0 : (stat.mode & kind) === directory ? 2 : 1;
    statCache.set(file, result);
  }
  return result;
}
const isFile = (file: string) => kindOf(file) === 1;
export const readText = (file: string): string => { const text = N.text.decode(fs.readFile(file), 'utf8'); return text.charCodeAt(0) === 0xfeff ? text.slice(1) : text; };
/** Files that a test run wrote may be asked for again. */
export const forgetFiles = () => { statCache.clear(); };

const packageCache = new Map<string, any>();
/** The nearest package.json at or above a directory: {directory, type, main, exports, imports, name} */
function packageScope(from: string): any {
  let scope = packageCache.get(from);
  if (scope !== undefined) return scope;
  scope = from.endsWith('/node_modules') ? null : readPackage(from);
  if (!scope) { const parent = path.dirname(from); scope = parent === from ? null : packageScope(parent); }
  packageCache.set(from, scope);
  return scope;
}
const packages = new Map<string, any>();
function readPackage(folder: string): any {
  let result = packages.get(folder);
  if (result === undefined) {
    const file = folder === '/' ? '/package.json' : folder + '/package.json';
    if (!isFile(file)) result = null;
    else {
      let json: any;
      try { json = JSON.parse(readText(file)); } catch (error: any) { throw codeError(Error, 'ERR_INVALID_PACKAGE_CONFIG', `Invalid package config ${file}. ${error.message}`); }
      result = { directory: folder, name: json.name, type: json.type, main: json.main, exports: json.exports, imports: json.imports };
    }
    packages.set(folder, result);
  }
  return result;
}

const typescriptFiles = /\.[cm]?tsx?$/;
/** Playwright: an ES module by its extension, or by the package it is in. */
export function isModuleFile(file: string): boolean {
  if (/\.m[jt]s$/.test(file)) return true;
  if (!/\.[jt]sx?$/.test(file)) return false;
  return packageScope(path.dirname(file))?.type === 'module';
}

const guesses = ['.js', '.ts', '.tsx', '.jsx', '.json', '.node', '.mjs', '.cjs', '.mts', '.cts'];
/** The file for a path whose extension may be left out, or written as `.js` for a `.ts`. */
function complete(file: string, folders = true): string | null {
  const known = kindOf(file);
  if (known === 1 && !file.endsWith('/')) return file;
  const script = /\.([cm]?)jsx?$/.exec(file);
  if (script) for (const extension of [`.${script[1]}ts`, `.${script[1]}tsx`]) { const other = file.slice(0, script.index) + extension; if (isFile(other)) return other; }
  if (!file.endsWith('/')) for (const extension of guesses) if (isFile(file + extension)) return file + extension;
  if (known !== 2 || !folders) return null;
  const folder = file.replace(/\/+$/, ''), manifest = readPackage(folder);
  if (typeof manifest?.main === 'string') { const main = complete(path.join(folder, manifest.main), false) ?? completeIndex(path.join(folder, manifest.main)); if (main) return main; }
  return completeIndex(folder);
}
function completeIndex(folder: string): string | null {
  for (const extension of guesses) if (isFile(folder + '/index' + extension)) return folder + '/index' + extension;
  return null;
}

// ---- package exports
type Conditions = Set<string>;
const importConditions: Conditions = new Set(['node', 'import', 'module-sync', 'node-addons']);
const requireConditions: Conditions = new Set(['node', 'require', 'module-sync', 'node-addons']);

function target(folder: string, value: any, star: string | null, conditions: Conditions, internal: boolean, from: string): string | null | undefined {
  if (typeof value === 'string') {
    if (!value.startsWith('./')) {
      if (!internal || value.startsWith('../') || value.startsWith('/')) throw codeError(Error, 'ERR_INVALID_PACKAGE_TARGET', `Invalid "exports" target ${JSON.stringify(value)} defined in the package config ${folder}/package.json`);
      return bare(star === null ? value : value.replaceAll('*', star), folder + '/', conditions);
    }
    return path.join(folder, star === null ? value : value.replaceAll('*', star));
  }
  if (Array.isArray(value)) {
    let last: any;
    for (const item of value) { try { last = target(folder, item, star, conditions, internal, from); } catch { continue; } if (last) return last; }
    return last;
  }
  if (value === null) return null;
  if (typeof value === 'object') {
    for (const key of Object.keys(value)) {
      if (key !== 'default' && !conditions.has(key)) continue;
      const found = target(folder, value[key], star, conditions, internal, from);
      if (found !== undefined) return found;
    }
  }
  return undefined;
}
function lookup(folder: string, table: any, key: string, conditions: Conditions, internal: boolean, from: string): string | null | undefined {
  if (Object.hasOwn(table, key) && !key.includes('*') && !key.endsWith('/')) return target(folder, table[key], null, conditions, internal, from);
  let best = '', star = '';
  for (const pattern of Object.keys(table)) {
    const at = pattern.indexOf('*');
    if (at < 0 || !key.startsWith(pattern.slice(0, at))) continue;
    const tail = pattern.slice(at + 1);
    if (key.length < pattern.length - 1 || !key.endsWith(tail)) continue;
    const bestAt = best.indexOf('*');
    if (best && (bestAt > at || (bestAt === at && best.length >= pattern.length))) continue;
    best = pattern;
    star = key.slice(at, key.length - tail.length);
  }
  return best ? target(folder, table[best], star, conditions, internal, from) : undefined;
}

function split(specifier: string): [name: string, rest: string] {
  const slash = specifier.indexOf('/', specifier[0] === '@' ? specifier.indexOf('/') + 1 : 0);
  return slash < 0 ? [specifier, ''] : [specifier.slice(0, slash), specifier.slice(slash)];
}
function fromPackage(folder: string, name: string, rest: string, conditions: Conditions, from: string): string | null {
  const manifest = readPackage(folder);
  if (manifest?.exports !== undefined && manifest.exports !== null) {
    let table = manifest.exports;
    if (typeof table === 'string' || Array.isArray(table) || !Object.keys(table)[0]?.startsWith('.')) table = { '.': table };
    const found = lookup(folder, table, '.' + rest, conditions, false, from);
    if (!found) throw codeError(Error, 'ERR_PACKAGE_PATH_NOT_EXPORTED', rest ? `Package subpath '.${rest}' is not defined by "exports" in ${folder}/package.json` : `No "exports" main defined in ${folder}/package.json`);
    return isFile(found) ? found : complete(found);
  }
  void name;
  return complete(folder + rest);
}
function bare(specifier: string, from: string, conditions: Conditions): string {
  const known = builtinFile(specifier);
  if (known) return known;
  const [name, rest] = split(specifier);
  let folder = from.endsWith('/') ? from.slice(0, -1) : path.dirname(from);
  const scope = packageScope(folder);
  if (scope?.name === name && scope.exports) { const found = fromPackage(scope.directory, name, rest, conditions, from); if (found) return found; }
  for (;;) {
    if (!folder.endsWith('/node_modules')) {
      const candidate = (folder === '/' ? '' : folder) + '/node_modules/' + name;
      if (kindOf(candidate) === 2) { const found = fromPackage(candidate, name, rest, conditions, from); if (found) return found; }
      else if (!rest) { const file = complete(candidate, false); if (file) return file; }
    }
    const parent = path.dirname(folder);
    if (parent === folder) break;
    folder = parent;
  }
  return '';
}

// ---- tsconfig: `paths` and `baseUrl`, for TypeScript files outside node_modules (and JavaScript with allowJs)
interface Tsconfig { base?: string; paths: [prefix: string, suffix: string | null, values: string[]][]; allowJs: boolean }
const tsconfigs = new Map<string, Tsconfig | null>();
let onlyTsconfig: string | undefined;
export const useTsconfig = (file: string | undefined) => { onlyTsconfig = file; tsconfigs.clear(); };

function parseLoose(text: string): any {
  let out = '';
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (c === '"') { const start = i; for (i++; text[i] !== '"' && i < text.length; i++) if (text[i] === '\\') i++; out += text.slice(start, i + 1); }
    else if (c === '/' && text[i + 1] === '/') { while (i < text.length && text[i] !== '\n') i++; out += '\n'; }
    else if (c === '/' && text[i + 1] === '*') i = text.indexOf('*/', i + 2) + 1 || text.length;
    else out += c;
  }
  return JSON.parse(out.replace(/,(\s*[}\]])/g, '$1'));
}
function readTsconfig(file: string, seen: string[] = []): { options: any; base?: string; pathsBase?: string } | null {
  if (!isFile(file) || seen.includes(file)) return null;
  let json: any;
  try { json = parseLoose(readText(file)); } catch { return null; }
  let result: any = { options: {} };
  const folder = path.dirname(file);
  for (const parent of json.extends === undefined ? [] : [json.extends].flat()) {
    const found = parent.startsWith('.') || parent.startsWith('/') ? path.resolve(folder, parent) : bareTsconfig(parent, folder);
    const inherited = found && (readTsconfig(found, [...seen, file]) ?? readTsconfig(found + '.json', [...seen, file]) ?? readTsconfig(found + '/tsconfig.json', [...seen, file]));
    if (inherited) result = { options: { ...result.options, ...inherited.options }, base: inherited.base ?? result.base, pathsBase: inherited.pathsBase ?? result.pathsBase };
  }
  const options = json.compilerOptions ?? {};
  Object.assign(result.options, options);
  if (options.baseUrl !== undefined) result.base = path.resolve(folder, options.baseUrl);
  if (options.paths) result.pathsBase = folder;
  result.references = json.references;
  return result;
}
function bareTsconfig(specifier: string, folder: string): string {
  for (let at = folder; ; at = path.dirname(at)) { const file = at + '/node_modules/' + specifier; if (kindOf(file) || isFile(file + '.json')) return file; if (at === '/') return ''; }
}
function tsconfigFor(folder: string): Tsconfig | null {
  const key = onlyTsconfig ?? folder;
  let result = tsconfigs.get(key);
  if (result !== undefined) return result;
  let file = onlyTsconfig;
  if (!file) for (const name of ['tsconfig.json', 'jsconfig.json']) if (isFile(folder + '/' + name)) { file = folder + '/' + name; break; }
  if (!file) {
    const parent = path.dirname(folder);
    result = parent === folder ? null : tsconfigFor(parent);
  } else {
    const read: any = readTsconfig(file);
    result = null;
    if (read) {
      const base = read.base ?? read.pathsBase;
      result = {
        base: read.base, allowJs: !!read.options.allowJs || file.endsWith('jsconfig.json'),
        paths: Object.entries(read.options.paths ?? {}).map(([key, values]: any) => { const at = key.indexOf('*'); return [at < 0 ? key : key.slice(0, at), at < 0 ? null : key.slice(at + 1), values.map((v: string) => path.resolve(base, v))]; }),
      };
    }
  }
  tsconfigs.set(key, result);
  return result;
}
function mapped(specifier: string, from: string): string | null {
  if (from.includes('/node_modules/')) return null;
  const config = tsconfigFor(path.dirname(from));
  if (!config || (!typescriptFiles.test(from) && !config.allowJs)) return null;
  let best: { length: number; values: string[]; star: string } | null = null;
  for (const [prefix, suffix, values] of config.paths) {
    if (suffix === null) { if (specifier === prefix) { best = { length: Infinity, values, star: '' }; break; } continue; }
    if (!specifier.startsWith(prefix) || !specifier.endsWith(suffix) || specifier.length < prefix.length + suffix.length) continue;
    if (!best || prefix.length > best.length) best = { length: prefix.length, values, star: specifier.slice(prefix.length, specifier.length - suffix.length) };
  }
  for (const value of best?.values ?? []) { const file = complete(value.replace('*', best!.star)); if (file) return file; }
  return config.base ? complete(path.resolve(config.base, specifier)) : null;
}

// ---- resolution
const resolved = new Map<string, string>();
function fail(specifier: string, from: string, isImport: boolean): never {
  if (isImport) {
    const relative = /^(\.{0,2}\/|file:)/.test(specifier);
    const what = relative ? `module '${path.resolve(path.dirname(from), specifier.startsWith('file:') ? fileURLToPath(specifier) : specifier)}'` : `package '${split(specifier)[0]}'`;
    throw codeError(Error, 'ERR_MODULE_NOT_FOUND', `Cannot find ${what} imported from ${from}`);
  }
  const error: any = new Error(`Cannot find module '${specifier}'\nRequire stack:\n- ${from}`);
  error.code = 'MODULE_NOT_FOUND';
  error.requireStack = [from];
  throw error;
}
/** The file, or a `blinkrun:` URL. */
export function resolveFile(specifier: string, from: string, isImport: boolean): string {
  if (Object.hasOwn(own, specifier)) return 'blinkrun:' + own[specifier];
  const key = (isImport ? 'i' : 'r') + specifier + '\0' + (specifier[0] === '.' ? path.dirname(from) : from);
  const before = resolved.get(key);
  if (before) return before;
  const conditions = isImport ? importConditions : requireConditions;
  let file: string | null = null;
  if (specifier.startsWith('file:')) { const url = specifier.replace(/[?#].*$/, ''); file = complete(fileURLToPath(url)); }
  else if (specifier[0] === '/') file = complete(specifier);
  else if (/^\.\.?(\/|$)/.test(specifier)) file = complete(path.join(path.dirname(from), specifier) + (specifier.endsWith('/') ? '/' : ''));
  else if (specifier[0] === '#') {
    const scope = packageScope(path.dirname(from));
    const found = scope?.imports && lookup(scope.directory, scope.imports, specifier, conditions, true, from);
    if (!found) throw codeError(TypeError, 'ERR_PACKAGE_IMPORT_NOT_DEFINED', `Package import specifier "${specifier}" is not defined${scope ? ` in package ${scope.directory}/package.json` : ''} imported from ${from}`);
    file = found.startsWith('blinkrun:') ? found : complete(found);
  } else file = mapped(specifier, from) ?? bare(specifier, from, conditions);
  if (!file) fail(specifier, from, isImport);
  // Node knows a module by its real path: pnpm's links lead to one copy.
  if (file[0] === '/') { try { file = fs.realpath(file); } catch {} }
  resolved.set(key, file);
  return file;
}

// ---- CommonJS
export function Module(this: any, id: string, parent?: any) {
  this.id = id;
  this.path = path.dirname(id);
  this.exports = {};
  this.filename = id;
  this.loaded = false;
  this.children = [];
  this.paths = nodeModulePaths(this.path);
  Object.defineProperty(this, 'parent', { value: parent, writable: true, configurable: true });
}
const nodeModulePaths = (from: string): string[] => {
  const out: string[] = [];
  for (let at = from; ; at = path.dirname(at)) { if (!at.endsWith('/node_modules')) out.push((at === '/' ? '' : at) + '/node_modules'); if (at === '/') return out; }
};
const cache: Record<string, any> = Object.create(null);
let main: any;

function load(module: any, file: string) {
  if (file.endsWith('.json')) {
    try { module.exports = JSON.parse(readText(file)); } catch (error: any) { error.message = `${file}: ${error.message}`; throw error; }
  } else if (file.endsWith('.node')) {
    throw codeError(Error, 'ERR_DLOPEN_FAILED', `Native addons can't be loaded: ${file}`);
  } else if (isModuleFile(file)) {
    const namespace = N.requireModule(fileUrl(file));
    module.exports = Object.hasOwn(namespace, 'module.exports') ? namespace['module.exports'] : namespace;
  } else {
    const typescript = typescriptFiles.test(file);
    let source = readText(file);
    if (source.startsWith('#!')) source = '//' + source;
    // Playwright gives ES syntax to any file outside node_modules, whatever its package says.
    if (typescript || !file.includes('/node_modules/')) if (usesModuleSyntax(source)) { module.exports = N.requireModule(fileUrl(file)); return; }
    const run = N.compileFunction(source, file, ['exports', 'require', 'module', '__filename', '__dirname'], typescript);
    run.call(module.exports, module.exports, makeRequire(file, module), module, file, module.path);
  }
}
export function requireFile(file: string, parent?: any): any {
  const known = cache[file];
  if (known) return known.exports;
  if (file.startsWith('blinkrun:')) return file.startsWith('blinkrun:node/') ? builtinByUrl(file) : ownPackage(file);
  const module = new (Module as any)(file, parent);
  cache[file] = module;
  main ??= module;
  let done = false;
  try { load(module, file); module.loaded = done = true; } finally { if (!done) delete cache[file]; }
  return module.exports;
}
function builtinByUrl(file: string) {
  const [name, query] = file.split('?'), namespace = N.requireModule(name);
  return query ? namespace.missing(query) : namespace.default ?? namespace;
}
const ownPackages = new Map<string, any>();
/** `require('@playwright/test')`: the test function with everything else on it, as the package has it. */
function ownPackage(file: string) {
  let result = ownPackages.get(file);
  if (!result) {
    const namespace = N.requireModule(file);
    result = {};
    for (const key of Object.keys(namespace)) Object.defineProperty(result, key, { enumerable: true, get: () => namespace[key] });
    Object.defineProperty(result, '__esModule', { value: true });
    ownPackages.set(file, result);
  }
  return result;
}
export function makeRequire(from: string, module?: any): any {
  const require: any = (id: any) => {
    if (typeof id !== 'string') throw codeError(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "id" argument must be of type string. Received ' + typeof id);
    return requireFile(resolveFile(id, from, false), module);
  };
  require.resolve = (id: string, options?: any) => {
    if (isBuiltin(id)) return id;
    for (const base of options?.paths ?? []) { try { return resolveFile(id, path.join(base, 'x'), false); } catch {} }
    if (options?.paths) fail(id, from, false);
    return resolveFile(id, from, false);
  };
  require.resolve.paths = () => nodeModulePaths(path.dirname(from));
  require.cache = cache;
  require.main = main;
  require.extensions = Module._extensions;
  return require;
}
export function createRequire(from: any): any {
  const file = typeof from === 'object' || String(from).startsWith('file:') ? fileURLToPath(from) : from;
  return makeRequire(file);
}
Object.assign(Module, { Module, builtinModules, isBuiltin, createRequire, _cache: cache, _extensions: { '.js': () => {}, '.json': () => {}, '.node': () => {} }, _nodeModulePaths: nodeModulePaths, _resolveFilename: (id: string, parent: any) => (isBuiltin(id) ? id : resolveFile(id, parent?.filename ?? path.resolve('x'), false)), _load: (id: string, parent: any) => requireFile(resolveFile(id, parent?.filename ?? path.resolve('x'), false), parent), register() {}, registerHooks: () => ({ deregister() {} }), syncBuiltinESMExports() {}, findSourceMap() {}, enableCompileCache: () => ({ status: 3 }), stripTypeScriptTypes: (s: string) => s });
Module.prototype.require = function (this: any, id: string) { return requireFile(resolveFile(id, this.filename, false), this); };
export declare namespace Module { const _extensions: any; }

// ---- ES modules
/** `import` or `export` at the start of a line, outside comments and strings as far as a line tells. */
export function usesModuleSyntax(source: string): boolean {
  if (!/\b(import|export)\b/.test(source)) return false;
  return /^\s*(?:import\s*(?:[\w$*{'"]|type\b)|export\s*(?:[*{]|default\b|const\b|let\b|var\b|function\b|async\b|class\b|enum\b|type\b|interface\b|abstract\b|declare\b|namespace\b))/m.test(source.replace(/\/\*[\s\S]*?\*\//g, ''));
}

/** The names a CommonJS file exports as far as its text tells: what Node's cjs-module-lexer finds. */
function exportedNames(file: string, seen: Set<string>): Set<string> {
  const names = new Set<string>();
  if (seen.has(file) || file.startsWith('blinkrun:')) return names;
  seen.add(file);
  if (file.endsWith('.json') || file.endsWith('.node') || isModuleFile(file)) return names;
  let source = readText(file);
  if (source.includes('/*')) source = source.replace(/\/\*[\s\S]*?\*\//g, '');
  for (const match of source.matchAll(/\bexports\.([A-Za-z_$][\w$]*)\s*=(?!=)|\bexports\[\s*(['"])([^'"\\]+)\2\s*\]\s*=(?!=)|Object\.defineProperty\(\s*(?:module\.)?exports,\s*(['"])([^'"\\]+)\4/g)) names.add(match[1] ?? match[3] ?? match[5]);
  const reexport = (specifier: string) => { try { for (const name of exportedNames(resolveFile(specifier, file, false), seen)) if (name !== 'default') names.add(name); } catch {} };
  for (const match of source.matchAll(/\bmodule\.exports\s*=\s*(?:require\(\s*(['"])([^'"]+)\1\s*\)|\{([^{}]*(?:\{[^{}]*\}[^{}]*)*)\})/g)) {
    if (match[2]) { reexport(match[2]); continue; }
    for (const item of match[3].split(',')) {
      const spread = /^\s*\.\.\.\s*require\(\s*['"]([^'"]+)['"]\s*\)/.exec(item);
      if (spread) { reexport(spread[1]); continue; }
      const name = /^\s*(?:\/\/[^\n]*\n\s*)*(?:([A-Za-z_$][\w$]*)|(['"])([^'"]+)\2)\s*(?::|$|\()/.exec(item);
      if (name) names.add(name[1] ?? name[3]);
    }
  }
  for (const match of source.matchAll(/(?:__exportStar|__export|tslib\w*\.__exportStar|__reExport)\(\s*(?:[\w$.]+,\s*)?require\(\s*['"]([^'"]+)['"]\s*\)/g)) reexport(match[1]);
  // esbuild and Babel: `Object.keys(_x).forEach(function (key) { … exports[key] = …`
  for (const match of source.matchAll(/var\s+([\w$]+)\s*=\s*(?:_interopRequireWildcard\()?require\(\s*['"]([^'"]+)['"]\s*\)\)?;\s*(?:\/\/[^\n]*\n\s*)*Object\.keys\(\1\)\.forEach/g)) reexport(match[2]);
  return names;
}
const reserved = /^(?:break|case|catch|class|const|continue|debugger|default|delete|do|else|enum|export|extends|false|finally|for|function|if|import|in|instanceof|new|null|return|super|switch|this|throw|true|try|typeof|var|void|while|with|yield|let|static|await|implements|interface|package|private|protected|public|arguments|eval)$/;

/** An ES module that runs a CommonJS file and exports what it gives. */
const facade = (file: string, interop = false) => `import { requireFile as $require } from 'blinkrun:node/loader.ts'; const $exports = $require(${JSON.stringify(file)});${exporting(file, interop)}`;
/** The exports of a module whose `$exports` is what a CommonJS file gives. */
function exporting(file: string, interop = false): string {
  const names = [...exportedNames(file, new Set())].filter(name => name !== 'default' && name !== 'module.exports');
  let source = ` const $from = $exports ?? {};${interop ? ' const $default = $from.__esModule ? $from.default : $exports;' : ''}\n`;
  source += names.map((name, i) => `const $${i} = $from[${JSON.stringify(name)}];`).join(' ') + '\n';
  const list = names.map((name, i) => `$${i} as ${/^[A-Za-z_$][\w$]*$/.test(name) && !reserved.test(name) ? name : JSON.stringify(name)}`);
  return source + `export { ${[interop ? '$default as default' : '$exports as default', '$exports as "module.exports"', ...list].join(', ')} };\n`;
}

/** What Playwright's Babel, which makes CommonJS of a file with `import`, leaves there: `require`, `__dirname` and the others. An import holds for all
 *  of a module wherever it stands, so it goes behind the source, where it moves no line. */
function withNames(source: string, file: string): string {
  const names = ['require', 'module', 'exports', '__filename', '__dirname'].filter(name => new RegExp(`(?<![.\\w$])${name}\\b`).test(source));
  if (!names.length) return source;
  const code = source.replace(/\/\*[\s\S]*?\*\/|(?<!:)\/\/.*/g, ''), missing = names.filter(name => !new RegExp(`\\b(?:const|let|var|function|class|import)\\b(?:\\s*\\{[^}]*|[^=;()'"]*)(?<![.\\w$])${name}\\b`).test(code));
  if (!missing.length) return source;
  source += `\nimport { ${missing.join(', ')} } from ${JSON.stringify('blinkrun-names:' + file)};`;
  if (missing.includes('module') && /\bmodule\.exports\s*=(?!=)/.test(code) && !/^\s*export\b/m.test(code)) source += ` const $exports = module.exports;${exporting(file)}`;
  return source;
}

export function resolveModule(specifier: string, referrer: string): string {
  if (/^blinkrun[-:]/.test(specifier)) return specifier;
  if (referrer.startsWith('blinkrun:')) return 'blinkrun:' + (specifier[0] === '.' ? path.join(path.dirname(referrer.slice(9)), specifier) : specifier);
  const from = referrer.startsWith('file:') ? fileURLToPath(referrer.replace(/[?#].*$/, '')) : referrer;
  const file = resolveFile(specifier, from, true);
  if (file.startsWith('blinkrun:')) return file.includes('?') ? 'blinkrun-missing:' + file.split('?')[1] : file;
  // Playwright compiles such a file to CommonJS, where `import x from` sees through Babel's `__esModule`.
  if (!isModuleFile(from) && !isModuleFile(file) && file.includes('/node_modules/') && !from.includes('/node_modules/')) return 'blinkrun-interop:' + file;
  const query = /^(?:[./]|file:)/.test(specifier) ? /[?#].*$/.exec(specifier)?.[0] ?? '' : '';
  return fileUrl(file) + query;
}
/** `blinkrun:` is a file of the library, which the native half reads by itself. What is written here on the way has addresses of its own. */
export function loadModule(url: string): { source: string; typescript: boolean } {
  if (url.startsWith('blinkrun-missing:')) return { source: `import { missing } from 'blinkrun:node/missing.ts'; export default missing(${JSON.stringify(url.slice('blinkrun-missing:'.length))});`, typescript: false };
  if (url.startsWith('blinkrun-interop:')) return { source: facade(url.slice('blinkrun-interop:'.length), true), typescript: false };
  if (url.startsWith('blinkrun-names:')) {
    return { source: `import { makeRequire, Module } from 'blinkrun:node/loader.ts'; export const __filename = ${JSON.stringify(url.slice('blinkrun-names:'.length))}, module = Module._cache[__filename] ?? new Module(__filename), exports = module.exports, __dirname = module.path, require = makeRequire(__filename, module);`, typescript: false };
  }
  const file = fileURLToPath(url.replace(/[?#].*$/, ''));
  if (file.endsWith('.json')) return { source: `export default ${readText(file)};`, typescript: false };
  if (file.endsWith('.node')) throw codeError(Error, 'ERR_DLOPEN_FAILED', `Native addons can't be loaded: ${file}`);
  const typescript = typescriptFiles.test(file);
  if (!isModuleFile(file)) {
    if (file.includes('/node_modules/') || /\.c[jt]s$/.test(file)) return { source: facade(file), typescript: false };
    const source = readText(file);
    if (!usesModuleSyntax(source)) return { source: facade(file), typescript: false };
    return { source: withNames(source, file), typescript };
  }
  const source = readText(file);
  return { source: source.startsWith('#!') ? '//' + source : source, typescript };
}
export function importMeta(meta: any, url: string) {
  meta.url = url;
  if (!url.startsWith('file:')) return;
  meta.filename = fileURLToPath(url.replace(/[?#].*$/, ''));
  meta.dirname = path.dirname(meta.filename);
  meta.main = false;
  meta.resolve = (specifier: string) => { const found = resolveModule(specifier, url); return found.startsWith('blinkrun:node/') ? 'node:' + specifier.replace(/^node:/, '') : found; };
}
N.resolveModule = resolveModule;
N.loadModule = loadModule;
N.importMeta = importMeta;
