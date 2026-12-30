import { api, assert, check, isString, wrap } from './api.ts';
import { ArgumentError } from './errors.ts';
import { objects } from './emitter.ts';
import { mimeOf } from './strings.ts';
import { types, valid, validOptions } from './valid.ts';
import type { ActOptions, HandleInfo } from '../native.d.ts';

const N = globalThis.__blinkrun;
export const tooMany = (count: number, max: number) => { if (count > max) throw new Error('Too many arguments. If you need to pass more than 1 argument to the function wrap them in an object.'); };

/** `target`: a frame or a worker, or 0 with a handle. */
export function evaluate(target: number, fn: any, argument: any, options: any = {}): Promise<any> {
  return N.evaluate(target, String(fn), typeof fn === 'function', argument, options);
}
export function makeHandle(info: HandleInfo | null, owner: any): any {
  return !info ? null : info.element ? new ElementHandle(info, owner) : new JSHandle(info, owner);
}

export class JSHandle {
  /** The native half finds a handle in an argument by this. */
  __handle: number;
  _preview: string;
  /** The frame it came from, or a worker. */
  _owner: any;
  constructor(info: HandleInfo, owner: any) { this.__handle = info.handle; this._preview = info.preview; this._owner = owner; }
  get _kind(): string { return this instanceof ElementHandle ? 'elementHandle' : 'jsHandle'; }
  evaluate(fn: any, arg?: any) { return api(`${this._kind}.evaluate`, 'Evaluate', () => evaluate(0, fn, arg, { handle: this.__handle })); }
  evaluateHandle(fn: any, arg?: any) { return api(`${this._kind}.evaluateHandle`, 'Evaluate', async () => makeHandle(await evaluate(0, fn, arg, { handle: this.__handle, returnHandle: true }), this._owner)); }
  getProperty(name: string) { return api(`${this._kind}.getProperty`, 'Get JS property', async () => makeHandle(await evaluate(0, (object: any, key: string) => object[key], name, { handle: this.__handle, returnHandle: true }), this._owner), undefined, 'getter'); }
  getProperties() { return api(`${this._kind}.getProperties`, 'Get property list', async () => new Map((await N.handleProperties(this.__handle)).map(([name, info]) => [name, makeHandle(info, this._owner)])), undefined, 'getter'); }
  jsonValue() { return api(`${this._kind}.jsonValue`, 'Get JSON value', () => evaluate(0, (value: any) => value, undefined, { handle: this.__handle }), undefined, 'getter'); }
  asElement(): any { return null; }
  async dispose() { N.disposeHandle(this.__handle); }
  [(Symbol as any).asyncDispose ?? Symbol.for('nodejs.asyncDispose')]() { return this.dispose(); }
  toString() { return this._preview; }
}

export function actOptions(timeouts: any, options: any = {}, strict?: boolean): ActOptions {
  validOptions(options);
  return { timeout: valid('float', timeouts.timeout(options), 'timeout'), strict: options.strict ?? strict, force: options.force, trial: options.trial, noWaitAfter: options.noWaitAfter };
}
const pointer = (options: any = {}) => ({ button: options.button, clickCount: options.clickCount, delay: options.delay, position: options.position, modifiers: options.modifiers, steps: options.steps });

export function selectValues(values: any): any {
  if (values === null || values === undefined) return {};
  if (!Array.isArray(values)) values = [values];
  if (!values.length) return {};
  for (let i = 0; i < values.length; i++) check(values[i] !== null, `options[${i}]: expected object, got null`);
  if (values[0] instanceof ElementHandle) return { elements: values.map((v: any) => v.__handle) };
  if (isString(values[0])) return { options: values.map((valueOrLabel: string) => ({ valueOrLabel })) };
  return valid(types.choices, { options: values });
}
export async function inputFiles(files: any): Promise<any> {
  const items = Array.isArray(files) ? files : [files];
  if (items.some(item => typeof item === 'string')) {
    if (!items.every(item => typeof item === 'string')) throw new ArgumentError('File paths cannot be mixed with buffers');
    const fs = N.requireModule('blinkrun:node/fs.ts'), path = N.requireModule('blinkrun:node/path.ts');
    const paths: string[] = [];
    let directory: string | undefined;
    for (const item of items) {
      let isDirectory: boolean;
      try { isDirectory = fs.statSync(item).isDirectory(); } catch (error: any) { throw Object.assign(new ArgumentError(error.message), { code: error.code, errno: error.errno, syscall: error.syscall, path: error.path }); }
      if (!isDirectory) { paths.push(path.resolve(item)); continue; }
      if (directory) throw new ArgumentError('Multiple directories are not supported');
      directory = path.resolve(item);
    }
    if (paths.length && directory) throw new ArgumentError('File paths must be all files or a single directory');
    return directory ? { directory } : { paths };
  }
  if (items.reduce((size, item) => size + (item.buffer?.byteLength ?? 0), 0) >= 50 * 1024 * 1024) throw new ArgumentError('Cannot set buffer larger than 50Mb, please write it to a file and pass its path instead.');
  return { payloads: items.map(({ name, mimeType, buffer }) => ({ name, mimeType: mimeType || mimeOf(name) || 'application/octet-stream', buffer })) };
}

/** What acts on one element: [title, group, run(target, selector, arguments, timeouts, strict)]. Page, Frame, Locator and ElementHandle have them all. */
type Run = (target: number, selector: string, args: any[], timeouts: any, strict?: boolean) => Promise<any>;
const quoted = (text: string) => (args: any[]) => `${text} "${args[0]}"`;
const getter = (action: any): Run => (target, selector, [options], timeouts, strict) => N.act(target, selector, action, {}, actOptions(timeouts, options, strict));
const byPointer = (action: any): Run => (target, selector, [options], timeouts, strict) => N.act(target, selector, action, pointer(options), actOptions(timeouts, options, strict));
export const elementActions: Record<string, [string | ((args: any[]) => string), string | undefined, Run]> = {
  click: ['Click', undefined, byPointer('click')],
  dblclick: ['Double click', undefined, byPointer('dblclick')],
  tap: ['Tap', undefined, byPointer('tap')],
  hover: ['Hover', undefined, byPointer('hover')],
  check: ['Check', undefined, byPointer('check')],
  uncheck: ['Uncheck', undefined, byPointer('uncheck')],
  fill: [quoted('Fill'), undefined, (t, s, [value, options], timeouts, strict) => { return N.act(t, s, 'fill', { value: String(valid('string', value, 'value')) }, actOptions(timeouts, options, strict)); }],
  type: [quoted('Type'), undefined, (t, s, [text, options], timeouts, strict) => N.act(t, s, 'type', { text: String(valid('string', text, 'text')), delay: options?.delay }, actOptions(timeouts, options, strict))],
  press: [quoted('Press'), undefined, (t, s, [key, options], timeouts, strict) => N.act(t, s, 'press', { key: valid('string', key, 'key'), delay: options?.delay }, actOptions(timeouts, options, strict))],
  selectOption: ['Select option', undefined, (t, s, [values, options], timeouts, strict) => N.act(t, s, 'selectOption', selectValues(values), actOptions(timeouts, options, strict))],
  setInputFiles: ['Set input files', undefined, async (t, s, [files, options], timeouts, strict) => N.act(t, s, 'setInputFiles', await inputFiles(files), actOptions(timeouts, options, strict))],
  focus: ['Focus', undefined, getter('focus')],
  dispatchEvent: [quoted('Dispatch'), undefined, (t, s, [type, eventInit, options], timeouts, strict) => N.act(t, s, 'dispatchEvent', { type, eventInit: eventInit ?? {} }, actOptions(timeouts, options, strict))],
  textContent: ['Get text content', 'getter', getter('textContent')],
  innerText: ['Get inner text', 'getter', getter('innerText')],
  innerHTML: ['Get HTML', 'getter', getter('innerHTML')],
  inputValue: ['Get input value', 'getter', getter('inputValue')],
  getAttribute: [quoted('Get attribute'), 'getter', (t, s, [name, options], timeouts, strict) => N.act(t, s, 'getAttribute', { name: valid('string', name, 'name') }, actOptions(timeouts, options, strict))],
  isChecked: ['Is checked', 'getter', getter('isChecked')],
  isDisabled: ['Is disabled', 'getter', getter('isDisabled')],
  isEditable: ['Is editable', 'getter', getter('isEditable')],
  isEnabled: ['Is enabled', 'getter', getter('isEnabled')],
};
/** Puts them on a class. `where` gives the target, the selector, the arguments behind it and whether it must be strict. */
export function defineActions(type: any, name: string, where: (self: any, args: any[]) => [target: number, selector: string, args: any[], timeouts: any, strict?: boolean]) {
  for (const action of Object.keys(elementActions)) {
    const [title, group, run] = elementActions[action], apiName = `${name}.${action}`;
    Object.defineProperty(type.prototype, action, { writable: true, configurable: true, value(...all: any[]) {
      const [target, selector, args, timeouts, strict] = where(this, all);
      return api(apiName, typeof title === 'string' ? title : title(args), () => run(target, selector, args, timeouts, strict), selector || undefined, group);
    } });
  }
}

export function screenshotOptions(options: any, timeouts: any): any {
  const { path, mask, timeout: _, type, ...rest } = options;
  let kind = type;
  if (!kind && path) {
    const mime = mimeOf(path);
    if (mime !== 'image/png' && mime !== 'image/jpeg') throw new ArgumentError(`path: unsupported mime type "${mime}"`);
    kind = mime.slice(6);
  }
  valid(types.screenshot, options);
  return { ...rest, type: kind, mask: mask?.map((locator: any) => ({ frame: locator._frame._id, selector: locator._selector })), timeout: timeouts.timeout(options) };
}
export async function saveBytes(bytes: any, path?: string): Promise<any> {
  const buffer = wrap(bytes);
  if (path) {
    const fs = N.requireModule('blinkrun:node/fs.ts');
    fs.mkdirSync(N.requireModule('blinkrun:node/path.ts').dirname(path), { recursive: true });
    fs.writeFileSync(path, buffer);
  }
  return buffer;
}

const elementStates = ['visible', 'hidden', 'stable', 'enabled', 'disabled', 'editable'];
export class ElementHandle extends JSHandle {
  get _timeouts() { return this._owner._page._timeouts; }
  asElement(): any { return this; }
  _query(kind: any, selector: string, options: any = {}) { return N.query(this.__handle, selector, kind, options); }
  _act(action: any, params: any = {}, options?: any) { return N.act(this.__handle, '', action, params, actOptions(this._timeouts, options)); }
  ownerFrame() { return api('elementHandle.ownerFrame', 'Get owner frame', async () => objects.get(await this._act('ownerFrame')) ?? null, undefined, 'getter'); }
  contentFrame() { return api('elementHandle.contentFrame', 'Get content frame', async () => objects.get(await this._act('contentFrame')) ?? null, undefined, 'getter'); }
  isHidden() { return api('elementHandle.isHidden', 'Is hidden', () => this._act('isHidden'), undefined, 'getter'); }
  isVisible() { return api('elementHandle.isVisible', 'Is visible', () => this._act('isVisible'), undefined, 'getter'); }
  boundingBox() { return api('elementHandle.boundingBox', 'Get bounding box', () => this._act('boundingBox')); }
  scrollIntoViewIfNeeded(options?: any) { return api('elementHandle.scrollIntoViewIfNeeded', 'Scroll into view', () => this._act('scrollIntoView', {}, options)); }
  selectText(options?: any) { return api('elementHandle.selectText', 'Select text', () => this._act('selectText', {}, options)); }
  async setChecked(checked: boolean, options?: any) { return checked ? (this as any).check(options) : (this as any).uncheck(options); }
  screenshot(options: any = {}) { return api('elementHandle.screenshot', 'Screenshot', async () => saveBytes(await this._act('screenshot', screenshotOptions(options, this._timeouts), options), options.path)); }
  $(selector: string) { return api('elementHandle.$', 'Query selector', async () => makeHandle(await this._query('handle', selector), this._owner), selector); }
  $$(selector: string) { return api('elementHandle.$$', 'Query selector all', async () => (await this._query('handles', selector)).map((info: any) => makeHandle(info, this._owner)), selector); }
  $eval(selector: string, fn: any, arg?: any) { return api('elementHandle.$eval', 'Evaluate', async () => { const element = await this._query('handle', selector); if (!element) throw new Error(`Failed to find element matching selector "${selector}"`); return evaluate(0, fn, arg, { handle: element.handle }); }, selector); }
  $$eval(selector: string, fn: any, arg?: any) { return api('elementHandle.$$eval', 'Evaluate', () => evaluate(this.__handle, fn, arg, { selector, all: true }), selector); }
  waitForElementState(state: any, options?: any) {
    return api('elementHandle.waitForElementState', 'Wait for state', async () => { assert(elementStates.includes(state), `state: expected one of (${elementStates.join('|')})`); return this._act('waitForElementState', { state }, options); });
  }
  waitForSelector(selector: string, options: any = {}) { return api('elementHandle.waitForSelector', 'Wait for selector', async () => makeHandle(await N.act(this.__handle, selector, 'waitForSelector', { state: options.state ?? 'visible', handle: true }, actOptions(this._timeouts, options)), this._owner), selector); }
}
defineActions(ElementHandle, 'elementHandle', (self, args) => [self.__handle, '', args, self._timeouts]);
