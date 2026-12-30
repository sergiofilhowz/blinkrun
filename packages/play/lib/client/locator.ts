import { api, isString } from './api.ts';
import { actOptions, defineActions, evaluate, makeHandle, saveBytes, screenshotOptions } from './handles.ts';
import { byAltText, byLabel, byPlaceholder, byRole, byTestId, byText, byTitle, forText } from './strings.ts';
import { valid } from './valid.ts';

const N = globalThis.__blinkrun;
const inspect = Symbol.for('nodejs.util.inspect.custom');
const describe = (selector: string): string => N.requireModule('blinkrun:client/locators.ts').describeSelector(selector);

/** `getBy…`: on Page, Frame, Locator and FrameLocator; each has its `locator`. */
export function defineGetBy(type: any) {
  const methods: Record<string, any> = {
    getByTestId(this: any, id: any) { return this.locator(byTestId(id)); },
    getByAltText(this: any, text: any, options?: any) { return this.locator(byAltText(text, options)); },
    getByLabel(this: any, text: any, options?: any) { return this.locator(byLabel(text, options)); },
    getByPlaceholder(this: any, text: any, options?: any) { return this.locator(byPlaceholder(text, options)); },
    getByText(this: any, text: any, options?: any) { return this.locator(byText(text, options)); },
    getByTitle(this: any, text: any, options?: any) { return this.locator(byTitle(text, options)); },
    getByRole(this: any, role: string, options?: any) { return this.locator(byRole(role, options)); },
  };
  for (const name of Object.keys(methods)) Object.defineProperty(type.prototype, name, { value: methods[name], writable: true, configurable: true });
}

export class Locator {
  _frame: any;
  _selector: string;
  constructor(frame: any, selector: string, options?: any) {
    this._frame = frame;
    this._selector = selector;
    if (options?.hasText) this._selector += ` >> internal:has-text=${forText(options.hasText, false)}`;
    if (options?.hasNotText) this._selector += ` >> internal:has-not-text=${forText(options.hasNotText, false)}`;
    if (options?.has) {
      if (options.has._frame !== frame) throw new Error('Inner "has" locator must belong to the same frame.');
      this._selector += ' >> internal:has=' + JSON.stringify(options.has._selector);
    }
    if (options?.hasNot) {
      if (options.hasNot._frame !== frame) throw new Error('Inner "hasNot" locator must belong to the same frame.');
      this._selector += ' >> internal:has-not=' + JSON.stringify(options.hasNot._selector);
    }
    if (options?.visible !== undefined) this._selector += ` >> visible=${options.visible ? 'true' : 'false'}`;
  }
  _same(other: Locator) { if (other._frame !== this._frame) throw new Error('Locators must belong to the same frame.'); return other._selector; }
  _equals(other: Locator) { return this._frame === other._frame && this._selector === other._selector; }
  _act(action: any, params: any, options?: any) { return N.act(this._frame._id, this._selector, action, params, actOptions(this._frame._timeouts, options, true)); }
  _api(name: string, title: string, run: () => Promise<any>, group?: string) { return api('locator.' + name, title, run, this._selector, group); }

  page() { return this._frame.page(); }
  locator(what: any, options?: any) { return new Locator(this._frame, isString(what) ? this._selector + ' >> ' + what : this._selector + ' >> internal:chain=' + JSON.stringify(this._same(what)), options); }
  frameLocator(selector: string) { return new FrameLocator(this._frame, this._selector + ' >> ' + selector); }
  filter(options?: any) { return new Locator(this._frame, this._selector, options); }
  contentFrame() { return new FrameLocator(this._frame, this._selector); }
  describe(text: string) { return new Locator(this._frame, this._selector + ' >> internal:describe=' + JSON.stringify(text)); }
  description(): string | null { return N.requireModule('blinkrun:client/locators.ts').customDescription(this._selector) ?? null; }
  first() { return new Locator(this._frame, this._selector + ' >> nth=0'); }
  last() { return new Locator(this._frame, this._selector + ' >> nth=-1'); }
  nth(index: number) { return new Locator(this._frame, this._selector + ` >> nth=${index}`); }
  and(other: Locator) { return new Locator(this._frame, this._selector + ' >> internal:and=' + JSON.stringify(this._same(other))); }
  or(other: Locator) { return new Locator(this._frame, this._selector + ' >> internal:or=' + JSON.stringify(this._same(other))); }

  boundingBox(options?: any) { return this._api('boundingBox', 'Bounding box', () => this._act('boundingBox', {}, options)); }
  clear(options: any = {}) { return this._api('clear', 'Clear', () => this._act('fill', { value: '' }, options)); }
  blur(options?: any) { return this._api('blur', 'Blur', () => this._act('blur', {}, options)); }
  dragTo(target: Locator, options: any = {}) { return this._api('dragTo', 'Drag and drop', () => this._act('dragTo', { target: target._selector, sourcePosition: options.sourcePosition, targetPosition: options.targetPosition, steps: options.steps }, options)); }
  highlight() { return this._api('highlight', 'Highlight element', () => this._act('highlight', {}), 'configuration'); }
  pressSequentially(text: string, options: any = {}) { return this._api('pressSequentially', `Type "${text}"`, () => this._act('type', { text: String(valid('string', text, 'text')), delay: options.delay }, options)); }
  setChecked(checked: boolean, options?: any) { return this._api('setChecked', checked ? 'Check' : 'Uncheck', () => (checked ? (this as any).check(options) : (this as any).uncheck(options))); }
  scrollIntoViewIfNeeded(options?: any) { return this._api('scrollIntoViewIfNeeded', 'Scroll into view', () => this._act('scrollIntoView', {}, options)); }
  selectText(options?: any) { return this._api('selectText', 'Select text', () => this._act('selectText', {}, options)); }
  screenshot(options: any = {}) { return this._api('screenshot', 'Screenshot', async () => saveBytes(await this._act('screenshot', screenshotOptions(options, this._frame._timeouts), options), options.path)); }
  ariaSnapshot(options?: any) { return this._api('ariaSnapshot', 'Aria snapshot', () => this._act('ariaSnapshot', { mode: options?.mode, depth: options?.depth }, options)); }
  isVisible(options?: any) { return this._api('isVisible', 'Is visible', () => N.query(this._frame._id, this._selector, 'isVisible', { strict: true, ...options }), 'getter'); }
  isHidden(options?: any) { return this._api('isHidden', 'Is hidden', () => N.query(this._frame._id, this._selector, 'isHidden', { strict: true, ...options }), 'getter'); }
  count() { return this._api('count', 'Query count', () => N.query(this._frame._id, this._selector, 'count', {})); }
  all() { return this._api('all', 'Query count', async () => Array.from({ length: await N.query(this._frame._id, this._selector, 'count', {}) }, (_, i) => this.nth(i))); }
  allInnerTexts() { return this._api('allInnerTexts', 'Evaluate', () => N.query(this._frame._id, this._selector, 'allInnerTexts', {})); }
  allTextContents() { return this._api('allTextContents', 'Evaluate', () => N.query(this._frame._id, this._selector, 'allTextContents', {})); }
  _evaluate(fn: any, arg: any, options: any) { return evaluate(this._frame._id, fn, arg, { selector: this._selector, strict: true, ...options }); }
  evaluate(fn: any, arg?: any, options?: any) { return this._api('evaluate', 'Evaluate', () => this._evaluate(fn, arg, { timeout: this._frame._timeouts.timeout(options) })); }
  evaluateHandle(fn: any, arg?: any, options?: any) { return this._api('evaluateHandle', 'Evaluate', async () => makeHandle(await this._evaluate(fn, arg, { timeout: this._frame._timeouts.timeout(options), returnHandle: true }), this._frame)); }
  evaluateAll(fn: any, arg?: any) { return this._api('evaluateAll', 'Evaluate', () => this._evaluate(fn, arg, { all: true, strict: false })); }
  elementHandle(options?: any) { return this._api('elementHandle', 'Wait for selector', async () => makeHandle(await this._act('waitForSelector', { state: 'attached', handle: true }, options), this._frame)); }
  elementHandles() { return this._api('elementHandles', 'Query selector all', async () => (await N.query(this._frame._id, this._selector, 'handles', {})).map((info: any) => makeHandle(info, this._frame))); }
  waitFor(options?: any) { return this._api('waitFor', 'Wait for selector', async () => { await this._act('waitForSelector', { state: options?.state ?? 'visible' }, options); }); }
  toString() { return describe(this._selector); }
  [inspect]() { return this.toString(); }
}
defineGetBy(Locator);
defineActions(Locator, 'locator', (self, args) => [self._frame._id, self._selector, args, self._frame._timeouts, true]);

export class FrameLocator {
  _frame: any;
  _frameSelector: string;
  constructor(frame: any, selector: string) { this._frame = frame; this._frameSelector = selector; }
  locator(what: any, options?: any) {
    if (!isString(what) && what._frame !== this._frame) throw new Error('Locators must belong to the same frame.');
    return new Locator(this._frame, this._frameSelector + ' >> internal:control=enter-frame >> ' + (isString(what) ? what : (what as any)._selector), options);
  }
  owner() { return new Locator(this._frame, this._frameSelector); }
  frameLocator(selector: string) { return new FrameLocator(this._frame, this._frameSelector + ' >> internal:control=enter-frame >> ' + selector); }
  first() { return new FrameLocator(this._frame, this._frameSelector + ' >> nth=0'); }
  last() { return new FrameLocator(this._frame, this._frameSelector + ' >> nth=-1'); }
  nth(index: number) { return new FrameLocator(this._frame, this._frameSelector + ` >> nth=${index}`); }
}
defineGetBy(FrameLocator);
