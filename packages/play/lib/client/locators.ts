// A selector as the code that makes it: `getByRole('button', { name: 'Save' })`. For titles, logs and errors.
// Adapted from playwright-core's utils/isomorphic/locatorGenerators.js and selectorParser.js (Apache-2.0, see NOTICE).
import { withQuotes } from './strings.ts';

const N = globalThis.__blinkrun;
interface Part { name: string; body: any; source: string; nested?: Part[] }
const nested = new Set(['internal:has', 'internal:has-not', 'internal:and', 'internal:or', 'internal:chain', 'left-of', 'right-of', 'above', 'below', 'near']);

export function parseSelector(selector: string): Part[] {
  const parts: Part[] = [];
  let start = 0, index = 0, quote = '';
  const append = () => {
    const part = selector.slice(start, index).trim(), equals = part.indexOf('=');
    let name: string, body = part;
    if (equals !== -1 && /^[a-zA-Z_0-9-+:*]+$/.test(part.slice(0, equals).trim())) { name = part.slice(0, equals).trim(); body = part.slice(equals + 1); }
    else if (part.length > 1 && ((part[0] === '"' && part.at(-1) === '"') || (part[0] === "'" && part.at(-1) === "'"))) name = 'text';
    else if (/^\(*\/\//.test(part) || part.startsWith('..')) name = 'xpath';
    else name = 'css';
    if (name === 'css' && !body) throw new Error(`Unexpected end of selector "${selector}"`);
    if (name[0] === '*') name = name.slice(1);
    const made: Part = { name, body, source: body };
    if (nested.has(name)) {
      made.nested = parseSelector(JSON.parse('[' + body + ']')[0]);
      // A locator within the same frame repeats the way into it.
      const last = made.nested.findLastIndex(p => p.name === 'internal:control' && p.body === 'enter-frame');
      if (last >= 0 && print(made.nested.slice(0, last + 1)) === print(parts.slice(0, last + 1))) made.nested.splice(0, last + 1);
    }
    parts.push(made);
  };
  if (selector.includes('>>')) {
    while (index < selector.length) {
      const c = selector[index];
      if (c === '\\' && index + 1 < selector.length) index += 2;
      else if (c === quote) { quote = ''; index++; }
      else if (!quote && (c === '"' || c === "'" || c === '`') && !/^\s*text\s*=./.test(selector.slice(start, index))) { quote = c; index++; }
      else if (!quote && c === '>' && selector[index + 1] === '>') { append(); index += 2; start = index; }
      else index++;
    }
  } else index = selector.length;
  append();
  return parts;
}
function print(parts: Part[]): string {
  return parts.map(p => (p.name === 'css' || (p.name === 'xpath' && p.source.startsWith('//')) || p.source.startsWith('..') ? '' : p.name + '=') + p.source).join(' >> ');
}

/** `role[name="x"s][level=2]`, as this library writes them. */
function attributes(text: string): { name: string; list: { name: string; value: any; exact: boolean }[] } {
  const open = text.indexOf('['), list: any[] = [];
  let at = open < 0 ? text.length : open;
  while (text[at] === '[') {
    const equals = text.indexOf('=', at), name = text.slice(at + 1, equals).trim();
    at = equals + 1;
    let value: any, exact = true;
    if (text[at] === '"' || text[at] === "'") {
      const mark = text[at++];
      value = '';
      while (text[at] !== mark) { if (text[at] === '\\') at++; value += text[at++]; if (at > text.length) throw new Error('unexpected end'); }
      at++;
      if (/[isIS]/.test(text[at])) exact = /[sS]/.test(text[at++]);
    } else if (text[at] === '/') {
      let source = '', inClass = false;
      for (at++; at < text.length && (inClass || text[at] !== '/'); at++) {
        if (text[at] === '\\') source += text[at++]; else if (text[at] === '[') inClass = true; else if (text[at] === ']') inClass = false;
        source += text[at];
      }
      const flags = /^[a-z]*/.exec(text.slice(++at))![0];
      at += flags.length;
      value = new RegExp(source, flags);
    } else {
      const end = text.indexOf(']', at), word = text.slice(at, end);
      value = word === 'true' ? true : word === 'false' ? false : word;
      at = end;
    }
    if (text[at] !== ']') throw new Error('unexpected symbol');
    at++;
    while (text[at] === ' ') at++;
    list.push({ name, value, exact });
  }
  return { name: text.slice(0, open < 0 ? undefined : open).trim(), list };
}
function exactText(text: string): { text: any; exact: boolean } {
  const regex = /^\/(.*)\/([igm]*)$/.exec(text);
  if (regex) return { text: new RegExp(regex[1], regex[2]), exact: false };
  if (text.endsWith('"')) return { text: JSON.parse(text), exact: true };
  if (text.endsWith('"s')) return { text: JSON.parse(text.slice(0, -1)), exact: true };
  if (text.endsWith('"i')) return { text: JSON.parse(text.slice(0, -1)), exact: false };
  return { text, exact: false };
}
const show = (value: any): string => (value instanceof RegExp ? String(value).replace(/(^|[^\\])(\\\\)*\\(['"`])/g, '$1$2$3') : withQuotes(String(value)));
const call = (method: string, { text, exact }: { text: any; exact: boolean }) => `${method}(${show(text)}${exact && !(text instanceof RegExp) ? ', { exact: true }' : ''})`;
const wrappers: Record<string, (inner: string) => string> = {
  'internal:has': inner => `filter({ has: ${inner} })`, 'internal:has-not': inner => `filter({ hasNot: ${inner} })`, 'internal:and': inner => `and(${inner})`, 'internal:or': inner => `or(${inner})`, 'internal:chain': inner => `locator(${inner})`,
};
const byAttribute: Record<string, string> = { placeholder: 'getByPlaceholder', alt: 'getByAltText', title: 'getByTitle' };

function code(parts: Part[]): string {
  const out: string[] = [];
  for (const part of parts) {
    const { name, body } = part;
    if (name === 'internal:describe') continue;
    if (name === 'nth') { out.push(body === '0' ? 'first()' : body === '-1' ? 'last()' : `nth(${body})`); continue; }
    if (name === 'visible') { out.push(`filter({ visible: ${body === 'true'} })`); continue; }
    if (name === 'internal:text') { out.push(call('getByText', exactText(body))); continue; }
    if (name === 'internal:label') { out.push(call('getByLabel', exactText(body))); continue; }
    if (name === 'internal:has-text' || name === 'internal:has-not-text') {
      const { text, exact } = exactText(body);
      if (!exact) { out.push(`filter({ ${name === 'internal:has-text' ? 'hasText' : 'hasNotText'}: ${show(text)} })`); continue; }
    }
    if (wrappers[name]) { out.push(wrappers[name](code(part.nested!))); continue; }
    if (name === 'internal:role') {
      const { name: role, list } = attributes(body), options: string[] = [], rest: string[] = [];
      for (const attribute of list) {
        if (attribute.name === 'name') { options.push(`name: ${show(attribute.value)}`); if (attribute.exact && !(attribute.value instanceof RegExp)) options.push('exact: true'); }
        else rest.push(`${attribute.name === 'include-hidden' ? 'includeHidden' : attribute.name}: ${typeof attribute.value === 'string' && attribute.name !== 'level' ? withQuotes(attribute.value) : attribute.value}`);
      }
      options.push(...rest);
      out.push(`getByRole(${withQuotes(role)}${options.length ? `, { ${options.join(', ')} }` : ''})`);
      continue;
    }
    if (name === 'internal:testid') { out.push(`getByTestId(${show(attributes(body).list[0].value)})`); continue; }
    if (name === 'internal:attr') {
      const { name: attribute, value, exact } = attributes(body).list[0];
      if (byAttribute[attribute]) { out.push(call(byAttribute[attribute], { text: value, exact })); continue; }
    }
    if (name === 'internal:control' && body === 'enter-frame') { out.push('contentFrame()'); continue; }
    out.push(`locator(${withQuotes(print([part]))})`);
  }
  return out.join('.');
}
const cache = new Map<string, string>();
export function asLocator(selector: string): string {
  let text = cache.get(selector);
  if (text === undefined) {
    try { text = code(parseSelector(selector)); } catch { text = selector; }
    cache.set(selector, text);
  }
  return text;
}
export function customDescription(selector: string): string | undefined {
  if (!selector.includes('internal:describe=')) return undefined;
  try {
    const last = parseSelector(selector).at(-1)!;
    const text = last.name === 'internal:describe' ? JSON.parse(last.body) : undefined;
    return typeof text === 'string' ? text : undefined;
  } catch { return undefined; }
}
export const describeSelector = (selector: string): string => customDescription(selector) ?? asLocator(selector);
N.asLocator = asLocator;
