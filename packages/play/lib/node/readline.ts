import { EventEmitter } from './events.ts';
export class Interface extends (EventEmitter as any) {
  _input: any;
  constructor(options: any) {
    super();
    this._input = options.input;
    let rest = '';
    this._input?.setEncoding?.('utf8');
    this._input?.on('data', (chunk: any) => { const lines = (rest + chunk).split(/\r\n|\n|\r/); rest = lines.pop()!; for (const line of lines) this.emit('line', line); });
    this._input?.on('end', () => { if (rest) this.emit('line', rest); this.close(); });
  }
  question(_: string, options: any, callback?: any) { (callback ?? options)(''); }
  close() { if (!this.closed) { this.closed = true; this.emit('close'); } }
  setPrompt() {}
  prompt() {}
  async *[Symbol.asyncIterator]() { const lines: string[] = []; let wake: any; this.on('line', (l: string) => { lines.push(l); wake?.(); }); this.on('close', () => wake?.()); for (;;) { while (lines.length) yield lines.shift(); if (this.closed) return; await new Promise<void>(resolve => (wake = resolve)); } }
}
export const createInterface = (input: any, output?: any) => new Interface(input?.input ? input : { input, output });
export const cursorTo = (s: any, x: number, y?: number) => s.cursorTo(x, y), moveCursor = (s: any, x: number, y: number) => s.moveCursor(x, y), clearLine = (s: any, d: number) => s.clearLine(d), clearScreenDown = (s: any) => s.write('\u001b[0J'), emitKeypressEvents = () => {};
export default { Interface, createInterface, cursorTo, moveCursor, clearLine, clearScreenDown, emitKeypressEvents };
