// The text of internal selectors and the matching of URLs: what they say must be Playwright's, character for character.
// Adapted from playwright-core's utils/isomorphic (Apache-2.0, see NOTICE).
import { isRegExp, isString } from './api.ts';
import { ArgumentError } from './errors.ts';

function regexForSelector(re: RegExp): string {
  if (re.unicode || (re as any).unicodeSets) return String(re);
  return String(re).replace(/(^|[^\\])(\\\\)*(["'`])/g, '$1$2\\$3').replace(/>>/g, '\\>\\>');
}
export const forText = (text: any, exact: boolean): string => (typeof text !== 'string' ? regexForSelector(text) : `${JSON.stringify(text)}${exact ? 's' : 'i'}`);
export const forAttribute = (value: any, exact: boolean): string => (typeof value !== 'string' ? regexForSelector(value) : `"${value.replace(/\\/g, '\\\\').replace(/["]/g, '\\"')}"${exact ? 's' : 'i'}`);

export const testId = { attribute: 'data-testid' };
export const byTestId = (id: any) => `internal:testid=[${testId.attribute}=${forAttribute(id, true)}]`;
export const byText = (text: any, options?: any) => 'internal:text=' + forText(text, !!options?.exact);
export const byLabel = (text: any, options?: any) => 'internal:label=' + forText(text, !!options?.exact);
const byAttribute = (name: string, text: any, options?: any) => `internal:attr=[${name}=${forAttribute(text, options?.exact || false)}]`;
export const byAltText = (text: any, options?: any) => byAttribute('alt', text, options);
export const byTitle = (text: any, options?: any) => byAttribute('title', text, options);
export const byPlaceholder = (text: any, options?: any) => byAttribute('placeholder', text, options);
const roleOptions: [string, string][] = [['checked', 'checked'], ['disabled', 'disabled'], ['selected', 'selected'], ['expanded', 'expanded'], ['includeHidden', 'include-hidden'], ['level', 'level'], ['name', 'name'], ['pressed', 'pressed']];
export function byRole(role: string, options: any = {}): string {
  let selector = `internal:role=${role}`;
  for (const [key, name] of roleOptions) if (options[key] !== undefined) selector += `[${name}=${key === 'name' ? forAttribute(options.name, !!options.exact) : String(options[key])}]`;
  return selector;
}

export function shorten(text: string, length: number): string {
  if (text.length <= length) return text;
  const chars = [...text];
  return chars.length > length ? chars.slice(0, length - 1).join('') + '\u2026' : text;
}
export const escapeRegExp = (text: string) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
export function withQuotes(text: string, mark = "'"): string {
  const inner = JSON.stringify(text).slice(1, -1).replace(/\\"/g, '"');
  return mark + inner.replaceAll(mark, '\\' + mark) + mark;
}

// ---- URLs
const special = new Set(['$', '^', '+', '.', '*', '(', ')', '|', '\\', '?', '{', '}', '[', ']']);
export function globToRegex(glob: string): string {
  let out = '^', inGroup = false;
  for (let i = 0; i < glob.length; i++) {
    const c = glob[i];
    if (c === '\\' && i + 1 < glob.length) { const next = glob[++i]; out += special.has(next) ? '\\' + next : next; }
    else if (c === '*') {
      const before = glob[i - 1];
      let stars = 1;
      while (glob[i + 1] === '*') { stars++; i++; }
      if (stars === 1) out += '([^/]*)';
      else if (glob[i + 1] === '/') { out += before === '/' ? '((.+/)|)' : '(.*/)'; i++; }
      else out += '(.*)';
    } else if (c === '{') { inGroup = true; out += '('; }
    else if (c === '}') { inGroup = false; out += ')'; }
    else if (c === ',') out += inGroup ? '|' : '\\,';
    else out += special.has(c) ? '\\' + c : c;
  }
  return out + '$';
}
function resolveURL(base: string | undefined, given: string): { resolved: string; origin?: string } {
  try { const url = new URL(given, base); return { resolved: url.toString(), origin: url.origin }; } catch { return { resolved: given }; }
}
export const absoluteURL = (base: string | undefined, given: string): string => resolveURL(base, given).resolved;
function globBase(base: string | undefined, glob: string): string {
  if (glob.startsWith('*')) return glob;
  glob = glob.replaceAll(/\\\\\?/g, '?');
  if (/^(about|data|chrome|edge|file):/.test(glob)) return glob;
  // The parts of a pattern go through URL resolution as plain words, so that `*` and `{` come out unchanged.
  const tokens = new Map<string, string>();
  const token = (original: string, stand: string) => { if (!original) return ''; tokens.set(stand, original); return stand; };
  const relative = glob.split('/').map((part, i) => {
    if (part === '.' || part === '..' || part === '') return part;
    if (i === 0 && part.endsWith(':')) return part.includes('*') || part.includes('{') ? token(part, 'http:') : part;
    const question = part.indexOf('?');
    return question < 0 ? token(part, `$_${i}_$`) : token(part.slice(0, question), `$_${i}_$`) + token(part.slice(question), `?$_${i}_$`);
  }).join('/');
  let { resolved, origin } = resolveURL(base, relative);
  for (const [stand, original] of tokens) resolved = resolved.replace(stand, origin?.includes(stand) ? original.toLowerCase() : original);
  return resolved;
}
const globs = new Map<string, RegExp>();
/** What a glob or a regular expression comes to, null for a function. */
export function urlPattern(base: string | undefined, match: any): RegExp | null {
  if (match === undefined || match === '') return /(?:)/;
  if (!isString(match)) return isRegExp(match) ? match : null;
  const key = `${base}\0${match}`;
  let regex = globs.get(key);
  if (!regex) globs.set(key, (regex = new RegExp(globToRegex(globBase(base, String(match))))));
  return regex;
}
export function urlMatches(base: string | undefined, url: string, match: any, webSocket = false): boolean {
  if (webSocket && base && /^https?:\/\//.test(base)) base = base.replace(/^http/, 'ws');
  const pattern = urlPattern(base, match);
  if (pattern) return pattern.test(url);
  let parsed: any;
  try { parsed = new URL(url); } catch { return false; }
  if (typeof match !== 'function') throw new Error('url parameter should be string, RegExp or function');
  return match(parsed);
}
export const sameMatch = (a: any, b: any): boolean => (isRegExp(a) && isRegExp(b) ? a.source === b.source && a.flags === b.flags : a === b);

export function headersToArray(headers: Record<string, any>): { name: string; value: string }[] {
  const list: { name: string; value: string }[] = [];
  for (const name of Object.keys(headers)) {
    const value = headers[name];
    if (value === undefined) continue;
    // Several values of one name come apart: `set-cookie` by lines.
    if (name.toLowerCase() === 'set-cookie') for (const part of String(value).split('\n')) list.push({ name, value: part.trim() });
    else list.push({ name, value: String(value) });
  }
  return list;
}
export function checkHeaders(headers: Record<string, any>) {
  for (const name of Object.keys(headers)) if (headers[name] !== undefined && !isString(headers[name])) throw new ArgumentError(`Expected value of header "${name}" to be String, but "${typeof headers[name]}" is found.`);
}
// Types and the endings of their files as Playwright has them (the npm package mime), without the rare ones. The first ending names
// a file of the type; with a `*` it belongs to another type.
const TYPES = 'application/epub+zip epub;application/gzip gz;application/javascript js mjs;application/json json map;application/ld+json jsonld;application/manifest+json webmanifest;application/msword doc dot;application/node cjs;' +
  'application/octet-stream bin dms lrf mar so dist distz pkg bpk dump elc deploy exe dll deb dmg iso img msi msp msm buffer;application/pdf pdf;application/postscript ai eps ps;application/rtf rtf;application/toml toml;application/wasm wasm;application/xhtml+xml xhtml xht;' +
  'application/xml xml xsl xsd rng;application/zip zip;audio/midi mid midi kar rmi;audio/mp3 *mp3;audio/mp4 m4a mp4a;audio/mpeg mpga mp2 mp2a mp3 m2a m3a;audio/ogg oga ogg spx opus;audio/wav wav;audio/wave *wav;audio/webm weba;font/otf otf;font/ttf ttf;font/woff woff;font/woff2 woff2;image/apng apng;' +
  'image/avif avif;image/bmp bmp;image/gif gif;image/heic heic;image/heif heif;image/jpeg jpeg jpg jpe;image/png png;image/svg+xml svg svgz;image/tiff tif tiff;image/webp webp;message/rfc822 eml mime;model/gltf+json gltf;model/gltf-binary glb;text/calendar ics ifb;text/css css;text/csv csv;' +
  'text/html html htm shtml;text/jsx jsx;text/less less;text/markdown markdown md;text/mathml mml;text/n3 n3;text/plain txt text conf def list log in ini;text/rtf *rtf;text/vtt vtt;text/xml *xml;text/yaml yaml yml;video/mp2t ts;video/mp4 mp4 mp4v mpg4;video/ogg ogv;video/quicktime qt mov;' +
  'video/webm webm;application/vnd.android.package-archive apk;application/vnd.apple.mpegurl m3u8;application/vnd.ms-excel xls xlm xla xlc xlt xlw;application/vnd.ms-fontobject eot;application/vnd.ms-powerpoint ppt pps pot;application/vnd.oasis.opendocument.spreadsheet ods;' +
  'application/vnd.oasis.opendocument.text odt;application/vnd.openxmlformats-officedocument.presentationml.presentation pptx;application/vnd.openxmlformats-officedocument.spreadsheetml.sheet xlsx;application/vnd.openxmlformats-officedocument.wordprocessingml.document docx;application/vnd.rar rar;' +
  'application/x-7z-compressed 7z;application/x-rar-compressed *rar;application/x-sh sh;application/x-sql sql;application/x-tar tar;audio/x-aac aac;audio/x-flac flac;audio/x-m4a *m4a;audio/x-wav *wav;image/vnd.adobe.photoshop psd;image/vnd.microsoft.icon ico;image/x-icon *ico;image/x-ms-bmp *bmp;' +
  'text/x-component htc;video/x-m4v m4v;video/x-matroska mkv mk3d mks;video/x-msvideo avi';
let types: { byEnding: Map<string, string>; endings: Map<string, string> } | undefined;
function typeTable() {
  if (types) return types;
  types = { byEnding: new Map(), endings: new Map() };
  for (const line of TYPES.split(';')) {
    const [type, ...endings] = line.split(' ');
    types.endings.set(type, endings[0].replace('*', ''));
    for (const ending of endings) if (ending[0] !== '*') types.byEnding.set(ending, type);
  }
  return types;
}
/** The type of a file by its name, or of a bare ending. */
export function mimeOf(path: string): string | null {
  const last = path.replace(/^.*[/\\]/, '').toLowerCase(), ending = last.replace(/^.*\./, '');
  return ending.length < last.length - 1 || last.length === path.length ? typeTable().byEnding.get(ending) ?? null : null;
}
/** The ending for a file with this content type; `dat` when nobody knows it. */
export const endingOf = (type: string) => typeTable().endings.get(/^\s*([^;\s]*)/.exec(type)![1].toLowerCase()) ?? 'dat';

/** As step titles show it: without the origin. */
export function shortURL(text: string): string {
  try { const url = new URL(text); return url.protocol === 'data:' ? url.protocol : url.protocol === 'about:' ? text : url.pathname + url.search; } catch { return text; }
}
