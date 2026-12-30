/** The lines around a place, as Babel's code frame shows them. */
import { bold, gray, red } from './colors.ts';

export function codeFrame(source: string, line: number, column: number, message = '', linesAbove = 2, linesBelow = 3): string {
  const lines = source.split(/\r\n|[\n\r\u2028\u2029]/), start = Math.max(line - linesAbove - 1, 0), end = Math.min(lines.length, line + linesBelow), width = String(end).length;
  const marker = (text: string) => red(bold(text));
  return lines.slice(start, end).map((text, i) => {
    const number = start + 1 + i, gutter = ` ${String(number).padStart(width)} |`, shown = text ? ` ${text}` : '';
    if (number !== line) return ` ${gray(gutter)}${shown}`;
    const place = column ? `\n ${gray(gutter.replace(/\d/g, ' '))} ${text.slice(0, Math.max(column - 1, 0)).replace(/[^\t]/g, ' ')}${marker('^')}${message ? ' ' + marker(message) : ''}` : '';
    return `${marker('>')}${gray(gutter)}${shown}${place}`;
  }).join('\n');
}
