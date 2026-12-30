/** The fixtures of `@playwright/test`: options, browser, context, page, request, and what a failed test leaves behind. (See NOTICE.) */
import { api, instrumentation } from '../client/api.ts';
import type { Call } from '../client/api.ts';
import { playwright, selectors } from '../client/browser.ts';
import { openContexts } from '../client/context.ts';
import { describeSelector } from '../client/locators.ts';
import { derive } from './fixtures.ts';
import { currentTestInfo } from './globals.ts';
import type { TestInfo } from './info.ts';
import { rootTestType } from './type.ts';
import { writeFile } from './util.ts';

const N = globalThis.__blinkrun;

const always = Symbol('always');
/** Context options with the runner's own defaults; `null` stands for itself where `[always, x]`. */
const defaults: Record<string, any> = {
  acceptDownloads: true, bypassCSP: false, colorScheme: [always, 'light'], deviceScaleFactor: undefined, extraHTTPHeaders: undefined, geolocation: undefined, hasTouch: false, httpCredentials: undefined, ignoreHTTPSErrors: false, isMobile: false,
  javaScriptEnabled: true, locale: 'en-US', offline: false, permissions: undefined, proxy: undefined, storageState: undefined, clientCertificates: undefined, timezoneId: undefined, userAgent: undefined, viewport: [always, { width: 1280, height: 720 }], serviceWorkers: 'allow',
};
const workerOption = { scope: 'worker', option: true, box: true }, option = { option: true, box: true };
const contextFixtures: any = {};
for (const name of Object.keys(defaults)) {
  const value = defaults[name], keepsNull = value?.[0] === always;
  contextFixtures[name] = [derive(['contextOptions'], ({ contextOptions }) => (keepsNull ? (contextOptions[name] === undefined ? value[1] : contextOptions[name]) : contextOptions[name] ?? value)), option];
}

const quietly = <T>(run: () => Promise<T>): Promise<T> => api('', '', run, undefined, 'internal');
const modeOf = (value: any): string => (!value ? 'off' : typeof value === 'string' ? value : value.mode);

/** Pictures of the pages when a test failed, and the page's text for whoever reads the error. */
class Artifacts {
  _info: TestInfo;
  _mode: string;
  _options: any;
  _count: number;
  _early: Uint8Array[] = [];
  _seen = new Set<any>();
  _text?: string;
  constructor(info: TestInfo, screenshot: any) {
    this._info = info;
    this._mode = modeOf(screenshot);
    this._options = typeof screenshot === 'string' ? undefined : screenshot;
    // The recorder of a beforeAll hook may have left some already.
    this._count = info.attachments.filter(a => a.name === 'screenshot').length;
    info._onTestFunctionEnd = () => this.testFunctionEnded();
  }
  _wanted() { return this._mode === 'on' || (this._info._isFailure() && (this._mode === 'only-on-failure' || (this._mode === 'on-first-failure' && !this._info.retry))); }
  async _capture(page: any): Promise<Uint8Array | undefined> {
    if (this._seen.has(page)) return;
    this._seen.add(page);
    try { return await quietly(() => page.screenshot({ ...this._options, mode: undefined, timeout: 5000, caret: 'initial' })); } catch {}
  }
  _save(picture: Uint8Array | undefined) {
    if (!picture) return;
    const file = this._info.outputPath(`test-${this._info._isFailure() ? 'failed' : 'finished'}-${++this._count}.png`);
    writeFile(file, picture);
    this._info.attachments.push({ name: 'screenshot', path: file, contentType: 'image/png' });
  }
  async testFunctionEnded() {
    if (this._wanted()) for (const context of openContexts) for (const page of context.pages()) this._save(await this._capture(page));
  }
  /** A context that the test closes can't be asked later. When the fixture closes it and all went well, no picture is taken. */
  async contextCloses(context: any, byFixture: boolean) {
    const maybe = this._mode === 'on' || this._mode === 'only-on-failure' || (this._mode === 'on-first-failure' && !this._info.retry);
    if (maybe && (!byFixture || this._mode === 'on' || this._info._isFailure())) for (const page of context.pages()) { const picture = await this._capture(page); if (picture) this._early.push(picture); }
    await this._readPage(context);
  }
  async _readPage(context: any) {
    const page = context?.pages()[0];
    if (!this._info.errors.length || this._text !== undefined || !page || globalThis.process.env.PLAYWRIGHT_NO_COPY_PROMPT) return;
    try { this._text = await N.act(page.mainFrame()._id, 'body', 'ariaSnapshot', { mode: 'ai' }, { timeout: 5000 }); } catch {}
  }
  async testEnded(then: () => void) {
    await this.testFunctionEnded();
    then();
    if (this._wanted()) for (const picture of this._early) this._save(picture);
    const [context] = openContexts;
    await this._readPage(context);
    if (!this._text || !this._info.errors.length || this._info.attachments.some(a => a.name === 'error-context')) return;
    const file = this._info.outputPath('error-context.md');
    writeFile(file, `# Page snapshot\n\n\`\`\`yaml\n${this._text}\n\`\`\``);
    this._info._attach({ name: 'error-context', contentType: 'text/markdown', path: file }, undefined);
  }
}
let closingByFixture = false;

/** Of `tracing.group`: they stay open until `groupEnd`. */
const groups: any[] = [];
function beginCall(call: Call) {
  const info: TestInfo | undefined = currentTestInfo();
  if (!info || call.apiName === 'tracing.groupEnd') return;
  // A call with a group is in no report: its words aren't needed.
  const title = call.group ? '' : call.title.replaceAll('\n', '\\n') + (call.selector ? ' ' + describeSelector(call.selector) : '');
  call.step = info._addStep({ category: 'pw:api', title, apiName: call.apiName, params: call.params, group: call.group, site: call.site, parent: groups.at(-1), call });
  if (call.apiName === 'tracing.group') groups.push(call.step);
}
function endCall(call: Call) {
  if (call.apiName === 'tracing.groupEnd') groups.pop()?.complete({ error: call.error });
  else if (call.apiName !== 'tracing.group') call.step?.complete({ error: call.error });
}

const closeReason = (info: TestInfo) => (info.status === 'timedOut' ? `Test timeout of ${info.timeout}ms exceeded.` : 'Test ended.');

const fixtures: any = {
  defaultBrowserType: ['chromium', workerOption],
  browserName: [derive(['defaultBrowserType'], o => o.defaultBrowserType), workerOption],
  playwright: [derive([], () => playwright), { scope: 'worker', box: true }],
  headless: [derive(['launchOptions'], ({ launchOptions }) => launchOptions.headless ?? true), workerOption],
  channel: [derive(['launchOptions'], ({ launchOptions }) => launchOptions.channel), workerOption],
  launchOptions: [{}, workerOption],
  connectOptions: [undefined, workerOption],
  screenshot: ['off', workerOption],
  video: ['off', workerOption],
  trace: ['off', workerOption],
  _browserOptions: [derive(['headless', 'channel', 'launchOptions'], ({ headless, channel, launchOptions }) => (playwright._launchOptions = { ...launchOptions, headless, channel })), { scope: 'worker', auto: true, box: true }],
  browser: [async ({ browserName, _browserOptions, connectOptions }: any, use: any) => {
    if (!['chromium', 'firefox', 'webkit'].includes(browserName)) throw new Error(`Unexpected browserName "${browserName}", must be one of "chromium", "firefox" or "webkit"`);
    const type = (playwright as any)[browserName], browser = connectOptions ? await type.connect(connectOptions) : await type.launch(_browserOptions);
    await use(browser);
    await browser.close({ reason: 'Test ended.' });
  }, { scope: 'worker', timeout: 0 }],
  ...contextFixtures,
  actionTimeout: [0, option],
  testIdAttribute: ['data-testid', option],
  navigationTimeout: [0, option],
  baseURL: [derive([], () => globalThis.process.env.PLAYWRIGHT_TEST_BASE_URL), option],
  contextOptions: [{}, option],
  agentOptions: [undefined, option],
  _combinedContextOptions: [derive([...Object.keys(defaults), 'baseURL', 'contextOptions'], ({ contextOptions, ...given }) => {
    const options = { ...contextOptions };
    for (const name of Object.keys(given)) if (given[name] !== undefined) options[name] = given[name];
    return options;
  }), { box: true }],
  _setupContextOptions: [derive(['actionTimeout', 'navigationTimeout', 'testIdAttribute'], ({ actionTimeout, navigationTimeout, testIdAttribute }) => {
    if (testIdAttribute) selectors.setTestIdAttribute(testIdAttribute);
    currentTestInfo().snapshotSuffix = N.process.platform;
    instrumentation.actionTimeout = actionTimeout || 0;
    instrumentation.navigationTimeout = navigationTimeout || 0;
  }), { auto: 'all-hooks-included', title: 'context configuration', box: true }],
  _setupArtifacts: [async ({ screenshot, _combinedContextOptions }: any, use: any, info: TestInfo) => {
    // The slot of this fixture has no end, so that artifacts are gathered after a timeout too. Now the test's own is known.
    info.setTimeout(info.project.timeout);
    const artifacts = new Artifacts(info, screenshot), addOptions = (options: any) => { for (const name of Object.keys(_combinedContextOptions)) if (!(name in options)) options[name] = _combinedContextOptions[name]; };
    instrumentation.onCallBegin = beginCall;
    instrumentation.onCallEnd = endCall;
    const trace = info._trace;
    if (trace) {
      instrumentation.afterNewContext = instrumentation.afterNewRequestContext = context => trace.follow(context);
      instrumentation.beforeCloseRequestContext = context => trace.leave(context);
      trace.followAll();
    }
    instrumentation.beforeNewContext = instrumentation.beforeNewRequestContext = addOptions;
    instrumentation.beforeCloseContext = context => { trace?.leave(context); return artifacts.contextCloses(context, closingByFixture); };
    instrumentation.willPause = () => currentTestInfo()?._timeouts.ignore();
    await use();
    groups.length = 0;
    instrumentation.afterNewContext = instrumentation.afterNewRequestContext = instrumentation.beforeCloseRequestContext = undefined;
    instrumentation.onCallBegin = instrumentation.onCallEnd = instrumentation.beforeNewContext = instrumentation.beforeNewRequestContext = instrumentation.beforeCloseContext = instrumentation.willPause = undefined;
    await artifacts.testEnded(() => trace?.leaveAll());
  }, { auto: 'all-hooks-included', title: 'trace recording', box: true, timeout: 0 }],
  _contextFactory: [async ({ browser, video, _combinedContextOptions }: any, use: any, info: TestInfo) => {
    void _combinedContextOptions;
    let mode = modeOf(video), count = 0;
    if (mode === 'retry-with-video') mode = 'on-first-retry';
    const record = mode === 'on' || mode === 'retain-on-failure' || (mode === 'on-first-retry' && info.retry === 1), closers: (() => Promise<void>)[] = [];
    await use(async (options: any) => {
      const hook = info._currentHook();
      if (hook === 'beforeAll' || hook === 'afterAll') throw new Error([
        `"context" and "page" fixtures are not supported in "${hook}" since they are created on a per-test basis.`,
        'If you would like to reuse a single page between tests, create context manually with browser.newContext(). See https://aka.ms/playwright/reuse-page for details.',
        'If you would like to configure your page before each test, do that in beforeEach hook instead.',
      ].join('\n'));
      const context = await browser.newContext({ ...(record ? { recordVideo: { dir: info._config.artifactsDir, size: typeof video === 'string' ? undefined : video.size } } : {}), ...options });
      const pages: any[] = [];
      if (record) context.on('page', (page: any) => pages.push(page));
      let closed = false;
      const close = async () => {
        if (closed) return;
        closed = true;
        closingByFixture = true;
        try { await context.close({ reason: closeReason(info) }); } finally { closingByFixture = false; }
        if (!record || (mode !== 'on' && mode !== 'on-first-retry' && info.status === info.expectedStatus)) { for (const page of pages) quietly(() => page.video()?.delete()).catch(() => {}); return; }
        for (const page of pages) {
          const file = info.outputPath(`video${count ? '-' + count : ''}.webm`);
          count++;
          try { await quietly(() => page.video().saveAs(file)); info.attachments.push({ name: 'video', path: file, contentType: 'video/webm' }); } catch {}
        }
      };
      closers.push(close);
      return { context, close };
    });
    await Promise.all(closers.map(close => close()));
  }, { scope: 'test', title: 'context', box: true }],
  context: async ({ browser, _contextFactory }: any, use: any) => {
    void browser;
    const { context, close } = await _contextFactory();
    await use(context);
    await close();
  },
  page: async ({ context }: any, use: any) => { await use(await context.newPage()); },
  request: async ({ playwright }: any, use: any, info: TestInfo) => {
    const request = await playwright.request.newContext();
    await use(request);
    if ((currentTestInfo() ?? info)._currentHook() !== 'beforeAll') await request.dispose();
    else await request.dispose({ reason: [
      'Fixture { request } from beforeAll cannot be reused in a test.',
      '  - Recommended fix: use a separate { request } in the test.',
      '  - Alternatively, manually create APIRequestContext in beforeAll and dispose it in afterAll.',
      'See https://playwright.dev/docs/api-testing#sending-api-requests-from-ui-tests for more details.',
    ].join('\n') });
  },
};
export const _baseTest = rootTestType.test;
export const test = _baseTest.extend(fixtures);
