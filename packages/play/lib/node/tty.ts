import process from './process.ts';
export const isatty = (fd: number) => globalThis.__blinkrun.process.isTTY(fd);
export const WriteStream: any = process.stdout.constructor, ReadStream: any = process.stdin.constructor;
export default { isatty, WriteStream, ReadStream };
