import { EventEmitter } from './events.ts';
import { MessageEvent } from './event_target.ts';
const N = globalThis.__blinkrun;

export class MessagePort extends (EventEmitter as any) {
  _other: any = null; _handler: any = null; _closed = false;
  get onmessage() { return this._handler; }
  set onmessage(handler: any) { this._handler = handler; }
  postMessage(message: any) { const data = N.structuredClone(message), other = this._other; setImmediate(() => { if (other._closed) return; other._handler?.(new MessageEvent('message', { data })); other.emit('message', data); }); }
  addEventListener(type: string, callback: any) { this.on(type, (data: any) => callback(new MessageEvent(type, { data }))); }
  start() {}
  close() { this._closed = true; }
  ref() {}
  unref() {}
}
export class MessageChannel { port1 = new MessagePort(); port2 = new MessagePort(); constructor() { this.port1._other = this.port2; this.port2._other = this.port1; } }
export class BroadcastChannel extends (EventEmitter as any) { name: string; constructor(name: string) { super(); this.name = name; } postMessage() {} close() {} }
export class Worker { constructor() { throw new Error('worker_threads.Worker is not there in Blinkrun'); } }
export const isMainThread = true, parentPort = null, workerData = null, threadId = 0, resourceLimits = {}, SHARE_ENV = Symbol('SHARE_ENV');
export const markAsUntransferable = () => {}, moveMessagePortToContext = (port: any) => port, receiveMessageOnPort = () => undefined;
export default { Worker, MessagePort, MessageChannel, BroadcastChannel, isMainThread, parentPort, workerData, threadId, resourceLimits, SHARE_ENV, markAsUntransferable, moveMessagePortToContext, receiveMessageOnPort };
