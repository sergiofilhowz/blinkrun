// The boundary between the library (TypeScript, in the test realm) and the native half (packages/play/src).
// docs/PLAY.md explains it; this file is exact. `N` in both is `globalThis.__blinkrun`.
//
// Rules that hold everywhere:
// - Ids are positive integers, never used twice in a realm; 0 means none. A context, a page, a frame, a request… can't share an id.
// - A function that gives a promise settles it in a later turn of the event loop, after the pages had their turn, never at once.
// - Events come in the order things happened, and an event that happened before a promise settled comes before it settles.
// - A failure is a plain object `Failure`, thrown or rejected; the library makes the Error out of it.
// - Bytes are always a `Uint8Array` that the receiver owns. Milliseconds everywhere; a timeout of 0 means none.
// - `undefined` and a missing property mean the same.

export type Id = number;
export type Bytes = Uint8Array;
export interface Header { name: string; value: string }
export interface Size { width: number; height: number }
export interface Point { x: number; y: number }
export interface Rect extends Point, Size {}
export interface Pattern { string?: string; regexSource?: string; regexFlags?: string }

export interface Failure {
  /** TimeoutError, TargetClosedError, or anything else for a plain Error. */
  name: string;
  /** Playwright's own text, without the `locator.click: ` in front and without the call log. */
  message: string;
  /** Lines of the call log, as Playwright's: `waiting for getByRole('button')`, `  locator resolved to <…>`. */
  log?: string[];
  /** The stack in the page, for an exception thrown there. */
  stack?: string;
  /** Files, sockets and processes: `ENOENT` and so on. */
  code?: string;
  /** A failure thrown by the page that is no Error: the thrown value, cloned. */
  value?: unknown;
}

// ---------------------------------------------------------------------------------------------------- contexts and pages

export interface ContextOptions {
  viewport: Size | null;
  screen?: Size;
  deviceScaleFactor?: number;
  isMobile?: boolean;
  hasTouch?: boolean;
  userAgent?: string;
  locale?: string;
  timezoneId?: string;
  colorScheme?: 'light' | 'dark' | 'no-preference' | 'no-override';
  reducedMotion?: 'reduce' | 'no-preference' | 'no-override';
  forcedColors?: 'active' | 'none' | 'no-override';
  contrast?: 'more' | 'no-preference' | 'no-override';
  baseURL?: string;
  extraHTTPHeaders?: Header[];
  httpCredentials?: HttpCredentials;
  ignoreHTTPSErrors?: boolean;
  javaScriptEnabled?: boolean;
  bypassCSP?: boolean;
  offline?: boolean;
  permissions?: string[];
  geolocation?: Geolocation;
  storageState?: StorageState;
  serviceWorkers?: 'allow' | 'block';
  acceptDownloads?: boolean;
  proxy?: { server: string; bypass?: string; username?: string; password?: string };
  recordVideo?: { dir: string; size?: Size };
  strictSelectors?: boolean;
  /** The attribute of getByTestId, for the `aka …` part of strict mode errors. */
  testIdAttribute?: string;
}
export interface HttpCredentials { username: string; password: string; origin?: string; send?: 'always' | 'unauthorized' }
export interface Geolocation { latitude: number; longitude: number; accuracy?: number }
export interface Cookie {
  name: string; value: string; domain: string; path: string; expires: number;
  httpOnly: boolean; secure: boolean; sameSite: 'Strict' | 'Lax' | 'None'; partitionKey?: string;
}
export interface StorageState {
  cookies?: Cookie[];
  origins?: { origin: string; localStorage: { name: string; value: string }[]; indexedDB?: unknown[] }[];
}
export interface CookieFilter { name?: Pattern; domain?: Pattern; path?: Pattern }
/** `contextOption` takes one of these names, with a value of the type in ContextOptions; null takes the option away. */
export type MutableContextOption = 'offline' | 'extraHTTPHeaders' | 'geolocation' | 'httpCredentials';

export type LoadState = 'commit' | 'domcontentloaded' | 'load' | 'networkidle';
export interface NavigationOptions { timeout: number; waitUntil: LoadState; referer?: string }

// ------------------------------------------------------------------------------------------------------------ evaluation

/** A value kept alive in a page. `element` when it is a DOM node. `preview` is Playwright's: `JSHandle@node`, `Array(3)`… */
export interface HandleInfo { handle: Id; preview: string; element: boolean }

export interface EvaluateOptions {
  /** Calls the function with this handle's value first: `(value, arg)`. The frame is ignored. */
  handle?: Id;
  /** Calls the function with the element of a selector first; waits for it to be attached if `timeout` is there. */
  selector?: string;
  strict?: boolean;
  /** With `selector`: with the array of all matches, at once. */
  all?: boolean;
  timeout?: number;
  /** Gives a HandleInfo in place of the cloned value. */
  returnHandle?: boolean;
}

// -------------------------------------------------------------------------------------------------------------- elements

export type QueryKind = 'count' | 'isVisible' | 'isHidden' | 'allTextContents' | 'allInnerTexts' | 'handle' | 'handles';

export interface ActOptions {
  timeout: number;
  strict?: boolean;
  force?: boolean;
  trial?: boolean;
  noWaitAfter?: boolean;
}
export interface PointerParams {
  button?: 'left' | 'right' | 'middle';
  clickCount?: number;
  delay?: number;
  position?: Point;
  modifiers?: ('Alt' | 'Control' | 'ControlOrMeta' | 'Meta' | 'Shift')[];
  steps?: number;
}
export type FilePayload = { name: string; mimeType?: string; buffer: Bytes; lastModifiedMs?: number };
export type InputFiles = { paths?: string[]; directory?: string; payloads?: FilePayload[] };

/** Action name → [its params, its result]. */
export interface Actions {
  click: [PointerParams, void];
  dblclick: [PointerParams, void];
  tap: [PointerParams, void];
  hover: [PointerParams, void];
  fill: [{ value: string }, void];
  type: [{ text: string; delay?: number }, void];
  press: [{ key: string; delay?: number }, void];
  check: [{ position?: Point }, void];
  uncheck: [{ position?: Point }, void];
  selectOption: [{ options?: { valueOrLabel?: string; value?: string; label?: string; index?: number }[]; elements?: Id[] }, string[]];
  setInputFiles: [InputFiles, void];
  focus: [{}, void];
  blur: [{}, void];
  dragTo: [{ target: string; sourcePosition?: Point; targetPosition?: Point; steps?: number }, void];
  dispatchEvent: [{ type: string; eventInit: unknown }, void];
  scrollIntoView: [{}, void];
  selectText: [{}, void];
  highlight: [{}, void];
  textContent: [{}, string | null];
  innerText: [{}, string];
  innerHTML: [{}, string];
  inputValue: [{}, string];
  getAttribute: [{ name: string }, string | null];
  isEnabled: [{}, boolean];
  isDisabled: [{}, boolean];
  isEditable: [{}, boolean];
  isChecked: [{}, boolean];
  /** Element handles only; locators use `query`. */
  isVisible: [{}, boolean];
  isHidden: [{}, boolean];
  boundingBox: [{}, Rect | null];
  ariaSnapshot: [{ mode?: 'ai' | 'default'; depth?: number }, string];
  screenshot: [ScreenshotOptions, Bytes];
  /** `handle`: give the element (null for `hidden` and `detached`). */
  waitForSelector: [{ state: 'attached' | 'detached' | 'visible' | 'hidden'; handle?: boolean }, HandleInfo | null];
  /** Element handles only. */
  waitForElementState: [{ state: 'visible' | 'hidden' | 'stable' | 'enabled' | 'disabled' | 'editable' }, void];
  /** Element handles only: the frame inside an iframe, the frame that holds the element; 0 when there is none. */
  contentFrame: [{}, Id];
  ownerFrame: [{}, Id];
}

export interface ScreenshotOptions {
  type?: 'png' | 'jpeg';
  quality?: number;
  fullPage?: boolean;
  clip?: Rect;
  omitBackground?: boolean;
  animations?: 'allow' | 'disabled';
  caret?: 'hide' | 'initial';
  scale?: 'css' | 'device';
  mask?: { frame: Id; selector: string }[];
  maskColor?: string;
  style?: string;
  timeout?: number;
}
export interface CompareOptions { threshold?: number; maxDiffPixels?: number; maxDiffPixelRatio?: number; comparator?: string }
export interface ExpectScreenshotOptions extends ScreenshotOptions, CompareOptions {
  /** Without it: two equal pictures in a row are waited for and given back as `actual`. */
  expected?: Bytes;
  isNot: boolean;
  timeout: number;
  locator?: { frame: Id; selector: string };
}
export interface ExpectScreenshotResult {
  actual?: Bytes; previous?: Bytes; diff?: Bytes;
  errorMessage?: string; log?: string[]; timedOut?: boolean;
}

/** The expressions are those of Playwright's protocol; the list is in docs/PLAY.md. */
export interface ExpectOptions {
  isNot: boolean;
  timeout: number;
  expectedText?: ExpectedText[];
  expectedNumber?: number;
  expectedValue?: unknown;
  expressionArg?: unknown;
  useInnerText?: boolean;
  /** Look once, at once. */
  noAutoWaiting?: boolean;
}
export interface ExpectedText {
  string?: string; regexSource?: string; regexFlags?: string;
  matchSubstring?: boolean; ignoreCase?: boolean; normalizeWhiteSpace?: boolean;
}
export interface ExpectResult {
  /** The bare answer, before `isNot`: a failed `not` has true here. */
  matches: boolean;
  received?: any;
  timedOut?: boolean;
  /** `Error: element(s) not found`, `Error: strict mode violation: …`, or an exception in the page. */
  errorMessage?: string;
  /** From `waiting for …` on; the library writes the line with the matcher's name and timeout before it. */
  log?: string[];
}

// --------------------------------------------------------------------------------------------------------------- network

export interface RequestInfo {
  request: Id;
  url: string;
  method: string;
  /** Playwright's `headers()`: without what the network adds behind the page's back. Both lists in the order of the names' bytes. */
  headers: Header[];
  /** `allHeaders()`: what went out. Missing with routes on, where that is no more than `headers()`. */
  rawHeaders?: Header[];
  body?: Bytes;
  /** document stylesheet image media font script texttrack xhr fetch eventsource websocket manifest ping other */
  resourceType: string;
  isNavigationRequest: boolean;
  /** 0 for a request of a service worker. */
  frame: Id;
  serviceWorker?: Id;
  redirectedFrom?: Id;
  /** For traces. The page (0: a service worker's), `now()` when it began, and what a route or the network made of it. */
  page?: Id;
  time?: number;
  outcome?: 'fulfilled' | 'continued' | 'aborted';
  errorText?: string;
}
export interface ResponseInfo {
  url: string;
  status: number;
  statusText: string;
  /** Without Set-Cookie; `rawHeaders` is there when that makes a difference. */
  headers: Header[];
  rawHeaders?: Header[];
  fromServiceWorker: boolean;
  serverAddr?: { ipAddress: string; port: number };
  /** Playwright's `request.timing()`: startTime is ms since the epoch, the others ms after it, -1 when not known. */
  timing: Record<string, number>;
  /** requestBodySize, requestHeadersSize, responseBodySize, responseHeadersSize; full once the request finished. */
  sizes: Record<string, number>;
  /** `HTTP/1.1`, `h2`; HTTP/1.1 when it is left out. */
  httpVersion?: string;
}
export interface HttpRequest {
  url: string;
  method: string;
  headers: Header[];
  body?: Bytes;
  timeout: number;
  /** 0: a redirect is an error (`Max redirect count exceeded`); -1: redirects are given back as they are. */
  maxRedirects: number;
  maxRetries?: number;
  ignoreHTTPSErrors?: boolean;
  /** Of `https.request` with certificates of its own (`ca`, `cert`, `servername`); its rejectUnauthorized stands in for ignoreHTTPSErrors. */
  tls?: TlsOptions;
  httpCredentials?: HttpCredentials;
  /** Chosen by the library, for `cancelRequest`. */
  token?: Id;
}
export interface HttpResponse {
  url: string; status: number; statusText: string; headers: Header[]; body: Bytes; redirected: boolean;
  /** The call log of the exchange (`→ GET http://…`, `  user-agent: …`, `← 404 Not Found`, …): for `failOnStatusCode`. */
  log?: string[];
  /** For traces, as in ResponseInfo. */
  serverAddr?: { ipAddress: string; port: number };
  timing?: Record<string, number>;
  httpVersion?: string;
}

// ---------------------------------------------------------------------------------------------------------------- traces

/** What a trace keeps of a context, in the order of `time` (as `now()`). docs/PLAY.md says when each is made and what it may cost. */
export type TraceEvent = { time: number } & (
  /** One line of the call log as it is written, with its indents and without counting repetitions (`  locator resolved to <p>…</p>`). */
  | { type: 'log'; call: Id; message: string }
  /** Right before the input of an action, with the point of pointer actions. Its snapshots (`input`) follow. */
  | { type: 'input'; call: Id; point?: Point }
  | TraceSnapshot
  | { type: 'console'; page: Id; messageType: string; text: string; args: { preview: string; value?: unknown }[]; location: { url: string; lineNumber: number; columnNumber: number } }
  | { type: 'pageerror'; page: Id; error: Failure }
  | { type: 'dialog'; page: Id; dialogType: string; message: string; defaultValue: string }
  | { type: 'download'; page: Id; url: string; suggestedFilename: string }
  | { type: 'page'; page: Id; opener: Id }
  | { type: 'pageclose'; page: Id }
  /** A frame of the page's screencast; `tracePicture` makes the JPEG. `wallTime`: when it was on the screen, ms since the epoch. */
  | { type: 'picture'; page: Id; picture: Id; width: number; height: number; wallTime: number }
  /** A request that began. `requestInfo`, `responseInfo` and `responseBody` answer for it until `freeTrace`, also when its page is gone. */
  | { type: 'request'; request: Id }
);
/** One frame of a page, for one moment of a call. All frames of the page have one each, the main frame first. */
export interface TraceSnapshot {
  type: 'snapshot';
  call: Id; name: 'before' | 'input' | 'after';
  page: Id; frame: Id; isMainFrame: boolean;
  url: string; doctype?: string; viewport: Size;
  wallTime: number;
  /** What it took, in ms. */
  collectionTime: number;
  /** JSON text: Playwright's NodeSnapshot, see docs/PLAY.md. */
  html: string;
  /** Style sheets with a URL that a script changed, as JSON text: `{ url, content }[]`, the content being the text or how many snapshots of this
   *  frame ago it was given. */
  overrides: string;
}

// --------------------------------------------------------------------------------------------------------------- events

/** `N.onEvent(name, target, data)`: name → [target, data]. */
export interface Events {
  /** Every new page of a context comes by this event, also the one that `newPage` gives and popups. `isNavigating`: it was opened for an address and is on its way there. */
  page: [context: Id, { page: Id; frame: Id; opener: Id; url: string; viewport: Size | null; isNavigating?: boolean }];
  close: [contextOrPage: Id, undefined];
  crash: [page: Id, undefined];
  frameattached: [page: Id, { frame: Id; parent: Id; name: string; url: string }];
  framedetached: [page: Id, { frame: Id }];
  /** `request`: the request of a new document, 0 for a navigation within it (hash, history) and about:blank.
   *  `error`: the navigation failed; the URL is the one that failed. */
  framenavigated: [frame: Id, { url: string; name: string; request: Id; sameDocument: boolean; error?: string }];
  /** The library forgets a frame's states when a navigation to a new document comes. */
  loadstate: [frame: Id, { state: LoadState }];
  popup: never;
  /** `args` are handles; they are made only while `console` is listened to. */
  console: [pageOrWorker: Id, { type: string; text: string; args: HandleInfo[]; location: { url: string; lineNumber: number; columnNumber: number }; worker?: Id }];
  pageerror: [page: Id, Failure];
  /** Only while listened to; else the native half closes a dialog itself (dismiss; beforeunload: accept). */
  dialog: [page: Id, { dialog: Id; type: 'alert' | 'confirm' | 'prompt' | 'beforeunload'; message: string; defaultValue: string }];
  download: [page: Id, { download: Id; url: string; suggestedFilename: string }];
  /** While listened to, a click on a file input opens nothing and sends this. */
  filechooser: [page: Id, { element: HandleInfo; isMultiple: boolean }];
  /** Only while listened to, at the page or its context. The target is the page (0 for a service worker's request…) */
  request: [page: Id, { request: Id; context: Id }];
  response: [page: Id, { request: Id; context: Id }];
  requestfinished: [page: Id, { request: Id; context: Id }];
  requestfailed: [page: Id, { request: Id; context: Id; errorText: string }];
  /** A request that waits for `routeFulfill`, `routeContinue` or `routeAbort`. */
  route: [page: Id, { route: Id; request: Id; context: Id }];
  websocketroute: [page: Id, { socket: Id; url: string; context: Id }];
  /** Of a routed socket: what the page or the server did. */
  websocketrouteevent: [socket: Id, { type: 'messageFromPage' | 'messageFromServer'; message: string | Bytes } | { type: 'closePage' | 'closeServer'; code?: number; reason?: string; wasClean: boolean }];
  websocket: [page: Id, { socket: Id; url: string }];
  websocketframe: [socket: Id, { sent: boolean; payload: string | Bytes }];
  websocketerror: [socket: Id, { error: string }];
  websocketclose: [socket: Id, undefined];
  /** `page` 0: a service worker. */
  worker: [context: Id, { worker: Id; page: Id; url: string }];
  workerclose: [worker: Id, undefined];
  /** An exposed function was called: answer with `bindingResult`. `handle` with needsHandle, else `args`. */
  binding: [page: Id, { call: Id; name: string; frame: Id; args?: unknown[]; handle?: HandleInfo }];
  /** The element of `locatorHandler` got in the way: answer with `locatorHandlerDone`. */
  locatorhandler: [page: Id, { uid: Id }];
  cdp: [session: Id, { method: string; params: any }];
  /** `kill`, a crash or an end of its own. `memory`, in bytes: only when it was ended for owning more than its limit (code null, signal SIGKILL). */
  workerexit: [workerProcess: Id, { code: number | null; signal: string | null; memory?: { used: number; limit: number } | null }];
}
/** What `listen` turns on and off; nothing is sent, and nothing is kept for it, before. */
export type ListenedEvent = 'console' | 'dialog' | 'filechooser' | 'request' | 'response' | 'requestfinished' | 'requestfailed';

// ------------------------------------------------------------------------------------------------------- modules and code

export interface ModuleSource {
  /** `module`: compile as an ES module. `typescript`: with types, enums, parameter properties, namespaces;
   *  an import never used as a value is dropped, as Babel does. */
  source: string;
  typescript: boolean;
}

// ----------------------------------------------------------------------------------------------------------------- Node

export interface Stat {
  /** The S_IFMT bits and permissions, as stat(2) gives them. */
  mode: number;
  size: number; ino: number; dev: number; nlink: number; uid: number; gid: number; rdev: number; blksize: number; blocks: number;
  /** ms since the epoch, with fraction. */
  atimeMs: number; mtimeMs: number; ctimeMs: number; birthtimeMs: number;
}
/** All throw a Failure with `code`. The promise functions of `fs` run on these too: local files are quick. */
export interface Fs {
  readFile(path: string): Bytes;
  /** flags as Node's: w, a, wx, ax, r+ */
  writeFile(path: string, data: Bytes, flags: string, mode: number): void;
  /** null when it isn't there */
  stat(path: string, follow: boolean): Stat | null;
  /** name and the S_IFMT bits of each entry, sorted by name */
  readdir(path: string): [name: string, type: number][];
  mkdir(path: string, mode: number): void;
  rmdir(path: string): void;
  unlink(path: string): void;
  /** a file or a whole tree; nothing happens if it isn't there */
  remove(path: string): void;
  rename(from: string, to: string): void;
  copyFile(from: string, to: string): void;
  link(target: string, path: string): void;
  symlink(target: string, path: string): void;
  readlink(path: string): string;
  realpath(path: string): string;
  chmod(path: string, mode: number): void;
  utimes(path: string, atimeMs: number, mtimeMs: number): void;
  access(path: string, mode: number): void;
  open(path: string, flags: string, mode: number): number;
  close(fd: number): void;
  fstat(fd: number): Stat;
  /** position -1: where the descriptor is; an empty answer is the end of the file */
  read(fd: number, length: number, position: number): Bytes;
  write(fd: number, data: Bytes, position: number): number;
  truncate(fd: number, length: number): void;
  fsync(fd: number): void;
  /** The lock of this file, which is made if it isn't there: a descriptor that holds it until it is closed or the process ends. null while another
   *  process holds it. */
  lock(path: string): number | null;
}

export type TextEncodingName = 'utf8' | 'utf16le' | 'latin1' | 'ascii' | 'base64' | 'base64url' | 'hex';
export interface Text {
  /** As Buffer.from(text, encoding): base64 takes both alphabets and skips what isn't one; hex stops at the first bad pair. */
  encode(text: string, encoding: TextEncodingName): Bytes;
  /** As buffer.toString(encoding): bad UTF-8 becomes U+FFFD, as WHATWG says. No BOM is taken away. */
  decode(data: Bytes, encoding: TextEncodingName): string;
  /** The length `encode` would give, without encoding. */
  byteLength(text: string, encoding: TextEncodingName): number;
  isUtf8(data: Bytes): boolean;
}

export interface KeyInfo {
  /** RSA, Ed25519… `secret` keys never come here. */
  type: 'public' | 'private';
  asymmetricKeyType: 'rsa' | 'rsa-pss' | 'ec' | 'ed25519' | 'ed448' | 'x25519' | 'x448' | 'dsa';
  /** rsa: modulusLength, publicExponent; ec: namedCurve (prime256v1, secp384r1, secp521r1, secp256k1) */
  details: { modulusLength?: number; publicExponent?: bigint; namedCurve?: string };
  /** PKCS#8 (private) or SPKI (public), DER: what the other functions take. */
  der: Bytes;
  /** The parts of a JWK (n, e, d, p, q, dp, dq, qi, x, y, crv), big-endian, unpadded. */
  jwk: Record<string, Bytes | string>;
}
export interface SignOptions { padding?: 'pkcs1' | 'pss'; saltLength?: number; dsaEncoding?: 'der' | 'ieee-p1363' }
export interface CipherOptions { iv: Bytes | null; aad?: Bytes; tag?: Bytes; tagLength?: number; padding?: boolean }
export interface Crypto {
  randomBytes(length: number): Bytes;
  /** md5 sha1 sha224 sha256 sha384 sha512 sha512-256 sha3-256 sha3-384 sha3-512 ripemd160. All one-shot: the library gathers updates. */
  hash(algorithm: string, data: Bytes): Bytes;
  hmac(algorithm: string, key: Bytes, data: Bytes): Bytes;
  pbkdf2(password: Bytes, salt: Bytes, iterations: number, length: number, algorithm: string): Bytes;
  scrypt(password: Bytes, salt: Bytes, length: number, N: number, r: number, p: number): Bytes;
  /** aes-128/192/256-cbc, -ctr, -gcm, -ecb; for gcm the tag comes behind the data. Throws with code for a bad key, padding or tag. */
  cipher(name: string, encrypt: boolean, key: Bytes, data: Bytes, options: CipherOptions): Bytes;
  /** PEM (PKCS#1, PKCS#8, SEC 1, SPKI, certificate) or DER, or the parts of a JWK. */
  key(data: Bytes | Record<string, unknown>, wanted: 'public' | 'private', passphrase?: Bytes): KeyInfo;
  generateKey(type: 'rsa' | 'ec' | 'ed25519' | 'x25519', options: { modulusLength?: number; publicExponent?: number; namedCurve?: string }): KeyInfo;
  /** algorithm '' for ed25519 */
  sign(algorithm: string, der: Bytes, data: Bytes, options: SignOptions): Bytes;
  verify(algorithm: string, der: Bytes, data: Bytes, signature: Bytes, options: SignOptions): boolean;
  /** RSA with oaep (hash) or pkcs1 */
  rsa(encrypt: boolean, der: Bytes, data: Bytes, padding: 'oaep' | 'pkcs1', hash?: string, label?: Bytes): Bytes;
  ecdh(privateDer: Bytes, publicDer: Bytes): Bytes;
}

export interface Zlib {
  /** Throws with code Z_DATA_ERROR, Z_BUF_ERROR… */
  run(mode: 'gzip' | 'gunzip' | 'deflate' | 'inflate' | 'deflateRaw' | 'inflateRaw' | 'unzip' | 'brotliCompress' | 'brotliDecompress' | 'zstdCompress' | 'zstdDecompress', data: Bytes, options: { level?: number; windowBits?: number; quality?: number; finish?: boolean }): Bytes;
  crc32(data: Bytes, value: number): number;
}

export interface TlsOptions {
  servername?: string; rejectUnauthorized?: boolean; ca?: Bytes[]; cert?: Bytes; key?: Bytes; passphrase?: string; ALPNProtocols?: string[];
}
/** What a socket tells: connect {address, port, localAddress, localPort}, secure {authorized, error, protocol, alpn, cipher, peerCertificate: DER},
 *  data Bytes, end, drain, error Failure, close. Nothing comes after close. */
export type SocketCallback = (event: 'connect' | 'secure' | 'data' | 'end' | 'drain' | 'error' | 'close', data: any) => void;
export interface Net {
  connect(options: { host?: string; port?: number; path?: string; tls?: TlsOptions }, callback: SocketCallback): Id;
  /** From here on the socket speaks TLS (pg's sslmode): `secure` tells when it is ready. */
  startTls(socket: Id, options: TlsOptions): void;
  /** false: more than 64 KiB wait; `drain` tells when they are gone */
  write(socket: Id, data: Bytes): boolean;
  end(socket: Id): void;
  destroy(socket: Id): void;
  pause(socket: Id, on: boolean): void;
  option(socket: Id, name: 'noDelay' | 'keepAlive', value: boolean | number): void;
  /** Events: listening {address, port}, connection {socket, address, port}, error, close. */
  listen(options: { host?: string; port?: number; path?: string }, callback: (event: 'listening' | 'connection' | 'error' | 'close', data: any) => void): Id;
  /** The callback of a socket that `connection` gave: call it in that event, before anything else. */
  accept(socket: Id, callback: SocketCallback): void;
  closeServer(server: Id): void;
  lookup(host: string, family: 0 | 4 | 6): Promise<{ address: string; family: 4 | 6 }[]>;
}

export interface SpawnOptions {
  file: string;
  args: string[];
  cwd?: string;
  env: Record<string, string>;
  /** For fd 0, 1, 2 and on: a pipe, this process's own, or nothing. */
  stdio: ('pipe' | 'inherit' | 'ignore')[];
  /** A new process group, so that `kill(-pid)` reaches everything in it. */
  detached?: boolean;
}
export interface Processes {
  /** Copies: the library keeps the changes to itself and gives them to `spawn`. */
  argv: string[];
  env: Record<string, string>;
  pid: number;
  ppid: number;
  platform: 'linux' | 'darwin' | 'win32';
  arch: 'x64' | 'arm64';
  execPath: string;
  cwd(): string;
  chdir(path: string): void;
  /** Ends this process; what `write` got before still goes out. */
  exit(code: number): void;
  /** fd 1 and 2: whole and in order. */
  write(fd: number, data: string | Bytes): void;
  /** 0 when it isn't a terminal */
  columns(fd: number): number;
  /** Lines of the terminal; 0 when it isn't one. Without this function: 24. */
  rows?(fd: number): number;
  isTTY(fd: number): boolean;
  /** rss and heapUsed in bytes; cpu in microseconds, childrenCpu that of all processes below this one that have ended */
  usage(): { rss: number; heapUsed: number; userCpu: number; systemCpu: number; childrenCpu: number };
  /** Hardware threads, and those this process may use (affinity, cgroup quota). */
  cpus: { model: string; count: number; available: number };
  /** Bytes; available: what this process may still take, by the limit of its cgroup too */
  memory: { total: number; free: number; available: number };
  hostname: string;
  release: string;
  user: { username: string; uid: number; gid: number; homedir: string; shell: string };
  spawn(options: SpawnOptions, callback: (event: 'data' | 'end' | 'exit' | 'error', data: any) => void): { process: Id; pid: number };
  writeStdin(process: Id, data: Bytes): boolean;
  closeStdin(process: Id): void;
  /** A negative pid is a process group. Throws ESRCH. */
  kill(pid: number, signal: string | 0): void;
  spawnSync(options: SpawnOptions & { input?: Bytes; timeout?: number; killSignal?: string }): { pid: number; status: number | null; signal: string | null; output: (Bytes | null)[]; error?: Failure };
  /** The process stays alive when a signal comes if this gives true. */
  onSignal?: (signal: string) => boolean;
}

export interface UrlParts {
  href: string; origin: string; protocol: string; username: string; password: string;
  host: string; hostname: string; port: string; pathname: string; search: string; hash: string;
}

// ----------------------------------------------------------------------------------------------------------- the boundary

export interface Native {
  // ---- set by the library while it loads; the native half calls them
  onEvent: <K extends keyof Events>(name: K, target: Events[K][0], data: Events[K][1]) => void;
  /** From the parent (sender 0) or a worker process. */
  onMessage: (sender: Id, message: any) => void;
  /** An exception that no one caught, or a rejection that no one handled when the jobs ran out. */
  onError: (error: unknown, kind: 'uncaughtException' | 'unhandledRejection', promise?: Promise<unknown>) => void;
  /** `import` statements, `import()`: the URL of the module, or a thrown error. Referrer: the URL of the importing module. */
  resolveModule: (specifier: string, referrer: string) => string;
  /** The source of a URL that `resolveModule` gave. */
  loadModule: (url: string) => ModuleSource;
  /** Fills `import.meta` (url, filename, dirname, resolve). */
  importMeta: (meta: Record<string, unknown>, url: string) => void;
  /** Playwright's text for a selector, for logs and errors: `getByRole('button', { name: 'Save' })`. */
  asLocator: (selector: string) => string;

  // ---- runner
  /** `main` reads the config, finds the tests and gives them out; `worker` runs them. */
  readonly role: 'main' | 'worker';
  /** What `spawnWorker` got, in the worker. */
  readonly workerData: any;
  readonly version: string;
  /** Starts a process of this binary with role `worker`, or a fresh realm in one that is free. Its output comes as messages of the library.
   *  One that owns more than `memory` bytes (resident, without shared pages) is ended, and `workerexit` says so. 0: no limit; left out: 2 GiB. */
  spawnWorker(data: any, options?: { memory?: number }): Id;
  killWorker(worker: Id): void;
  /** Cloned as `structuredClone` does. To the parent: 0. */
  send(target: Id, message: any): void;
  /** A built app, as `vite preview` serves it: files, SPA fallback, compressed; `proxies` before files, websockets too. */
  serve(options: { directory: string; host?: string; port: number; base?: string; fallback?: string; proxies?: { prefix: string; target: string; stripPrefix: boolean }[] }): Promise<{ server: Id; port: number }>;
  closeServer(server: Id): void;

  // ---- code
  /** Loads and runs an ES module and what it imports; its namespace. */
  importModule(url: string): Promise<any>;
  /** The same, at once: throws ERR_REQUIRE_ASYNC_MODULE if it has a top-level await. A module that ran isn't run again. */
  requireModule(url: string): any;
  /** the text of a file that is built into the program with the library, by its path in `lib/`; null when there is none */
  libraryFile(path: string): string | null;
  /** `(params) => { source }` in sloppy mode, with the file name and line 1 at the start of the source: CommonJS. */
  compileFunction(source: string, filename: string, params: string[], typescript: boolean): (...args: any[]) => any;
  runScript(source: string, filename: string): unknown;
  structuredClone(value: unknown): any;
  /** The value that follows a chain of promises: a reaction runs with the value that was set when it was made. Starts undefined. */
  getAsyncContext(): unknown;
  setAsyncContext(value: unknown): void;
  collectGarbage(): void;
  /** For util.inspect: ['pending'] ['fulfilled', value] ['rejected', reason]; [target, handler] or null */
  promiseState(promise: Promise<unknown>): ['pending' | 'fulfilled' | 'rejected', unknown?];
  proxyDetails(value: object): [object, object] | null;

  // ---- time
  /** ms since the process began, with fraction, never backwards. */
  now(): number;
  /** The process began at (ms since the epoch). */
  readonly timeOrigin: number;
  /** Runs the callback once after ms (at the next turn for 0), or again and again. */
  setTimer(callback: () => void, ms: number, repeat: boolean): Id;
  clearTimer(timer: Id): void;

  /** Until when, in the time of `now()`, what the test runs may take. The script of a page that still runs then is ended, and its page
   *  answers nothing any more, as one of Chromium's would whose script never ends. */
  limitScripts(deadline: number): void;
  /** A test has failed: what its pages had to do with the network goes into the folder that BLINKRUN_JOURNAL names. Does nothing without that
   *  variable. `test`: its file, line and title. */
  keepJournal(test: string): void;

  // ---- contexts
  /** Chromium's own, for `navigator.userAgent` and the APIRequestContext of a context. */
  readonly userAgent: string;
  readonly browserVersion: string;
  /** Where fonts are looked for, with `:` between the folders. */
  readonly fontFolders: string;
  newContext(options: ContextOptions): Id;
  /** Its pages send `close`, then the context. */
  /** Calls that still wait fail with a TargetClosedError; `reason`, if given, is its message. */
  closeContext(context: Id, options?: { reason?: string }): Promise<void>;
  contextOption(context: Id, name: MutableContextOption, value: unknown): void;
  /** permissions null: back to the ones of before */
  grantPermissions(context: Id, permissions: string[] | null, origin?: string): void;
  cookies(context: Id, urls: string[]): Cookie[];
  /** A cookie comes with `url`, or with `domain` and `path`. */
  addCookies(context: Id, cookies: (Partial<Cookie> & { name: string; value: string; url?: string })[]): void;
  clearCookies(context: Id, filter: CookieFilter): void;
  storageState(context: Id, options: { indexedDB?: boolean }): Promise<StorageState>;
  /** Only cookies, credentials and connections: APIRequestContext. An id of a context goes in the same places. */
  newRequestContext(options: { storageState?: StorageState; proxy?: ContextOptions['proxy'] }): Id;
  closeRequestContext(context: Id): void;

  // ---- pages
  newPage(context: Id): Promise<Id>;
  closePage(page: Id, options: { runBeforeUnload?: boolean; reason?: string }): Promise<void>;
  /** The request of the document, 0 for about:blank and for a navigation within the document. */
  goto(frame: Id, url: string, options: NavigationOptions): Promise<Id>;
  reload(page: Id, options: NavigationOptions): Promise<Id>;
  /** null: there is no such entry */
  go(page: Id, delta: -1 | 1, options: NavigationOptions): Promise<Id | null>;
  setContent(frame: Id, html: string, options: NavigationOptions): Promise<void>;
  content(frame: Id): Promise<string>;
  title(frame: Id): Promise<string>;
  setViewport(page: Id, size: Size): Promise<void>;
  emulateMedia(page: Id, options: { media?: 'screen' | 'print' | 'no-override' } & Pick<ContextOptions, 'colorScheme' | 'reducedMotion' | 'forcedColors' | 'contrast'>): Promise<void>;
  /** Extra headers of one page: over those of its context. */
  setPageHeaders(page: Id, headers: Header[]): void;
  bringToFront(page: Id): Promise<void>;
  listen(contextOrPageOrWorker: Id, event: ListenedEvent, on: boolean): void;
  /** What a page sent, or would have sent if someone had listened, the oldest first: the last 200 of `console`, those of its workers too, or the last 100 of
   *  `request`. The handles in `args` are made now. */
  pastEvents<E extends 'console' | 'request'>(page: Id, event: E): Events[E][1][];
  /** An engine for selectors, in all contexts, open ones too. `source` is an expression: `{ query(root, body), queryAll(root, body) }`. It runs once in each document
   *  that it is used in, in the page's own realm, or away from what the page changed with `contentScript`. */
  registerSelectorEngine(name: string, source: string, contentScript: boolean): void;
  addInitScript(contextOrPage: Id, source: string): void;
  expose(contextOrPage: Id, name: string, needsHandle: boolean): void;
  bindingResult(call: Id, error: Failure | null, value?: unknown): void;
  addTag(frame: Id, kind: 'script' | 'style', options: { url?: string; content?: string; type?: string }): Promise<HandleInfo>;
  locatorHandler(page: Id, uid: Id, selector: string, noWaitAfter: boolean): void;
  locatorHandlerDone(page: Id, uid: Id, remove: boolean): void;
  frameElement(frame: Id): Promise<HandleInfo>;
  screenshot(page: Id, options: ScreenshotOptions): Promise<Bytes>;
  /** The page on paper, as PDF. Each sheet is a picture, with the page's text laid over it unseen. */
  pdf(page: Id, options: { format?: string; width?: string | number; height?: string | number; landscape?: boolean; printBackground?: boolean; scale?: number; margin?: Record<string, string | number> }): Promise<Bytes>;
  expectScreenshot(page: Id, options: ExpectScreenshotOptions): Promise<ExpectScreenshotResult>;
  /** null: the same within the limits. PNG or JPEG. */
  compareImages(actual: Bytes, expected: Bytes, options: CompareOptions): { errorMessage: string; diff?: Bytes } | null;
  /** The page's recording: its path once it is whole (the page is closed), a copy of it, or its end. */
  video(page: Id, command: 'path' | 'saveAs' | 'delete', path?: string): Promise<string>;
  /** The commands and params of Playwright's clock: install, fastForward, pauseAt, resume, runFor, setFixedTime, setSystemTime. */
  clock(context: Id, command: string, params: { time?: number | string; ticks?: number | string }): Promise<void>;

  // ---- evaluation
  /** The source is an expression, or a function that is called with (handle or element or elements, argument). Values go both
   *  ways as Playwright's utilityScriptSerializers do it. An object with a numeric `__handle` is that handle's value.
   *  A promise is waited for. */
  evaluate(frameOrWorker: Id, source: string, isFunction: boolean, argument: unknown, options: EvaluateOptions): Promise<any>;
  /** Until the result is truthy; polling: every frame without `polling`, or that many ms. */
  waitForFunction(frame: Id, source: string, isFunction: boolean, argument: unknown, options: { timeout: number; polling?: number }): Promise<HandleInfo>;
  handleProperties(handle: Id): Promise<[name: string, value: HandleInfo][]>;
  disposeHandle(handle: Id): void;

  // ---- elements; `inside`: a selector within an element handle in place of a frame
  /** At once, without waiting: `handle` gives a HandleInfo or null, `handles` a list. Strict where Playwright is. */
  query(frameOrHandle: Id, selector: string, kind: QueryKind, options: { strict?: boolean }): Promise<any>;
  /** selector '': the element handle itself is the target. */
  act<K extends keyof Actions>(frameOrHandle: Id, selector: string, action: K, params: Actions[K][0], options: ActOptions): Promise<Actions[K][1]>;
  /** selector '': the page (title, URL). Never rejects for a condition that isn't met. */
  expect(frame: Id, selector: string, expression: string, options: ExpectOptions): Promise<ExpectResult>;

  // ---- input
  keyboard(page: Id, action: 'down' | 'up' | 'press' | 'type' | 'insertText', text: string, options: { delay?: number }): Promise<void>;
  mouse(page: Id, action: 'move' | 'down' | 'up' | 'click' | 'wheel', params: { x?: number; y?: number; button?: string; clickCount?: number; delay?: number; steps?: number; deltaX?: number; deltaY?: number }): Promise<void>;
  touch(page: Id, action: 'tap', point: Point): Promise<void>;

  // ---- network
  requestInfo(request: Id): RequestInfo;
  /** null as long as there is none */
  responseInfo(request: Id): ResponseInfo | null;
  /** Waits for the response, null if the request fails. */
  waitForResponse(request: Id): Promise<ResponseInfo | null>;
  /** Kept for requests of pages where one of the network events is listened to, for requests that came by a route, and for documents. */
  responseBody(request: Id): Promise<Bytes>;
  /** `patterns`: `flags/source` of the regular expressions, with "\0" between them; null when a function decides. */
  routing(contextOrPage: Id, on: boolean, patterns: string | null): void;
  /** One of `body`, `path` or none. `content-length` is there already. */
  routeFulfill(route: Id, response: { status: number; headers: Header[]; body?: Bytes; path?: string }): Promise<void>;
  routeContinue(route: Id, overrides: { url?: string; method?: string; headers?: Header[]; body?: Bytes }): Promise<void>;
  routeAbort(route: Id, errorCode: string): Promise<void>;
  webSocketRouting(contextOrPage: Id, on: boolean): void;
  webSocketRoute(socket: Id, command: 'connect' | 'ensureOpened' | 'sendToPage' | 'sendToServer' | 'closePage' | 'closeServer', params: { message?: string | Bytes; code?: number; reason?: string; wasClean?: boolean }): void;
  /** Cookies come from and go to the context; 0: none are kept (the realm's `fetch`). Decompresses. */
  request(context: Id, request: HttpRequest): Promise<HttpResponse>;
  cancelRequest(token: Id): void;

  // ---- traces
  /** From here on what a trace of this context needs is kept, by reference; nothing is encoded. Outlives the context, until `freeTrace`. */
  startTrace(context: Id, options: { snapshots: boolean; screenshots: boolean }): Id;
  /** Nothing is added any more. */
  stopTrace(trace: Id): void;
  /** After `stopTrace`. Only here texts are made. */
  readTrace(trace: Id): TraceEvent[];
  /** JPEG */
  tracePicture(picture: Id): Bytes;
  /** `keepRequests`: all but the requests goes, and `readTrace` gives those: a later trace of the same context, whose pages were made of them, needs them. */
  freeTrace(trace: Id, keepRequests: boolean): void;
  /** The next function of the boundary that gives a promise, in this same job, is this call's: its log lines, its input, its targets, and with
   *  `snapshots` a snapshot before it begins and one when it has ended, well or not. Ids are the library's. */
  traceCall(call: Id, snapshots: boolean): void;
  /** For calls that only wait in the library (`waitForEvent`). */
  traceSnapshot(page: Id, call: Id, name: 'before' | 'after'): void;

  // ---- dialogs, files, DevTools
  dialog(dialog: Id, accept: boolean, text?: string): Promise<void>;
  download(download: Id, command: 'path' | 'saveAs' | 'failure' | 'cancel' | 'delete', path?: string): Promise<string | null>;
  newCDPSession(pageOrFrame: Id): Id;
  cdp(session: Id, method: string, params: any): Promise<any>;
  detachCDPSession(session: Id): void;

  // ---- Node
  fs: Fs;
  text: Text;
  crypto: Crypto;
  zlib: Zlib;
  net: Net;
  process: Processes;
  url: {
    /** null: not a URL */
    parse(input: string, base?: string): UrlParts | null;
    /** One of the setters of URL. */
    set(href: string, part: 'href' | 'protocol' | 'username' | 'password' | 'host' | 'hostname' | 'port' | 'pathname' | 'search' | 'hash', value: string): UrlParts;
    domainToASCII(domain: string): string;
    domainToUnicode(domain: string): string;
  };
}

declare global {
  var __blinkrun: Native;
}
