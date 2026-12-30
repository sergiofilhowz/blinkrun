/** File patterns of `testMatch`, `testIgnore` and .gitignore: what Playwright's minimatch understands, as regular expressions. */
import { isRegExp } from '../client/api.ts';

const quote = (text: string) => text.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&');

/** `{a,b{c,d}}` and `{1..3}` as alternatives. */
export function expandBraces(pattern: string): string[] {
  for (let open = pattern.indexOf('{'); open >= 0; open = pattern.indexOf('{', open + 1)) {
    if (pattern[open - 1] === '\\' || pattern[open - 1] === '$') continue;
    const parts: string[] = [];
    let depth = 0, start = open + 1, close = -1;
    for (let i = open; i < pattern.length; i++) {
      const c = pattern[i];
      if (c === '\\') i++;
      else if (c === '{') depth++;
      else if (c === ',' && depth === 1) { parts.push(pattern.slice(start, i)); start = i + 1; } else if (c === '}' && !--depth) { parts.push(pattern.slice(start, i)); close = i; break; }
    }
    if (close < 0) return [pattern];
    const range = parts.length === 1 ? /^(-?\d+)\.\.(-?\d+)$/.exec(parts[0]) : null;
    if (range) { parts.length = 0; const step = +range[1] <= +range[2] ? 1 : -1; for (let n = +range[1]; n !== +range[2] + step; n += step) parts.push(String(n)); } else if (parts.length === 1) continue;
    return parts.flatMap(part => expandBraces(pattern.slice(0, open) + part + pattern.slice(close + 1)));
  }
  return [pattern];
}

/** One part between slashes. */
function segment(text: string): string {
  let out = '';
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (c === '\\' && i + 1 < text.length) { out += quote(text[++i]); continue; }
    if ('@?*+!'.includes(c) && text[i + 1] === '(') {
      const parts: string[] = [];
      let depth = 0, start = i + 2, k = i + 1;
      for (; k < text.length; k++) {
        if (text[k] === '\\') k++;
        else if (text[k] === '(') depth++;
        else if (text[k] === '|' && depth === 1) { parts.push(text.slice(start, k)); start = k + 1; } else if (text[k] === ')' && !--depth) break;
      }
      if (k < text.length) {
        parts.push(text.slice(start, k));
        const any = parts.map(segment).join('|');
        // Everything but these, up to what follows them.
        if (c === '!') { const rest = segment(text.slice(k + 1)); return `${out}(?:(?!(?:${any})${rest}$|(?:${any})${rest}/)[^/]*?)${rest}`; }
        out += `(?:${any})${c === '@' ? '' : c}`;
        i = k;
        continue;
      }
    }
    if (c === '*') { while (text[i + 1] === '*') i++; out += '[^/]*?'; } else if (c === '?') out += '[^/]';
    else if (c === '[') {
      const end = text.indexOf(']', i + 2);
      if (end < 0) { out += '\\['; continue; }
      let body = text.slice(i + 1, end);
      const not = body[0] === '!' || body[0] === '^';
      if (not) body = body.slice(1);
      out += `[${not ? '^' : ''}${body.replace(/[\\[\]]/g, '\\$&')}]`;
      i = end;
    } else out += quote(c);
  }
  return out;
}
/** `partial`: also the folders on the way to a match. */
export function globToRegExp(pattern: string, partial = false): RegExp {
  const source = expandBraces(pattern).map(each => {
    const parts = each.split('/');
    let out = '', closing = '';
    parts.forEach((part, i) => {
      const last = i === parts.length - 1, sep = last ? '' : '/';
      if (part === '**') out += last ? '.*' : '(?:[^/]*/)*';
      else if (partial && i) { out += `(?:${segment(part)}${sep}`; closing += ')?'; } else out += segment(part) + sep;
    });
    return partial ? `${out}${closing}/?` : out;
  });
  return new RegExp(`^(?:${source.join('|')})$`, 'i');
}

export type Patterns = string | RegExp | (string | RegExp)[];
export function fileMatcher(patterns: Patterns): (file: string) => boolean {
  const all = (Array.isArray(patterns) ? patterns : [patterns]).map(each => (isRegExp(each) ? each : globToRegExp(each.startsWith('**/') ? each : '**/' + each)));
  return file => all.some(re => { re.lastIndex = 0; return re.test(file); });
}
export function titleMatcher(patterns: RegExp | RegExp[]): (title: string) => boolean {
  const all = Array.isArray(patterns) ? patterns : [patterns];
  return title => all.some(re => { re.lastIndex = 0; return re.test(title); });
}
/** `/x/i` or a text, from the command line. */
export function forceRegExp(text: string): RegExp {
  const given = /^\/(.*)\/([gi]*)$/.exec(text);
  return given ? new RegExp(given[1], given[2]) : new RegExp(text, 'gi');
}
