/** Differences, line for line as Jest prints them. (Adapted from @jest/diff-sequences and jest-diff: MIT, © Meta Platforms,
 *  Inc.; tidy() from diff-match-patch: Apache-2.0, © The diff-match-patch Authors; see NOTICE.) */
import { bgYellow, dim, green, inverse, red, yellow } from '../client/colors.ts';
import { asymmetricSymbol, format, formatOptions, getType } from './format.ts';

export const DELETE = -1, EQUAL = 0, INSERT = 1;
export type Diff = [kind: number, text: string];

// ------------------------------------------------------------------------------------------------ common subsequence
// Myers' O(ND) in linear space: paths from both ends until they overlap, then the two halves. Which of several shortest answers
// is taken decides how a diff looks, so the order of all choices is Jest's.

type Same = (a: number, b: number) => boolean;
type Found = (count: number, a: number, b: number) => void;
interface Split { before: number; aBefore: number; bBefore: number; common1: number; a1: number; b1: number; common2: number; a2: number; b2: number; after: number; aAfter: number; bAfter: number }

function commonForward(a: number, aEnd: number, b: number, bEnd: number, same: Same): number { let n = 0; while (a < aEnd && b < bEnd && same(a, b)) { a++; b++; n++; } return n; }
function commonBackward(aStart: number, a: number, bStart: number, b: number, same: Same): number { let n = 0; while (aStart <= a && bStart <= b && same(a, b)) { a--; b--; n++; } return n; }

function extendForward(d: number, aEnd: number, bEnd: number, bF: number, same: Same, at: number[], last: number): number {
  let i = 0, k = -d, first = at[i], previous = first;
  at[i] += commonForward(first + 1, aEnd, bF + first - k + 1, bEnd, same);
  const most = Math.min(d, last);
  for (i += 1, k += 2; i <= most; i += 1, k += 2) {
    if (i !== d && previous < at[i]) first = at[i];
    else { first = previous + 1; if (aEnd <= first) return i - 1; }
    previous = at[i];
    at[i] = first + commonForward(first + 1, aEnd, bF + first - k + 1, bEnd, same);
  }
  return last;
}
function extendBackward(d: number, aStart: number, bStart: number, bR: number, same: Same, at: number[], last: number): number {
  let i = 0, k = d, first = at[i], previous = first;
  at[i] -= commonBackward(aStart, first - 1, bStart, bR + first - k - 1, same);
  const most = Math.min(d, last);
  for (i += 1, k -= 2; i <= most; i += 1, k -= 2) {
    if (i !== d && at[i] < previous) first = at[i];
    else { first = previous - 1; if (first < aStart) return i - 1; }
    previous = at[i];
    at[i] = first - commonBackward(aStart, first - 1, bStart, bR + first - k - 1, same);
  }
  return last;
}
function overlapForward(d: number, aStart: number, aEnd: number, bStart: number, bEnd: number, same: Same, atF: number[], lastF: number, atR: number[], lastR: number, split: Split): boolean {
  const bF = bStart - aStart, base = bEnd - bStart - (aEnd - aStart), kMin = -base - (d - 1), kMax = -base + (d - 1);
  let previous = 0;
  const most = Math.min(d, lastF);
  for (let i = 0, k = -d; i <= most; i += 1, k += 2) {
    const insert = i === 0 || (i !== d && previous < atF[i]);
    const last = insert ? atF[i] : previous, first = insert ? last : last + 1, bFirst = bF + first - k;
    const common = commonForward(first + 1, aEnd, bFirst + 1, bEnd, same), reached = first + common;
    previous = atF[i];
    atF[i] = reached;
    if (kMin <= k && k <= kMax) {
      const other = (d - 1 - (k + base)) / 2;
      if (other <= lastR && atR[other] - 1 <= reached) {
        const bLast = bF + last - (insert ? k + 1 : k - 1), n = commonBackward(aStart, last, bStart, bLast, same);
        const a = last - n + 1, b = bLast - n + 1;
        split.before = d - 1;
        if (d - 1 === a + b - aStart - bStart) { split.aBefore = aStart; split.bBefore = bStart; } else { split.aBefore = a; split.bBefore = b; }
        split.common1 = n;
        if (n) { split.a1 = a; split.b1 = b; }
        split.common2 = common;
        if (common) { split.a2 = first + 1; split.b2 = bFirst + 1; }
        const aNext = reached + 1, bNext = bFirst + common + 1;
        split.after = d - 1;
        if (d - 1 === aEnd + bEnd - aNext - bNext) { split.aAfter = aEnd; split.bAfter = bEnd; } else { split.aAfter = aNext; split.bAfter = bNext; }
        return true;
      }
    }
  }
  return false;
}
function overlapBackward(d: number, aStart: number, aEnd: number, bStart: number, bEnd: number, same: Same, atF: number[], lastF: number, atR: number[], lastR: number, split: Split): boolean {
  const bR = bEnd - aEnd, base = bEnd - bStart - (aEnd - aStart), kMin = base - d, kMax = base + d;
  let previous = 0;
  const most = Math.min(d, lastR);
  for (let i = 0, k = d; i <= most; i += 1, k -= 2) {
    const insert = i === 0 || (i !== d && atR[i] < previous);
    const last = insert ? atR[i] : previous, first = insert ? last : last - 1, bFirst = bR + first - k;
    const common = commonBackward(aStart, first - 1, bStart, bFirst - 1, same), reached = first - common;
    previous = atR[i];
    atR[i] = reached;
    if (kMin <= k && k <= kMax) {
      const other = (d + (k - base)) / 2;
      if (other <= lastF && reached - 1 <= atF[other]) {
        const bReached = bFirst - common;
        split.before = d;
        if (d === reached + bReached - aStart - bStart) { split.aBefore = aStart; split.bBefore = bStart; } else { split.aBefore = reached; split.bBefore = bReached; }
        split.common1 = common;
        if (common) { split.a1 = reached; split.b1 = bReached; }
        split.after = d - 1;
        if (d === 1) { split.common2 = 0; split.aAfter = aEnd; split.bAfter = bEnd; return true; }
        const bLast = bR + last - (insert ? k - 1 : k + 1), n = commonForward(last, aEnd, bLast, bEnd, same);
        split.common2 = n;
        if (n) { split.a2 = last; split.b2 = bLast; }
        const aNext = last + n, bNext = bLast + n;
        if (d - 1 === aEnd + bEnd - aNext - bNext) { split.aAfter = aEnd; split.bAfter = bEnd; } else { split.aAfter = aNext; split.bAfter = bNext; }
        return true;
      }
    }
  }
  return false;
}
function divide(changes: number, aStart: number, aEnd: number, bStart: number, bEnd: number, same: Same, atF: number[], atR: number[], split: Split) {
  const bF = bStart - aStart, bR = bEnd - aEnd, aLength = aEnd - aStart, bLength = bEnd - bStart, base = bLength - aLength;
  let lastF = aLength, lastR = aLength;
  atF[0] = aStart - 1;
  atR[0] = aEnd;
  if (base % 2 === 0) {
    const least = (changes || base) / 2, most = (aLength + bLength) / 2;
    for (let d = 1; d <= most; d++) {
      lastF = extendForward(d, aEnd, bEnd, bF, same, atF, lastF);
      if (d < least) lastR = extendBackward(d, aStart, bStart, bR, same, atR, lastR);
      else if (overlapBackward(d, aStart, aEnd, bStart, bEnd, same, atF, lastF, atR, lastR, split)) return;
    }
  } else {
    const least = ((changes || base) + 1) / 2, most = (aLength + bLength + 1) / 2;
    let d = 1;
    lastF = extendForward(d, aEnd, bEnd, bF, same, atF, lastF);
    for (d += 1; d <= most; d++) {
      lastR = extendBackward(d - 1, aStart, bStart, bR, same, atR, lastR);
      if (d < least) lastF = extendForward(d, aEnd, bEnd, bF, same, atF, lastF);
      else if (overlapForward(d, aStart, aEnd, bStart, bEnd, same, atF, lastF, atR, lastR, split)) return;
    }
  }
}
function conquer(changes: number, aStart: number, aEnd: number, bStart: number, bEnd: number, swapped: boolean, same: [Same, Same], found: [Found, Found], atF: number[], atR: number[], split: Split) {
  if (bEnd - bStart < aEnd - aStart) {
    swapped = !swapped;
    [aStart, bStart] = [bStart, aStart];
    [aEnd, bEnd] = [bEnd, aEnd];
  }
  const side = swapped ? 1 : 0;
  divide(changes, aStart, aEnd, bStart, bEnd, same[side], atF, atR, split);
  const { before, aBefore, bBefore, common1, a1, b1, common2, a2, b2, after, aAfter, bAfter } = split;
  if (aStart < aBefore && bStart < bBefore) conquer(before, aStart, aBefore, bStart, bBefore, swapped, same, found, atF, atR, split);
  if (common1) found[side](common1, a1, b1);
  if (common2) found[side](common2, a2, b2);
  if (aAfter < aEnd && bAfter < bEnd) conquer(after, aAfter, aEnd, bAfter, bEnd, swapped, same, found, atF, atR, split);
}
export function commonSubsequence(aLength: number, bLength: number, same: Same, found: Found) {
  const start = commonForward(0, aLength, 0, bLength, same);
  if (start) found(start, 0, 0);
  if (aLength === start && bLength === start) return;
  const end = commonBackward(start, aLength - 1, start, bLength - 1, same), aEnd = aLength - end, bEnd = bLength - end;
  if (aEnd !== start && bEnd !== start) conquer(0, start, aEnd, start, bEnd, false, [same, (a, b) => same(b, a)], [found, (n, a, b) => found(n, b, a)], [0], [0], {} as Split);
  if (end) found(end, aEnd, bEnd);
}

/** The parts of two lists or strings, deletions before insertions. */
function partsOf<T>(a: ArrayLike<T>, b: ArrayLike<T>, part: (kind: number, from: number, to: number) => void) {
  let i = 0, j = 0;
  const upTo = (aEnd: number, bEnd: number) => { if (i !== aEnd) part(DELETE, i, aEnd); if (j !== bEnd) part(INSERT, j, bEnd); };
  commonSubsequence(a.length, b.length, (x, y) => a[x] === b[y], (count, x, y) => { upTo(x, y); i = x + count; j = y + count; part(EQUAL, y, j); });
  upTo(a.length, b.length);
}
export function linesRaw(a: string[], b: string[]): Diff[] {
  const diffs: Diff[] = [];
  partsOf(a, b, (kind, from, to) => { for (; from < to; from++) diffs.push([kind, (kind === DELETE ? a : b)[from]]); });
  return diffs;
}
export function stringsRaw(a: string, b: string): Diff[] {
  const diffs: Diff[] = [];
  partsOf(a, b, (kind, from, to) => diffs.push([kind, (kind === DELETE ? a : b).slice(from, to)]));
  tidy(diffs);
  return diffs;
}

// ------------------------------------------------------------------------- diff-match-patch: small matches aren't worth it

const commonStart = (a: string, b: string) => { let n = 0; while (n < a.length && n < b.length && a[n] === b[n]) n++; return n; };
const commonEnd = (a: string, b: string) => { let n = 0; while (n < a.length && n < b.length && a[a.length - 1 - n] === b[b.length - 1 - n]) n++; return n; };
/** How much of the end of `a` is the start of `b`. */
function overlap(a: string, b: string): number {
  const length = Math.min(a.length, b.length);
  if (!length) return 0;
  a = a.slice(a.length - length);
  b = b.slice(0, length);
  if (a === b) return length;
  for (let best = 0, n = 1; ;) {
    const at = b.indexOf(a.slice(length - n));
    if (at < 0) return best;
    n += at;
    if (at === 0 || a.slice(length - n) === b.slice(0, n)) best = n++;
  }
}
function tidy(diffs: Diff[]) {
  let changed = false, i = 0;
  const equalities: number[] = [];
  let last: string | null = null, insertBefore = 0, deleteBefore = 0, insertAfter = 0, deleteAfter = 0;
  for (; i < diffs.length; i++) {
    if (diffs[i][0] === EQUAL) {
      equalities.push(i);
      insertBefore = insertAfter; deleteBefore = deleteAfter;
      insertAfter = 0; deleteAfter = 0;
      last = diffs[i][1];
      continue;
    }
    if (diffs[i][0] === INSERT) insertAfter += diffs[i][1].length; else deleteAfter += diffs[i][1].length;
    if (last && last.length <= Math.max(insertBefore, deleteBefore) && last.length <= Math.max(insertAfter, deleteAfter)) {
      const at = equalities.pop()!;
      diffs.splice(at, 0, [DELETE, last]);
      diffs[at + 1][0] = INSERT;
      equalities.pop();
      i = equalities.length ? equalities[equalities.length - 1] : -1;
      insertBefore = deleteBefore = insertAfter = deleteAfter = 0;
      last = null;
      changed = true;
    }
  }
  if (changed) merge(diffs);
  shift(diffs);
  for (i = 1; i < diffs.length; i++) {
    if (diffs[i - 1][0] !== DELETE || diffs[i][0] !== INSERT) continue;
    const deleted = diffs[i - 1][1], inserted = diffs[i][1], ahead = overlap(deleted, inserted), behind = overlap(inserted, deleted);
    if (ahead >= behind) {
      if (ahead >= deleted.length / 2 || ahead >= inserted.length / 2) {
        diffs.splice(i, 0, [EQUAL, inserted.slice(0, ahead)]);
        diffs[i - 1][1] = deleted.slice(0, deleted.length - ahead);
        diffs[i + 1][1] = inserted.slice(ahead);
        i++;
      }
    } else if (behind >= deleted.length / 2 || behind >= inserted.length / 2) {
      diffs.splice(i, 0, [EQUAL, deleted.slice(0, behind)]);
      diffs[i - 1] = [INSERT, inserted.slice(0, inserted.length - behind)];
      diffs[i + 1] = [DELETE, deleted.slice(behind)];
      i++;
    }
    i++;
  }
}
/** Edits between two equal parts go where words and lines begin. */
function shift(diffs: Diff[]) {
  const score = (a: string, b: string): number => {
    if (!a || !b) return 6;
    const x = a[a.length - 1], y = b[0], wordX = /[^a-zA-Z0-9]/.test(x), wordY = /[^a-zA-Z0-9]/.test(y);
    const spaceX = wordX && /\s/.test(x), spaceY = wordY && /\s/.test(y), lineX = spaceX && /[\r\n]/.test(x), lineY = spaceY && /[\r\n]/.test(y);
    if ((lineX && /\n\r?\n$/.test(a)) || (lineY && /^\r?\n\r?\n/.test(b))) return 5;
    return lineX || lineY ? 4 : wordX && !spaceX && spaceY ? 3 : spaceX || spaceY ? 2 : wordX || wordY ? 1 : 0;
  };
  for (let i = 1; i < diffs.length - 1; i++) {
    if (diffs[i - 1][0] !== EQUAL || diffs[i + 1][0] !== EQUAL) continue;
    let before = diffs[i - 1][1], edit = diffs[i][1], after = diffs[i + 1][1];
    const n = commonEnd(before, edit);
    if (n) {
      const moved = edit.slice(edit.length - n);
      before = before.slice(0, before.length - n);
      edit = moved + edit.slice(0, edit.length - n);
      after = moved + after;
    }
    let best = [before, edit, after], bestScore = score(before, edit) + score(edit, after);
    while (edit[0] === after[0] && edit) {
      before += edit[0];
      edit = edit.slice(1) + after[0];
      after = after.slice(1);
      const now = score(before, edit) + score(edit, after);
      if (now >= bestScore) { bestScore = now; best = [before, edit, after]; }
    }
    if (diffs[i - 1][1] === best[0]) continue;
    if (best[0]) diffs[i - 1][1] = best[0]; else { diffs.splice(i - 1, 1); i--; }
    diffs[i][1] = best[1];
    if (best[2]) diffs[i + 1][1] = best[2]; else { diffs.splice(i + 1, 1); i--; }
  }
}
function merge(diffs: Diff[]) {
  diffs.push([EQUAL, '']);
  let i = 0, deletes = 0, inserts = 0, deleted = '', inserted = '';
  while (i < diffs.length) {
    if (diffs[i][0] === INSERT) { inserts++; inserted += diffs[i++][1]; continue; }
    if (diffs[i][0] === DELETE) { deletes++; deleted += diffs[i++][1]; continue; }
    if (deletes + inserts > 1) {
      if (deletes && inserts) {
        let n = commonStart(inserted, deleted);
        if (n) {
          const at = i - deletes - inserts;
          if (at > 0 && diffs[at - 1][0] === EQUAL) diffs[at - 1][1] += inserted.slice(0, n); else { diffs.splice(0, 0, [EQUAL, inserted.slice(0, n)]); i++; }
          inserted = inserted.slice(n);
          deleted = deleted.slice(n);
        }
        n = commonEnd(inserted, deleted);
        if (n) {
          diffs[i][1] = inserted.slice(inserted.length - n) + diffs[i][1];
          inserted = inserted.slice(0, inserted.length - n);
          deleted = deleted.slice(0, deleted.length - n);
        }
      }
      i -= deletes + inserts;
      diffs.splice(i, deletes + inserts);
      if (deleted) diffs.splice(i++, 0, [DELETE, deleted]);
      if (inserted) diffs.splice(i++, 0, [INSERT, inserted]);
      i++;
    } else if (i !== 0 && diffs[i - 1][0] === EQUAL) {
      diffs[i - 1][1] += diffs[i][1];
      diffs.splice(i, 1);
    } else i++;
    deletes = inserts = 0;
    deleted = inserted = '';
  }
  if (diffs[diffs.length - 1][1] === '') diffs.pop();
  let again = false;
  for (i = 1; i < diffs.length - 1; i++) {
    if (diffs[i - 1][0] !== EQUAL || diffs[i + 1][0] !== EQUAL) continue;
    const before = diffs[i - 1][1], edit = diffs[i][1], after = diffs[i + 1][1];
    if (edit.slice(Math.max(0, edit.length - before.length)) === before) {
      diffs[i][1] = before + edit.slice(0, edit.length - before.length);
      diffs[i + 1][1] = before + after;
      diffs.splice(i - 1, 1);
      again = true;
    } else if (edit.slice(0, after.length) === after) {
      diffs[i - 1][1] += after;
      diffs[i][1] = edit.slice(after.length) + after;
      diffs.splice(i + 1, 1);
      again = true;
    }
  }
  if (again) merge(diffs);
}

// ---------------------------------------------------------------------------------------------------------- as text

export interface DiffOptions { aAnnotation?: string; bAnnotation?: string; expand?: boolean; includeChangeCounts?: boolean; /** Of strings: spaces at line ends in yellow, `↵` for an empty first or last line. */ strings?: boolean }
const contextLines = 5;
const plain = (text: string) => text;

function printLine(kind: number, line: string, edge: boolean, o: DiffOptions): string {
  const color = kind === DELETE ? green : kind === INSERT ? red : dim, sign = kind === DELETE ? '-' : kind === INSERT ? '+' : ' ';
  if (!line) return kind !== EQUAL ? color(sign) : edge && o.strings ? color(`${sign} ↵`) : '';
  const spaces = o.strings ? bgYellow : plain;
  return color(`${sign} ${line.replace(/\s+$/, spaces)}`);
}
function printLines(diffs: Diff[], o: DiffOptions): string {
  let deleted = 0, inserted = 0;
  for (const [kind] of diffs) if (kind === DELETE) deleted++; else if (kind === INSERT) inserted++;
  const a = o.aAnnotation ?? 'Expected', b = o.bAnnotation ?? 'Received';
  let countA = '', countB = '';
  if (o.includeChangeCounts) {
    const digits = Math.max(String(deleted).length, String(inserted).length), width = Math.max(a.length, b.length);
    countA = `${' '.repeat(width - a.length)}  - ${String(deleted).padStart(digits)}`;
    countB = `${' '.repeat(width - b.length)}  + ${String(inserted).padStart(digits)}`;
  }
  return `${green(`- ${a}${countA}`)}\n${red(`+ ${b}${countB}`)}\n\n${o.expand === false ? patches(diffs, o) : diffs.map(([kind, line], i) => printLine(kind, line, i === 0 || i === diffs.length - 1, o)).join('\n')}`;
}
/** Changes with five lines around them, under `@@ … @@` where something is left out. */
function patches(diffs: Diff[], o: DiffOptions): string {
  const length = diffs.length, twice = contextLines * 2;
  // The lines there will be, to know the first and the last one.
  let count = length, trimmed = false, gaps = 0;
  for (let i = 0; i !== length;) {
    const start = i;
    while (i !== length && diffs[i][0] === EQUAL) i++;
    if (start !== i) {
      const n = i - start;
      if (start === 0 || i === length) { if (n > contextLines) { count -= n - contextLines; trimmed = true; } } else if (n > twice) { count -= n - twice; gaps++; }
    }
    while (i !== length && diffs[i][0] !== EQUAL) i++;
  }
  const headed = gaps !== 0 || trimmed;
  if (gaps) count += gaps + 1; else if (trimmed) count += 1;
  const lines: string[] = [];
  let head = 0, aStart = 0, bStart = 0, a = 0, b = 0;
  const header = () => yellow(`@@ -${aStart + 1},${a - aStart} +${bStart + 1},${b - bStart} @@`);
  const push = (kind: number, line: string) => {
    lines.push(printLine(kind, line, lines.length === 0 || lines.length === count - 1, o));
    if (kind !== INSERT) a++;
    if (kind !== DELETE) b++;
  };
  const equal = (from: number, to: number) => { for (; from < to; from++) push(EQUAL, diffs[from][1]); };
  if (headed) lines.push('');
  for (let i = 0; i !== length;) {
    const start = i;
    while (i !== length && diffs[i][0] === EQUAL) i++;
    if (start !== i) {
      const n = i - start;
      if (start === 0) {
        const from = Math.max(0, i - contextLines);
        aStart = bStart = a = b = from;
        equal(from, i);
      } else if (i === length) equal(start, Math.min(i, start + contextLines));
      else if (n > twice) {
        equal(start, start + contextLines);
        lines[head] = header();
        head = lines.length;
        lines.push('');
        a += n - twice; b += n - twice;
        aStart = a; bStart = b;
        equal(i - contextLines, i);
      } else equal(start, i);
    }
    while (i !== length && diffs[i][0] === DELETE) push(DELETE, diffs[i++][1]);
    while (i !== length && diffs[i][0] === INSERT) push(INSERT, diffs[i++][1]);
  }
  if (headed) lines[head] = header();
  return lines.join('\n');
}

const escapes: Record<string, string> = { '\b': '\\b', '\f': '\\f', '\v': '\\v' };
const escapeControls = (line: string): string => line.replaceAll(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F-\u009F]/g, c => escapes[c] ?? `\\x${c.charCodeAt(0).toString(16).padStart(2, '0')}`);
const noLines = (lines: string[]) => lines.length === 1 && !lines[0];
const linesUnified = (a: string[], b: string[], o: DiffOptions): string => printLines(linesRaw(noLines(a) ? [] : a.map(escapeControls), noLines(b) ? [] : b.map(escapeControls)), o);

/** Both sides' lines with their changed parts inverse; a line that only has equal parts is a common one. */
function alignedLines(diffs: Diff[]): Diff[] {
  const lines: Diff[] = [];
  const buffer = (op: number) => {
    let line: Diff[] = [], done: Diff[] = [];
    const end = () => { done.push(line.length === 1 ? (line[0][0] === op ? line[0] : [op, line[0][1]]) : [op, line.reduce((text, [kind, part]) => text + (kind === EQUAL ? part : kind === op && part ? inverse(part) : ''), '')]); line = []; };
    return {
      get empty() { return !line.length; },
      push(diff: Diff) { line.push(diff); },
      add(text: string) {
        const pieces = text.split('\n');
        if (pieces.length === 1) { line.push([op, text]); return; }
        pieces.forEach((piece, i) => { if (i < pieces.length - 1) { line.push([op, piece]); end(); } else if (piece) line.push([op, piece]); });
      },
      flush() { if (line.length) end(); lines.push(...done); done = []; },
    };
  };
  const a = buffer(DELETE), b = buffer(INSERT);
  const both = (diff: Diff) => { if (diff[1] || a.empty) a.push(diff); if (diff[1] || b.empty) b.push(diff); };
  for (const diff of diffs) {
    if (diff[0] !== EQUAL) { (diff[0] === DELETE ? a : b).add(diff[1]); continue; }
    const pieces = diff[1].split('\n');
    if (pieces.length === 1) { both(diff); continue; }
    pieces.forEach((piece, i) => {
      const part: Diff = [EQUAL, piece];
      if (i === 0) {
        if (a.empty && b.empty) { a.flush(); b.flush(); lines.push(part); } else { both(part); a.flush(); b.flush(); }
      } else if (i < pieces.length - 1) lines.push(part);
      else if (piece) both(part);
    });
  }
  a.flush();
  b.flush();
  return lines;
}
export function stringsUnified(a: string, b: string, o: DiffOptions): string {
  if (a !== b && a && b) {
    const lines = a.includes('\n') || b.includes('\n'), diffs = stringsRaw(lines ? a + '\n' : a, lines ? b + '\n' : b);
    if (diffs.some(([kind, text], i) => kind === EQUAL && (!lines || i !== diffs.length - 1 || text !== '\n'))) return printLines(alignedLines(diffs), o);
  }
  return linesUnified(a.split('\n'), b.split('\n'), o);
}

const noDifference = 'Compared values have no visual difference.';
const similar = 'Compared values serialize to the same structure.\nPrinting internal object structure without calling `toJSON` instead.';
const byText = (list: any[]) => list.sort();
/** null: the two can't be shown as a diff. */
export function diffValues(a: any, b: any, o: DiffOptions = {}): string | null {
  if (Object.is(a, b)) return dim(noDifference);
  const type = getType(a);
  let expected = type, textMatcher = false;
  if (type === 'object' && typeof a.asymmetricMatch === 'function') {
    if (a.$$typeof !== asymmetricSymbol || typeof a.getExpectedType !== 'function') return null;
    expected = a.getExpectedType();
    textMatcher = expected === 'string';
  }
  if (expected !== getType(b)) return `  Comparing two different types of values. Expected ${green(expected)} but received ${red(getType(b))}.`;
  if (textMatcher) return null;
  switch (type) {
    case 'string': return linesUnified(escapeControls(a).split('\n'), escapeControls(b).split('\n'), o);
    case 'boolean': case 'number': {
      const x = format(a, formatOptions()), y = format(b, formatOptions());
      return x === y ? dim(noDifference) : linesUnified([x], [y], o);
    }
    case 'map': return diffObjects(new Map(byText([...a])), new Map(byText([...b])), o);
    case 'set': return diffObjects(new Set(byText([...a])), new Set(byText([...b])), o);
  }
  return diffObjects(a, b, o);
}
function diffObjects(a: any, b: any, o: DiffOptions): string {
  let result: string | undefined, failed = false;
  try { result = diffFormatted(a, b, o, true, Infinity); } catch { failed = true; }
  if (result !== undefined && result !== dim(noDifference)) return result;
  result = diffFormatted(a, b, o, false, 10);
  return result === dim(noDifference) || failed ? result : `${dim(similar)}\n\n${result}`;
}
function diffFormatted(a: any, b: any, o: DiffOptions, callToJSON: boolean, maxDepth: number): string {
  // Lines are compared without their indentation, so that something that only moved deeper is the same.
  const flat = formatOptions({ callToJSON, maxDepth, indent: 0 }), a0 = format(a, flat), b0 = format(b, flat);
  if (a0 === b0) return dim(noDifference);
  const deep = formatOptions({ callToJSON, maxDepth });
  let shownA = format(a, deep).split('\n'), shownB = format(b, deep).split('\n'), linesA = a0.split('\n'), linesB = b0.split('\n');
  if (noLines(shownA) && noLines(linesA)) shownA = linesA = [];
  if (noLines(shownB) && noLines(linesB)) shownB = linesB = [];
  if (shownA.length !== linesA.length || shownB.length !== linesB.length) return linesUnified(shownA, shownB, o);
  const diffs = linesRaw(linesA, linesB);
  let i = 0, j = 0;
  for (const diff of diffs) {
    if (diff[0] === DELETE) diff[1] = shownA[i++];
    else { if (diff[0] === EQUAL) i++; diff[1] = shownB[j++]; }
  }
  return printLines(diffs, o);
}
