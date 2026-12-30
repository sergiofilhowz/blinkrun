/** Playwright's errors, and Failures of the native half as such. (See NOTICE.) */
import { dim } from './colors.ts';

export class TimeoutError extends Error {
  constructor(message: string) { super(message); this.name = 'TimeoutError'; }
}
export class TargetClosedError extends Error {
  constructor(cause?: string) { super(cause || 'Target page, context or browser has been closed'); }
}
export const isTargetClosed = (error: any) => error instanceof TargetClosedError;

/** Adapted from Playwright's server/callLog.js: repeated passages of a retried action once, with their count. */
function repeatedPassages(lines: string[]): { sequence: string[]; count: number }[] {
  const result: { sequence: string[]; count: number }[] = [];
  let i = 0;
  while (i < lines.length) {
    let bestLength = 1, bestCount = 1;
    const longest = Math.floor((lines.length - i) / 2);
    for (let length = 1; length <= longest; length++) {
      if (lines[i] !== lines[i + length]) continue;
      let count = 1;
      for (; i + (count + 1) * length <= lines.length; count++) {
        let same = true;
        for (let k = 0; k < length && same; k++) same = lines[i + k] === lines[i + count * length + k];
        if (!same) break;
      }
      if (count > 1 && length * count > bestLength * bestCount) { bestLength = length; bestCount = count; }
    }
    result.push({ sequence: lines.slice(i, i + bestLength), count: bestCount });
    i += bestLength * bestCount;
  }
  return result;
}
export function callLogLines(log: string[]): string[] {
  const lines: string[] = [];
  for (const { sequence, count } of repeatedPassages(log)) {
    const times = `${count} \xd7 `;
    sequence.forEach((line, i) => {
      const indent = '  ' + /^\s*/.exec(line)![0];
      lines.push(indent + (count === 1 ? '- ' : i === 0 ? times : ' '.repeat(times.length - 2) + '- ') + line.trim());
    });
  }
  return lines;
}
export function callLogText(log: string[] | undefined): string {
  return log?.some(line => line) ? `\nCall log:\n${dim(callLogLines(log).join('\n'))}\n` : '';
}

/** Playwright checks some arguments before its calls begin: these errors don't name the call. */
export class ArgumentError extends Error {}
export const unnamed = (error: any) => error instanceof ArgumentError || (typeof error?.message === 'string' && /^(Attempting to serialize unexpected value|Error reading storage state from )/.test(error.message));

export function toError(failure: any): any {
  if (failure instanceof Error || failure === null || typeof failure !== 'object' || typeof failure.message !== 'string') return failure;
  const message = failure.message + callLogText(failure.log);
  const error: any = failure.name === 'TimeoutError' ? new TimeoutError(message) : failure.name === 'TargetClosedError' ? new TargetClosedError(message) : new Error(message);
  if (failure.name && failure.name !== 'TargetClosedError') error.name = failure.name;
  if (failure.stack) error.stack = failure.stack;
  return error;
}
/** An exception of the page, for `pageerror`: with the page's stack, or the thrown value itself. */
export function pageError(failure: any): any {
  if ('value' in failure && failure.value !== undefined && !failure.message) return failure.value;
  const error = new Error(failure.message);
  error.name = failure.name;
  error.stack = failure.stack ?? '';
  return error;
}
