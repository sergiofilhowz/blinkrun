/** `playwright`: browser types, browsers, devices, selectors. */
import { api, assert, currentCall, instrumentation, pace } from './api.ts';
import { BrowserContext, contextOptions } from './context.ts';
import { Emitter } from './emitter.ts';
import { TimeoutError } from './errors.ts';
import { initScript } from './page.ts';
import { testId } from './strings.ts';
import type { APIRequestContext } from './fetch.ts';

const N = globalThis.__blinkrun;

const DIRECTORY = 0o040000;
const hasFont = (folder: string): boolean => {
  let entries: [string, number][];
  try { entries = N.fs.readdir(folder); } catch { return false; }
  return entries.some(([name, type]) => type !== DIRECTORY && /\.(ttf|otf|ttc)$/.test(name)) || entries.some(([name, type]) => type === DIRECTORY && hasFont(`${folder}/${name}`));
};
let fontsSeen = false;
/** Nothing can be laid out without a single font, and a bare container has none. */
function checkFonts() {
  fontsSeen ||= N.fontFolders.split(':').some(hasFont);
  if (!fontsSeen) throw new Error(`There are no fonts on this machine, and a page needs at least one. Install some:

    apt-get install fonts-liberation     # Debian, Ubuntu
    dnf install liberation-fonts         # Fedora, RHEL

Looked in ${N.fontFolders.replaceAll(':', ', ')}. BLINKRUN_FONTS names other folders.`);
}

export class Browser extends Emitter {
  _type: BrowserType;
  _contexts = new Set<BrowserContext>();
  _connected = true;
  _closeReason?: string;
  _options: any;
  constructor(type: BrowserType, options: any) { super(0); this._type = type; this._options = options; }
  browserType() { return this._type; }
  contexts() { return [...this._contexts]; }
  version() { return N.browserVersion; }
  isConnected() { return this._connected; }
  newContext(options: any = {}) { return api('browser.newContext', 'Create context', () => this._newContext(options)); }
  async _newContext(options: any) {
    options = { ...options };
    await instrumentation.beforeNewContext?.(options);
    currentCall()!.params = options;
    const context = new BrowserContext(this, options);
    this._contexts.add(context);
    await instrumentation.afterNewContext?.(context);
    return context;
  }
  newPage(options: any = {}) {
    return api('browser.newPage', 'Create page', async () => {
      const context = await this._newContext(options), page = await context.newPage();
      page._ownedContext = context;
      context._ownerPage = page;
      return page;
    });
  }
  async newBrowserCDPSession(): Promise<never> { throw new Error('browser.newBrowserCDPSession: not supported by Blinkrun'); }
  async startTracing() {}
  async stopTracing() { return N.requireModule('blinkrun:node/buffer.ts').Buffer.alloc(0); }
  async close(options: any = {}) {
    if (!this._connected) return;
    this._closeReason = options.reason;
    await api('browser.close', 'Close browser', async () => { await Promise.all(this.contexts().map(context => context.close())); });
    this._connected = false;
    browsers.delete(this);
    setPace();
    this.emit('disconnected', this);
  }
  [Symbol.asyncDispose]() { return this.close(); }
}

export class BrowserType {
  _name: string;
  constructor(name: string) { this._name = name; }
  name() { return this._name; }
  executablePath() { return N.process.execPath; }
  launch(options: any = {}) {
    return api('browserType.launch', 'Launch browser', async () => {
      assert(!options.userDataDir, 'userDataDir option is not supported in `browserType.launch`. Use `browserType.launchPersistentContext` instead');
      this._check(options);
      checkFonts();
      currentCall()!.params = options;
      const browser = new Browser(this, { ...playwright._launchOptions, ...options });
      browsers.add(browser);
      setPace();
      return browser;
    });
  }
  async launchPersistentContext(_directory: string, options: any = {}) {
    const browser = await this.launch(options), context = await browser.newContext(options);
    await context.newPage();
    return context;
  }
  _check(options: any) {
    if (this._name !== 'chromium') throw new Error(`Blinkrun has one browser, its own, in place of Chromium: there is no ${this._name}`);
    if (options.headless === false) throw new Error('Blinkrun has no window: headless: false is not supported');
  }
  async launchServer(): Promise<never> { throw new Error('browserType.launchServer: not supported by Blinkrun'); }
  async connect(): Promise<never> { throw new Error('browserType.connect: not supported by Blinkrun'); }
  async connectOverCDP(): Promise<never> { throw new Error('browserType.connectOverCDP: not supported by Blinkrun'); }
}

const browsers = new Set<Browser>();
const setPace = () => { pace.slowMo = Math.max(0, ...[...browsers].map(browser => +browser._options.slowMo || 0)); };
/** What a worker does last. */
export const closeAll = async () => { await Promise.all([...browsers].map(browser => browser.close())); };

const engines = new Set<string>();
/** Playwright's own names. */
const known = /^(css|xpath|text|id|data-testid|data-test-id|data-test|nth|visible|role|aria-ref|_react|_vue|zs)$/;
export const selectors = {
  async register(name: string, script: any, options: { contentScript?: boolean } = {}) {
    const fail = (message: string): never => { throw new Error(`selectors.register: ${message}`); };
    if (engines.has(name)) fail(`"${name}" selector engine has been already registered`);
    if (!/^[\w-]+$/.test(name)) fail('Selector engine name may only contain [a-zA-Z0-9_] characters');
    if (known.test(name)) fail(`"${name}" is a predefined selector engine`);
    N.registerSelectorEngine(name, initScript(script), !!options.contentScript);
    engines.add(name);
  },
  setTestIdAttribute(name: string) { testId.attribute = name; },
};
export const chromium = new BrowserType('chromium');
export const firefox = new BrowserType('firefox');
export const webkit = new BrowserType('webkit');
export const request = { newContext: (options?: any): Promise<APIRequestContext> => N.requireModule('blinkrun:client/fetch.ts').newContext(options) };
export const playwright = {
  chromium, firefox, webkit, selectors, request, errors: { TimeoutError },
  get devices() { return N.requireModule('blinkrun:client/devices.ts').devices; },
  _launchOptions: {} as any,
  _instrumentation: instrumentation,
};
export { contextOptions };
