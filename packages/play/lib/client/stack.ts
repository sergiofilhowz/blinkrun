/** Where the user's code called. Taking the stack is cheap; its text is made only for a step or an error. */
import { fileURLToPath } from '../node/url.ts';

export interface Frame { file: string; line: number; column: number; function?: string }
Error.stackTraceLimit = 50;

export interface Site { stack: string; frames?: Frame[] }
/** A call that a spec in another language makes through us has its own place. */
let given: Site | undefined;
export function calledFrom<T>(site: Site, run: () => T): T { given = site; try { return run(); } finally { given = undefined; } }
export function callSite(below?: any): Site {
  if (given) return given;
  const site: any = {};
  (Error as any).captureStackTrace(site, below);
  return site;
}

const position = /^(.*):(\d+):(\d+)$/;
/** One line of a stack: `    at name (file:///x.ts:1:2)`; null for anything else and for the library's own frames. */
export function parseFrame(line: string): Frame | null {
  let text = line.trimStart();
  if (!text.startsWith('at ')) return null;
  text = text.slice(3);
  let name: string | undefined;
  if (text.endsWith(')')) {
    // `eval at f (file:1:2), <anonymous>:1:1` and file names with parentheses: the last ` (` begins the place.
    const at = text.lastIndexOf(' (');
    if (at >= 0) { name = text.slice(0, at); text = text.slice(at + 2, -1); }
  }
  if (text.startsWith('async ')) text = text.slice(6);
  const place = position.exec(text);
  if (!place) return null;
  let file = place[1];
  if (file.startsWith('file://')) { const query = file.search(/[?#]/); file = fileURLToPath(query < 0 ? file : file.slice(0, query)); }
  else if (!file.startsWith('/')) return null;
  return { file, line: +place[2], column: +place[3], function: name?.replace(/^async /, '').replace(/ \[as [^\]]*\]$/, '') };
}
export function framesOf(site: { stack?: string }): Frame[] {
  const known = (site as Site).frames;
  if (known) return known;
  const frames: Frame[] = [];
  for (const line of (site.stack ?? '').split('\n')) {
    const frame = parseFrame(line);
    if (frame) frames.push(frame);
  }
  if (!(site instanceof Error)) (site as Site).frames = frames;
  return frames;
}
export const stackLines = (frames: Frame[]): string[] => frames.map(f => (f.function ? `    at ${f.function} (${f.file}:${f.line}:${f.column})` : `    at ${f.file}:${f.line}:${f.column}`));
export interface Location { file: string; line: number; column: number }
/** The line that called `below`; undefined when that is the library itself. */
export function callerOf(below: any): Location | undefined {
  const site: any = {}, limit = Error.stackTraceLimit;
  Error.stackTraceLimit = 1;
  (Error as any).captureStackTrace(site, below);
  Error.stackTraceLimit = limit;
  const text: string = site.stack ?? '', frame = parseFrame(text.slice(text.lastIndexOf('\n') + 1));
  return frame ? { file: frame.file, line: frame.line, column: frame.column } : undefined;
}
/** The first line of the user's code, without reading the rest of the stack. */
export function firstPlace(site: { stack?: string; frames?: Frame[] }): Location | undefined {
  let frame: Frame | null | undefined = site.frames?.[0];
  if (!site.frames) {
    const text = site.stack ?? '';
    for (let at = text.indexOf('\n'); at >= 0 && !frame; ) { const end = text.indexOf('\n', at + 1); frame = parseFrame(text.slice(at + 1, end < 0 ? undefined : end)); at = end; }
  }
  return frame ? { file: frame.file, line: frame.line, column: frame.column } : undefined;
}
