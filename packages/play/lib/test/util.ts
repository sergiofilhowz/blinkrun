/** Small things that the runner, the worker and the tests' own API share. */
import { library } from '../node/errors.ts';
import * as path from '../node/path.ts';
import { framesOf, stackLines } from '../client/stack.ts';
import type { Location } from '../client/stack.ts';

const N = globalThis.__blinkrun;

export const sha1 = (text: string): string => N.text.decode(N.crypto.hash('sha1', N.text.encode(text, 'utf8')), 'hex');
export const sanitize = (text: string): string => text.replace(/[\x00-\x2C\x2E-\x2F\x3A-\x40\x5B-\x60\x7B-\x7F]+/g, '-');
/** So long that Windows can still delete the files. */
export const shortName = 60;
export function trimLong(text: string, length = 100): string {
  if (text.length <= length) return text;
  const middle = `-${sha1(text).slice(0, 5)}-`, start = Math.floor((length - middle.length) / 2), end = length - middle.length - start;
  return text.slice(0, start) + middle + text.slice(-end);
}
export const relativeFile = (file: string): string => (path.isAbsolute(file) ? path.relative(N.process.cwd(), file) : file);
export const formatLocation = (location: Location | undefined): string => (location ? `${relativeFile(location.file)}:${location.line}:${location.column}` : '<builtin>');
export const errorWithFile = (file: string, message: string) => new Error(`${relativeFile(file)}: ${message}`);

export interface TestError { message?: string; stack?: string; value?: string; cause?: TestError; location?: Location; snippet?: string }
/** An error as reporters get it: only the frames of the user's code. */
export function serializeError(error: any): TestError {
  if (!(error instanceof Error)) return { value: library('node/inspect.ts').inspect(error) };
  const head = (error.name ? error.name + ': ' : '') + error.message, lines = stackLines(framesOf(error));
  return { message: head, stack: lines.length ? `${head}\n${lines.join('\n')}` : head, cause: error.cause instanceof Error ? serializeError(error.cause) : undefined };
}

export function deferred<T = void>() {
  let resolve!: (value: T) => void, reject!: (error: any) => void;
  const promise = new Promise<T>((yes, no) => { resolve = yes; reject = no; });
  return { promise, resolve, reject, done: false };
}
/** `deadline` in the time of N.now(); 0: none. */
export async function raceDeadline<T>(run: () => Promise<T>, deadline: number): Promise<{ timedOut: boolean; result?: T }> {
  if (!deadline) return { timedOut: false, result: await run() };
  let timer = 0;
  const late = new Promise<{ timedOut: boolean }>(resolve => { timer = N.setTimer(() => resolve({ timedOut: true }), Math.max(0, deadline - N.now()), false); });
  try { return await Promise.race([run().then(result => ({ timedOut: false, result })), late]); } finally { N.clearTimer(timer); }
}
/** Folders are made with what is missing above them. */
export function makeFolder(folder: string) {
  if (N.fs.stat(folder, true)) return;
  makeFolder(path.dirname(folder));
  try { N.fs.mkdir(folder, 0o777); } catch (error: any) { if (error.code !== 'EEXIST') throw error; }
}
export function writeFile(file: string, data: string | Uint8Array) {
  makeFolder(path.dirname(file));
  N.fs.writeFile(file, typeof data === 'string' ? N.text.encode(data, 'utf8') : data, 'w', 0o666);
}
export const exists = (file: string): boolean => !!N.fs.stat(file, true);
